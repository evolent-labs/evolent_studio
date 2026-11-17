local car = require 'client.car'
local config = require 'config'
local mannequin = require 'client.mannequin'
local net = require 'shared.net'
local nui = require 'client.nui'
local outfit = require 'client.outfit'
local prop = require 'client.prop'
local state = require 'client.state'
local subjects = require 'shared.subjects'
local util = require 'shared.util'

local subject = {}

local SPAWNERS = {
    vehicle = car.spawn,
    prop = prop.spawn,
    clothing = outfit.spawn,
}

---Shows the subject of a queue key in the studio: a vehicle, a prop or a piece of clothing.
---@param session StudioSession
---@param key string
---@return integer? entity
---@return string? problem
function subject.show(session, key)
    local kind, name = subjects.parseKey(key)
    local spawn = kind and SPAWNERS[kind]

    if not spawn then
        return nil, 'Not something the studio can photograph'
    end

    return spawn(session, name)
end

---The queue key of the subject in the studio.
---@param session StudioSession
---@return string?
function subject.currentKey(session)
    local carState = session.car

    if not carState.kind or not carState.name then
        return nil
    end

    return subjects.keyOf(carState.kind, carState.name)
end

---Why the studio cannot take another subject right now, if it cannot.
---@param session StudioSession
---@return string?
function subject.whyBusy(session)
    if state.isQueueRunning then
        return 'Wait for the queue to finish or pause it'
    end

    if session.isShooting then
        return 'A photo is being taken'
    end
end

---Shows the subject of the studio again, after a change in how it is worn; the page hears why it could not.
---@param session StudioSession
function subject.refresh(session)
    local key = subject.currentKey(session)

    if not key then
        return
    end

    local _, name = subjects.parseKey(key)

    CreateThread(function()
        local entity, problem = subject.show(session, key)

        if not entity and not state.isStale(session) then
            nui.send('nocar', { model = name, error = problem })
        end
    end)
end

nui.onStudioAction('subject', function(session, data)
    local key = subjects.isImageKey(data.key) and data.key or nil

    if not key or key == subject.currentKey(session) then
        return
    end

    local problem = subject.whyBusy(session)
    local _, name = subjects.parseKey(key)

    if problem then
        nui.send('nocar', { model = name, error = problem })
        return
    end

    CreateThread(function()
        local entity, spawnProblem = subject.show(session, key)

        if not entity and not state.isStale(session) then
            nui.send('nocar', { model = name, error = spawnProblem })
        end
    end)
end)

RegisterCommand(config.Command .. 'head', function(_, args)
    local session = state.session

    if not session or session.car.kind ~= 'clothing' or subject.whyBusy(session) then
        lib.print.info('head test: open the studio with a piece of clothing in it first')
        return
    end

    if not mannequin.isStarted() then
        lib.print.info('head test: evolent_studio_mannequin is not started')
        return
    end

    if args[1] == 'blend' then
        session.headTest = 'blend'
    elseif session.headTest then
        session.headTest = nil
    else
        session.headTest = 'head'
    end

    lib.print.info(('head test: %s'):format(session.headTest or 'off'))
    subject.refresh(session)
end, false)

nui.on('clothes:count', function(data, cb)
    local session = state.session

    if not session or type(data) ~= 'table' then
        cb({ ok = false })
        return
    end

    local slot = math.floor(tonumber(data.slot) or -1)

    CreateThread(function()
        local counts = outfit.counts(session, data.gender, slot, data.isProp == true)

        if counts then
            cb({ ok = true, drawables = counts.drawables, textures = counts.textures })
        else
            cb({ ok = false })
        end
    end)
end)

nui.onStudioAction('camera:save', function(session, data)
    local slots = data.isProp == true and subjects.PED_PROPS or subjects.COMPONENTS
    local slot = math.floor(tonumber(data.slot) or -1)

    if not subjects.GENDERS[data.gender] or not slots[slot] then
        return
    end

    local settings = session.settings
    local camera

    if data.keep == true then
        camera = { rot = settings.rot, height = settings.height, fov = settings.fov, distance = settings.distance }
    end

    net.send('camera:save', outfit.cameraKey(data.gender, data.isProp == true, slot), camera)
end)

net.on('cameras', function(cameras)
    local session = state.session

    if session and type(cameras) == 'table' then
        session.cameras = cameras
        nui.send('cameras', { cameras = cameras })
    end
end)

nui.on('prop:add', function(data, cb)
    local model = type(data) == 'table' and util.modelName(data.model) or ''

    if model == '' then
        cb({ ok = false, error = 'Type a model name first.' })
        return
    end

    if not prop.isPropModel(model) then
        cb({ ok = false, error = model .. ' is not a prop model on this server.' })
        return
    end

    net.send('prop:add', model)
    cb({ ok = true, id = model })
end)

return subject
