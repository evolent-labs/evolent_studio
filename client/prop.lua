local car = require 'client.car'
local nui = require 'client.nui'
local state = require 'client.state'
local util = require 'shared.util'

local prop = {}

local MODEL_LOAD_TIMEOUT_MS = 10000
local SMALLEST_SIZE = 0.01
local FRONT_TURN = 180.0

---True when the model is an object the game has, not a vehicle or a ped.
---@param model string
---@return boolean
function prop.isPropModel(model)
    if not util.isValidModel(model) then
        return false
    end

    local hash = joaat(model)

    if not util.isTrue(IsModelInCdimage(hash)) or not util.isTrue(IsModelValid(hash)) then
        return false
    end

    return not util.isTrue(IsModelAVehicle(hash)) and not util.isTrue(IsModelAPed(hash))
end

---@param model string
---@return integer? hash
---@return string? problem
local function loadModel(model)
    if not prop.isPropModel(model) then
        return nil, 'Not a prop model on this server'
    end

    local hash = joaat(model)

    if not pcall(lib.requestModel, hash, MODEL_LOAD_TIMEOUT_MS) then
        return nil, 'Model did not load'
    end

    local low, high = GetModelDimensions(hash)

    if #(high - low) < SMALLEST_SIZE then
        SetModelAsNoLongerNeeded(hash)
        return nil, 'This prop has no size to frame'
    end

    return hash
end

---Swaps the studio subject for the prop, standing on the floor and frozen.
---@param session StudioSession
---@param model string
---@return integer? object
---@return string? problem
function prop.spawn(session, model)
    local spawn = car.nextSpawn(session)
    local hash, problem = loadModel(model)

    if not hash then
        return nil, problem
    end

    if not car.isCurrentSpawn(session, spawn) then
        SetModelAsNoLongerNeeded(hash)
        return nil, state.isStale(session) and 'The menu was closed' or 'Another subject was picked meanwhile'
    end

    local centre = session.scene.studioCentre
    local object = CreateObjectNoOffset(hash, centre.x, centre.y, centre.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)

    if object == 0 then
        return nil, 'Model did not load'
    end

    FreezeEntityPosition(object, true)
    SetEntityCollision(object, false, false)

    car.swap(session, object, { kind = 'prop', name = model, hash = hash, turn = FRONT_TURN, grounded = true })
    nui.send('subject', { kind = 'prop', name = model })

    return object
end

return prop
