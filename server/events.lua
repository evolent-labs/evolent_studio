local catalog = require 'server.catalog'
local config = require 'config'
local database = require 'server.database'
local images = require 'server.images'
local kvp = require 'server.kvp'
local limits = require 'server.limits'
local net = require 'shared.net'
local studioSettings = require 'shared.settings'
local subjects = require 'shared.subjects'
local uploads = require 'server.uploads'
local util = require 'shared.util'

local MAX_STYLES = 30
local MAX_PLACES = 50
local MAX_ADDONS = 500
local MAX_PROPS = 500
local MAX_CAMERAS = 64
local SLOT_KINDS = { prop = subjects.PED_PROPS, component = subjects.COMPONENTS }
local MAX_FAILED = 500
local MAX_COORDINATE = 100000
local MAX_UPLOAD_LENGTH = 3000000

local function newId(prefix)
    return ('%s%d%d'):format(prefix, os.time(), math.random(100, 999))
end

local function nameOr(name, fallback)
    if name ~= '' then
        return name
    end

    return fallback
end

local function loadStyles()
    local styles = kvp.load('styles')
    local defaults = studioSettings.fromConfig()

    for _, style in ipairs(styles) do
        style.settings = studioSettings.sanitize(style.settings, defaults)
    end

    return styles
end

RegisterCommand(config.Command, function(playerId, args)
    if playerId == 0 then
        return
    end

    if not net.isAdmin(playerId) then
        net.send(playerId, 'open', { allowed = false, ace = config.Ace, accent = config.Accent })
        return
    end

    local model = util.modelName(args[1])
    local defaults = studioSettings.fromConfig()

    net.sendLarge(playerId, 'open', {
        allowed = true,
        ace = config.Ace,
        accent = config.Accent,
        studio = studioSettings.sanitize(kvp.load('studio'), defaults),
        defaults = defaults,
        limitKb = config.MaxLayerKB,
        model = util.isValidModel(model) and model or nil,
        places = kvp.load('places'),
        cameras = kvp.load('cameras'),
        styles = loadStyles(),
        images = config.Images,
        upload = uploads.view(),
    })
end, false)

net.onAdmin('list', function(playerId)
    database.waitReady()
    net.sendLarge(playerId, 'list', catalog.vehicleList())
end)

net.onAdmin('studio', function(_, settings)
    kvp.save('studio', studioSettings.sanitize(settings, studioSettings.fromConfig()))
end)

local playersHoldingWeather = {}
local worldsBefore = {}

local OWN_WORLD_BASE = 47000

---Moves the player into a world of their own while the studio is open, where the game makes no peds or traffic.
local function enterOwnWorld(playerId)
    if config.OwnWorld ~= true or worldsBefore[playerId] then
        return
    end

    local ped = GetPlayerPed(playerId)

    if ped == 0 or GetVehiclePedIsIn(ped, false) ~= 0 then
        return
    end

    local world = OWN_WORLD_BASE + playerId

    worldsBefore[playerId] = GetPlayerRoutingBucket(playerId)
    SetRoutingBucketPopulationEnabled(world, false)
    SetPlayerRoutingBucket(playerId, world)
end

local function leaveOwnWorld(playerId)
    local before = worldsBefore[playerId]

    if not before then
        return
    end

    worldsBefore[playerId] = nil

    if GetPlayerName(playerId) then
        SetPlayerRoutingBucket(playerId, before)
    end
end

local function releaseWeatherHold(playerId)
    if not playersHoldingWeather[playerId] then
        return
    end

    playersHoldingWeather[playerId] = nil

    if GetPlayerName(playerId) then
        local state = Player(playerId).state
        state:set('playerWeather', nil, true)
        state:set('syncWeather', true, true)
    end
end

net.on('sync', function(hold, weather)
    local playerId = source

    if not hold then
        releaseWeatherHold(playerId)
        leaveOwnWorld(playerId)
        return
    end

    if not net.isAdmin(playerId) then
        return
    end

    playersHoldingWeather[playerId] = true
    enterOwnWorld(playerId)

    local state = Player(playerId).state
    local isWeatherName = type(weather) == 'string' and #weather <= 16 and weather:match('^%u+$')

    if isWeatherName then
        state:set('playerWeather', weather, true)
    end

    state:set('syncWeather', false, true)
end)

net.onAdmin('style', function(playerId, input)
    if type(input) ~= 'table' then
        return
    end

    local styles = kvp.load('styles')
    local name = util.sanitizeText(input.name, 32)
    local settings = studioSettings.sanitize(input.settings, studioSettings.fromConfig())
    local savedId

    if not input.fresh then
        for _, style in ipairs(styles) do
            if style.id == input.id then
                style.settings = settings
                style.name = nameOr(name, style.name)
                savedId = style.id
            end
        end
    end

    if not savedId then
        if #styles >= MAX_STYLES then
            return
        end

        savedId = newId('style')
        styles[#styles + 1] = {
            id = savedId,
            name = nameOr(name, ('Style %d'):format(#styles + 1)),
            settings = settings,
        }
    end

    kvp.save('styles', styles)
    net.sendLarge(playerId, 'styles', styles, savedId)
end)

net.onAdmin('styles:delete', function(playerId, id)
    local styles = util.withoutId(kvp.load('styles'), id)

    kvp.save('styles', styles)
    net.sendLarge(playerId, 'styles', styles)
end)

local function isCoordinate(value)
    return value ~= nil and value == value and math.abs(value) < MAX_COORDINATE
end

net.onAdmin('place', function(playerId, input)
    if type(input) ~= 'table' then
        return
    end

    local x = tonumber(input.x)
    local y = tonumber(input.y)
    local z = tonumber(input.z)
    local heading = tonumber(input.h)

    if not (isCoordinate(x) and isCoordinate(y) and isCoordinate(z) and isCoordinate(heading)) then
        return
    end

    local places = kvp.load('places')

    if #places >= MAX_PLACES then
        return
    end

    local id = newId('place')
    local weather = studioSettings.WEATHERS[input.weather] and input.weather or 'sunny'

    places[#places + 1] = {
        id = id,
        name = nameOr(util.sanitizeText(input.name, 32), ('Place %d'):format(#places + 1)),
        x = x,
        y = y,
        z = z,
        h = heading % 360,
        hour = util.clamp(input.hour, 0, 23, 13),
        weather = weather,
    }

    kvp.save('places', places)
    net.sendLarge(playerId, 'places', places, id)
end)

net.onAdmin('places:delete', function(playerId, id)
    local places = util.withoutId(kvp.load('places'), id)

    kvp.save('places', places)
    net.sendLarge(playerId, 'places', places)
end)

net.onAdmin('addon', function(_, model, name)
    model = util.modelName(model)

    if not util.isValidModel(model) then
        return
    end

    local addons = kvp.load('addons')

    if not addons[model] and util.count(addons) >= MAX_ADDONS then
        return
    end

    addons[model] = nameOr(util.sanitizeText(name, 64), model)
    kvp.save('addons', addons)
end)

net.onAdmin('failed', function(_, model, problem)
    model = util.modelName(model)

    if not util.isValidModel(model) or database.versionOf(model) then
        return
    end

    local failures = kvp.load('failed')

    if failures[model] or util.count(failures) < MAX_FAILED then
        failures[model] = util.sanitizeText(problem or 'Failed', 80)
        kvp.save('failed', failures)
    end
end)

local function forgetFailure(model)
    local failures = kvp.load('failed')

    if failures[model] then
        failures[model] = nil
        kvp.save('failed', failures)
    end
end

net.onAdminCallback('delete', function(playerId, model)
    model = util.modelName(model)

    if not util.isValidModel(model) then return false end

    database.waitReady()
    database.deletePhoto(model)

    lib.print.info(('%s deleted by %s'):format(model, GetPlayerName(playerId)))

    return true
end)

local function whyNotStorable(model, layers)
    if not util.isValidModel(model) or type(layers) ~= 'table' then
        return 'Could not be saved'
    end

    local longest = util.maxDataUrlLength(config.MaxLayerKB)

    for _, key in ipairs(database.LAYER_KEYS) do
        local layer = layers[key]

        if type(layer) ~= 'string' or not layer:match('^data:image/webp;base64,[%w%+/=]+$') then
            lib.print.warn(('photo of %s refused: layer %s is not a webp picture'):format(model, key))
            return 'Could not be saved'
        end

        if #layer > longest then
            return 'Photo over size limit'
        end
    end

    return nil
end

net.onAdmin('save', function(playerId, model, layers)
    database.waitReady()
    model = util.modelName(model)

    local problem = whyNotStorable(model, layers)

    if not problem and not database.savePhoto(model, layers) then
        problem = 'Could not be saved'
    end

    if problem then
        net.send(playerId, 'saved', model, false, problem)
        return
    end

    forgetFailure(model)

    lib.print.info(('%s saved by %s'):format(model, GetPlayerName(playerId)))
    net.send(playerId, 'saved', model, true)
end)

net.onAdminCallback('uploadSettings', function(_, input)
    if type(input) ~= 'table' then return false end

    uploads.saveSettings(input)

    return uploads.view()
end)

net.onAdmin('upload', function(playerId, model, dataUrl)
    model = util.modelName(model)

    if not util.isValidModel(model) then
        return
    end

    local function answer(ok, urlOrProblem)
        net.send(playerId, 'uploaded', model, ok, urlOrProblem)
    end

    database.waitReady()

    if not database.versionOf(model) then
        return answer(false, 'Photograph this vehicle first')
    end

    if type(dataUrl) ~= 'string' then
        return answer(false, 'The picture could not be read')
    end

    if #dataUrl > MAX_UPLOAD_LENGTH then
        return answer(false, 'The picture is too big to send, pick WebP or a smaller size')
    end

    uploads.send(model, dataUrl, function(url, problem)
        if url then
            database.setUrl(model, url)
            answer(true, url)
        else
            lib.print.warn(('upload of %s failed: %s'):format(model, problem))
            answer(false, problem)
        end
    end)
end)

local function layerBytes(layers)
    local bytes = 0

    for _, key in ipairs(database.LAYER_KEYS) do
        bytes += #layers[key]
    end

    return bytes
end

net.on('request', function(model)
    local playerId = source
    model = util.modelName(model)

    if not util.isValidModel(model) then
        return
    end

    local function answerBusy()
        net.send(playerId, 'layers', model, 0, false, true)
    end

    local isAdmin = net.isAdmin(playerId)

    if not isAdmin and limits.isOverRateLimit(playerId, model) then
        return answerBusy()
    end

    database.waitReady()

    local version = database.versionOf(model)
    local layers = false

    if version then
        layers = database.layersOf(model)

        if layers == nil or (not isAdmin and not limits.canSend(playerId, layerBytes(layers))) then
            return answerBusy()
        end
    end

    net.sendLarge(playerId, 'layers', model, version or 0, layers)
end)

net.onAdmin('images', function(playerId)
    images.waitReady()
    net.sendLarge(playerId, 'images', catalog.imageLists())
end)

net.onAdmin('prop:add', function(_, model)
    model = util.modelName(model)

    if not util.isValidModel(model) then
        return
    end

    local props = kvp.load('props')

    if not props[model] and util.count(props) >= MAX_PROPS then
        return
    end

    props[model] = true
    kvp.save('props', props)
end)

net.onAdmin('camera:save', function(playerId, key, input)
    local gender, slotKind, slot = tostring(key or ''):match('^(%l+):(%l+):(%d+)$')
    local slots = SLOT_KINDS[slotKind]

    if not subjects.GENDERS[gender] or not slots or not slots[tonumber(slot)] then
        return
    end

    local cameras = kvp.load('cameras')

    if type(input) == 'table' then
        if not cameras[key] and util.count(cameras) >= MAX_CAMERAS then
            return
        end

        local camera = studioSettings.sanitize(input)

        cameras[key] = { rot = camera.rot, height = camera.height, fov = camera.fov, distance = camera.distance }
    else
        cameras[key] = nil
    end

    kvp.save('cameras', cameras)
    net.sendLarge(playerId, 'cameras', cameras)
end)

local function readSubject(kind, name)
    if kind == 'prop' then
        name = util.modelName(name)
    end

    if subjects.isValidName(kind, name) then
        return kind, name
    end
end

local function whyImageNotStorable(kind, name, image)
    if type(image) ~= 'string' or not image:match('^data:image/webp;base64,[%w%+/=]+$') then
        lib.print.warn(('picture of %s refused: it is not a webp picture'):format(subjects.keyOf(kind, name)))
        return 'Could not be saved'
    end

    if #image > util.maxDataUrlLength(config.MaxLayerKB) then
        return 'Photo over size limit'
    end

    return nil
end

net.onAdmin('image:save', function(playerId, kind, name, image)
    kind, name = readSubject(kind, name)

    if not kind then
        return
    end

    images.waitReady()

    local problem = whyImageNotStorable(kind, name, image)

    if not problem and not images.save(kind, name, image) then
        problem = 'Could not be saved'
    end

    if problem then
        net.send(playerId, 'image:saved', kind, name, false, problem)
        return
    end

    lib.print.info(('%s saved by %s'):format(subjects.keyOf(kind, name), GetPlayerName(playerId)))
    net.send(playerId, 'image:saved', kind, name, true)
end)

net.onAdminCallback('image:delete', function(playerId, kind, name)
    kind, name = readSubject(kind, name)

    if not kind then return false end

    images.waitReady()
    images.delete(kind, name)

    lib.print.info(('%s deleted by %s'):format(subjects.keyOf(kind, name), GetPlayerName(playerId)))

    return true
end)

net.onAdmin('image:upload', function(playerId, kind, name, dataUrl)
    kind, name = readSubject(kind, name)

    if not kind then
        return
    end

    local function answer(ok, urlOrProblem)
        net.send(playerId, 'image:uploaded', kind, name, ok, urlOrProblem)
    end

    images.waitReady()

    if not images.versionOf(kind, name) then
        return answer(false, 'Photograph this first')
    end

    if type(dataUrl) ~= 'string' then
        return answer(false, 'The picture could not be read')
    end

    if #dataUrl > MAX_UPLOAD_LENGTH then
        return answer(false, 'The picture is too big to send, pick WebP or a smaller size')
    end

    uploads.send(name, dataUrl, function(url, problem)
        if url then
            images.setUrl(kind, name, url)
            answer(true, url)
        else
            lib.print.warn(('upload of %s failed: %s'):format(subjects.keyOf(kind, name), problem))
            answer(false, problem)
        end
    end, subjects.FOLDERS[kind])
end)

net.on('image:request', function(kind, name)
    local playerId = source
    kind, name = readSubject(kind, name)

    if not kind then
        return
    end

    local function answerBusy()
        net.send(playerId, 'image', kind, name, 0, false, true)
    end

    local isAdmin = net.isAdmin(playerId)

    if not isAdmin and limits.isOverRateLimit(playerId, subjects.keyOf(kind, name)) then
        return answerBusy()
    end

    images.waitReady()

    local version = images.versionOf(kind, name)
    local image = false

    if version then
        image = images.imageOf(kind, name)

        if image == nil or (image and not isAdmin and not limits.canSend(playerId, #image)) then
            return answerBusy()
        end
    end

    net.sendLarge(playerId, 'image', kind, name, version or 0, image)
end)

AddEventHandler('playerDropped', function()
    playersHoldingWeather[source] = nil
    worldsBefore[source] = nil
    limits.forget(source)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= cache.resource then
        return
    end

    for playerId in pairs(playersHoldingWeather) do
        releaseWeatherHold(playerId)
    end

    for playerId in pairs(worldsBefore) do
        leaveOwnWorld(playerId)
    end
end)
