local config = require 'config'
local util = require 'shared.util'

local set = {}

local SET_MODEL = 'evs_studio_set'
local BAND_MODEL = 'evs_studio_band'
local SET_TEXTURE = { txd = 'evs_studio_set', name = 'evs_set_wall' }
local BAND_TEXTURE = { txd = 'evs_studio_band', name = 'evs_band_light' }
local FLOOR_MODELS = { 'stt_prop_stunt_bblock_huge_01', 'stt_prop_stunt_bblock_lrg1' }
local MODEL_TIMEOUT_MS = 5000
local LOD_DISTANCE = 1000
local ROTATION_ORDER = 2
local SOLID_SIZE = 8
local POOL_SIZE = 64
local POOL_HALF = 9.0
local POOL_LIFT = 0.01
local BAND_GAP = 3.2
local BAND_LIGHT_RANGE = 16.0
local BAND_LIGHT_POWER = 4.0
local BAND_LIGHT_INSET = 1.5
local ABOVE_LIFT = 7.5
local SIDE_LIFT = 4.0
local SIDE_SPREAD = 1.4
local BEHIND_OUT = 14.0
local BEHIND_LOW = 0.9
local BEHIND_GAP = 1.1
local BAND_GLOW = 0.45
local POOL_GLOW = 0.4
local WALL_DEPTH = 2.2
local ROOM_LIGHT_POWER = 8.0
local ROOM_LIGHT_RANGE = 75.0
local ROOM_LIGHTS = {
    { 0.0, 0.0, 24.0 },
    { 26.0, 0.0, 14.0 },
    { -26.0, 0.0, 14.0 },
    { 0.0, 26.0, 14.0 },
    { 0.0, -26.0, 14.0 },
}

local textures
local shown = {}

local function makeTextures()
    if textures ~= nil then
        return textures or nil
    end

    textures = false

    local name = ('evs_set_%d'):format(GetGameTimer())
    local txd = CreateRuntimeTxd(name)
    local wall = CreateRuntimeTexture(txd, 'wall', SOLID_SIZE, SOLID_SIZE)
    local band = CreateRuntimeTexture(txd, 'band', SOLID_SIZE, SOLID_SIZE)
    local pool = CreateRuntimeTexture(txd, 'pool', POOL_SIZE, POOL_SIZE)

    if not wall or wall == 0 or not band or band == 0 or not pool or pool == 0 then
        return nil
    end

    textures = { txd = name, wall = wall, band = band, pool = pool }

    return textures
end

local function fill(texture, r, g, b)
    for y = 0, SOLID_SIZE - 1 do
        for x = 0, SOLID_SIZE - 1 do
            SetRuntimeTexturePixel(texture, x, y, r, g, b, 255)
        end
    end

    CommitRuntimeTexture(texture)
end

local function paintPool(texture, r, g, b, power)
    local middle = (POOL_SIZE - 1) / 2.0

    for y = 0, POOL_SIZE - 1 do
        for x = 0, POOL_SIZE - 1 do
            local distance = math.min(1.0, math.sqrt(((x - middle) / middle) ^ 2 + ((y - middle) / middle) ^ 2))
            local glow = (1.0 - distance * distance) ^ 3

            SetRuntimeTexturePixel(texture, x, y, r, g, b, math.floor(255 * glow * power + 0.5))
        end
    end

    CommitRuntimeTexture(texture)
end

local function scaled(hex, power)
    local r, g, b = util.rgbOf(hex)

    return math.floor(r * power + 0.5), math.floor(g * power + 0.5), math.floor(b * power + 0.5)
end

local function deepened(hex)
    local r, g, b = util.rgbOf(hex)

    local function deep(value)
        return math.floor(255 * (value / 255) ^ WALL_DEPTH + 0.5)
    end

    return deep(r), deep(g), deep(b)
end

local function loadModel(name, isCurrent)
    local hash = joaat(name)

    if not util.isTrue(IsModelInCdimage(hash)) then
        return nil
    end

    RequestModel(hash)

    local deadline = GetGameTimer() + MODEL_TIMEOUT_MS

    while isCurrent() and not HasModelLoaded(hash) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not isCurrent() or not HasModelLoaded(hash) then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end

    return hash
end

local function place(hash, x, y, z, hasCollision)
    local object = CreateObjectNoOffset(hash, x, y, z, false, false, false)
    SetModelAsNoLongerNeeded(hash)

    if not object or object == 0 then
        return nil
    end

    FreezeEntityPosition(object, true)
    SetEntityCollision(object, hasCollision, hasCollision)
    SetEntityLodDist(object, LOD_DISTANCE)

    return object
end

local function remove(object)
    if object and DoesEntityExist(object) then
        DeleteEntity(object)
    end
end

---Where the studio set stands: its floor middle and the way the subject faces.
---@return table
function set.spot()
    return config.StudioSet
end

local function makeFloor(spot, isCurrent)
    for _, name in ipairs(FLOOR_MODELS) do
        local hash = loadModel(name, isCurrent)

        if hash then
            local low, high = GetModelDimensions(hash)
            local floor = place(hash, spot.x - (low.x + high.x) / 2.0, spot.y - (low.y + high.y) / 2.0, spot.z - high.z, true)

            if floor then
                SetEntityVisible(floor, false, false)
                return floor
            end
        end
    end
end

---Builds the set, its hidden floor and the light bands, so the subject can stand on it.
---@param session StudioSession
---@param isCurrent fun(): boolean
---@return boolean ok
function set.build(session, isCurrent)
    local spot = set.spot()

    if not shown.floor or not DoesEntityExist(shown.floor) then
        shown.floor = makeFloor(spot, isCurrent)
    end

    if not shown.set or not DoesEntityExist(shown.set) then
        local hash = loadModel(SET_MODEL, isCurrent)
        shown.set = hash and place(hash, spot.x, spot.y, spot.z, false) or nil
    end

    local own = makeTextures()

    if own and not shown.replaced then
        AddReplaceTexture(SET_TEXTURE.txd, SET_TEXTURE.name, own.txd, 'wall')
        AddReplaceTexture(BAND_TEXTURE.txd, BAND_TEXTURE.name, own.txd, 'band')
        shown.replaced = true
    end

    set.refresh(session, isCurrent)

    return shown.floor ~= nil
end

local function bandSpots(settings, spot)
    local count = settings.setBands
    local heading = math.rad(spot.h or 0.0)
    local cos, sin = math.cos(heading), math.sin(heading)
    local spots = {}

    local function world(across, along, lift)
        return vector3(spot.x + across * cos - along * sin, spot.y + across * sin + along * cos, spot.z + lift)
    end

    for index = 1, count do
        local offset = (index - (count + 1) / 2) * BAND_GAP

        if settings.setBandsAt == 'sides' then
            spots[#spots + 1] = { at = world(offset * SIDE_SPREAD, -BEHIND_OUT, SIDE_LIFT), yaw = (spot.h or 0.0), upright = true, index = index, across = offset * SIDE_SPREAD }
        elseif settings.setBandsAt == 'behind' then
            spots[#spots + 1] = { at = world(0.0, -BEHIND_OUT, BEHIND_LOW + (index - 1) * BEHIND_GAP), yaw = (spot.h or 0.0), upright = false, index = index }
        else
            spots[#spots + 1] = { at = world(0.0, offset, ABOVE_LIFT), yaw = (spot.h or 0.0) + 90.0, upright = false }
        end
    end

    return spots
end

local function layoutKey(settings)
    return ('%s:%d'):format(settings.setBandsAt, settings.setBands)
end

---Puts the bands where the settings say and paints the wall, the bands and the floor light in their colours.
---@param session StudioSession
---@param isCurrent? fun(): boolean
function set.refresh(session, isCurrent)
    local settings = session.settings
    local own = makeTextures()
    local key = layoutKey(settings)

    if shown.layout ~= key then
        for _, band in ipairs(shown.bands or {}) do
            remove(band.object)
        end

        shown.bands = {}
        shown.layout = key

        local spots = bandSpots(settings, set.spot())
        local hash = #spots > 0 and loadModel(BAND_MODEL, isCurrent or function() return true end) or nil

        for _, band in ipairs(spots) do
            local object = hash and CreateObjectNoOffset(hash, band.at.x, band.at.y, band.at.z, false, false, false)

            if object and object ~= 0 then
                FreezeEntityPosition(object, true)
                SetEntityCollision(object, false, false)
                SetEntityLodDist(object, LOD_DISTANCE)
                SetEntityRotation(object, 0.0, band.upright and 90.0 or 0.0, band.yaw + 0.0, ROTATION_ORDER, false)
                shown.bands[#shown.bands + 1] = { object = object, at = band.at, index = band.index, across = band.across, upright = band.upright }
            end
        end

        if hash then
            SetModelAsNoLongerNeeded(hash)
        end
    end

    if not own then
        return
    end

    local paint = ('%s:%s:%d:%s:%d'):format(settings.setWall, settings.setBandColour, settings.setBandPower, settings.setPoolColour, settings.setPool)

    if shown.paint ~= paint then
        shown.paint = paint
        fill(own.wall, deepened(settings.setWall))
        fill(own.band, scaled(settings.setBandColour, settings.setBandPower / 100 * BAND_GLOW))

        local r, g, b = util.rgbOf(settings.setPoolColour)
        paintPool(own.pool, r, g, b, settings.setPool / 100 * POOL_GLOW)
    end
end

local function drawPool(spot)
    local own = textures

    if not own then
        return
    end

    local z = spot.z + POOL_LIFT
    local a = { spot.x - POOL_HALF, spot.y + POOL_HALF }
    local b = { spot.x + POOL_HALF, spot.y + POOL_HALF }
    local c = { spot.x + POOL_HALF, spot.y - POOL_HALF }
    local d = { spot.x - POOL_HALF, spot.y - POOL_HALF }

    local function tri(p, q, s, up, vp, uq, vq, us, vs)
        DrawTexturedPoly(p[1], p[2], z, q[1], q[2], z, s[1], s[2], z, 255, 255, 255, 255, own.txd, 'pool', up, vp, 1.0, uq, vq, 1.0, us, vs, 1.0)
    end

    tri(a, b, c, 0.0, 0.0, 1.0, 0.0, 1.0, 1.0)
    tri(a, c, d, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0)
    tri(c, b, a, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0)
    tri(d, c, a, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0)
end

local function followCamera(session, spot)
    local handle = session.camera and session.camera.handle

    if not handle or not DoesCamExist(handle) then
        return
    end

    local from = GetCamCoord(handle)
    local away = vector3(spot.x - from.x, spot.y - from.y, 0.0)
    local length = #away

    if length < 0.01 then
        return
    end

    away = away / length

    local yaw = math.deg(math.atan(away.y, away.x)) + 90.0

    for _, band in ipairs(shown.bands or {}) do
        if band.index and DoesEntityExist(band.object) then
            local across = band.across or 0.0
            local lift = band.upright and SIDE_LIFT or BEHIND_LOW + (band.index - 1) * BEHIND_GAP
            local at = vector3(spot.x + away.x * BEHIND_OUT - away.y * across, spot.y + away.y * BEHIND_OUT + away.x * across, spot.z + lift)

            SetEntityCoordsNoOffset(band.object, at.x, at.y, at.z, false, false, false)
            SetEntityRotation(band.object, 0.0, band.upright and 90.0 or 0.0, yaw, ROTATION_ORDER, false)
            band.at = at
        end
    end
end

---Draws what the set needs every frame: the light pool on the floor and the light the bands throw on the subject.
---@param session StudioSession
function set.draw(session)
    local settings = session.settings
    local spot = set.spot()

    if settings.setPool > 0 then
        drawPool(spot)
    end

    if settings.setRoom > 0 then
        local power = ROOM_LIGHT_POWER * settings.setRoom / 100

        for _, light in ipairs(ROOM_LIGHTS) do
            DrawLightWithRange(spot.x + light[1], spot.y + light[2], spot.z + light[3], 255, 255, 255, ROOM_LIGHT_RANGE, power)
        end
    end

    if settings.setBandPower <= 0 then
        return
    end

    if settings.setBandsAt ~= 'above' then
        followCamera(session, spot)
    end

    local r, g, b = util.rgbOf(settings.setBandColour)
    local power = BAND_LIGHT_POWER * settings.setBandPower / 100
    local middle = vector3(spot.x, spot.y, spot.z + 1.0)

    for _, band in ipairs(shown.bands or {}) do
        local towards = middle - band.at
        local length = #towards
        local at = length > 0.01 and band.at + towards / length * BAND_LIGHT_INSET or band.at

        DrawLightWithRange(at.x, at.y, at.z, r, g, b, BAND_LIGHT_RANGE, power)
    end
end

---Takes the set, its floor and bands away and gives the game its own textures back.
function set.remove()
    for _, band in ipairs(shown.bands or {}) do
        remove(band.object)
    end

    remove(shown.set)
    remove(shown.floor)

    if shown.replaced then
        RemoveReplaceTexture(SET_TEXTURE.txd, SET_TEXTURE.name)
        RemoveReplaceTexture(BAND_TEXTURE.txd, BAND_TEXTURE.name)
    end

    shown = {}
end

---Deletes set pieces an earlier start of the resource left in the world.
function set.sweep()
    local models = { [joaat(SET_MODEL)] = true, [joaat(BAND_MODEL)] = true }

    for _, object in ipairs(GetGamePool('CObject')) do
        if models[GetEntityModel(object)] and not NetworkGetEntityIsNetworked(object) then
            DeleteEntity(object)
        end
    end
end

---Whether the set is standing.
---@return boolean
function set.isBuilt()
    return shown.set ~= nil and DoesEntityExist(shown.set)
end

return set
