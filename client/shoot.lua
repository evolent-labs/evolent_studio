local camera = require 'client.camera'
local car = require 'client.car'
local config = require 'config'
local nui = require 'client.nui'
local outfit = require 'client.outfit'
local studioSettings = require 'shared.settings'
local state = require 'client.state'
local subject = require 'client.subject'
local subjects = require 'shared.subjects'
local util = require 'shared.util'

local shoot = {}

local REPAINT_WAIT_MS = 700
local SCREENSHOT_TIMEOUT_MS = 15000
local SCREENSHOT_RESOURCES = { 'screencapture', 'screenshot-basic' }
local HD_AREA_RADIUS = 50.0
local STILL_COPY_MS = 250
local STILL_RETURN_MS = 150

local SHOTS = {
    { key = 'black', primary = { 0, 0, 0 }, secondary = { 0, 0, 0 }, backdrop = 'black' },
    { key = 'primary', primary = { 255, 255, 255 }, secondary = { 0, 0, 0 }, backdrop = 'black' },
    { key = 'secondary', primary = { 0, 0, 0 }, secondary = { 255, 255, 255 }, backdrop = 'black' },
    { key = 'white', primary = { 0, 0, 0 }, secondary = { 0, 0, 0 }, backdrop = 'white' },
}
local PAINT_SHOTS = 3
local IMAGE_SHOTS = {
    { key = 'black', backdrop = 'black' },
    { key = 'white', backdrop = 'white' },
}
local BARE_SHOT = { key = 'bare', backdrop = 'black', isBare = true }
local FORM_SHOTS = {
    { key = 'form', backdrop = 'black', isFormAlone = true },
    { key = 'formWhite', backdrop = 'white', isFormAlone = true },
}
local SCENE_IMAGE_SHOTS = 1

---The screenshot resource that is running, if any.
---@return string?
function shoot.screenshotResource()
    for _, name in ipairs(SCREENSHOT_RESOURCES) do
        if GetResourceState(name) == 'started' then
            return name
        end
    end
end

local pendingScreenshot = {}

local function takeScreenshot(resource)
    local grabbed = nui.requestFromPage({ action = 'grab' })

    if type(grabbed) == 'table' and grabbed.ok and type(grabbed.image) == 'string' then
        return grabbed.image
    end

    local reply = util.expectReply(pendingScreenshot, 'shot', SCREENSHOT_TIMEOUT_MS, nil)

    exports[resource]:requestScreenshot({ encoding = 'png' }, function(image)
        if pendingScreenshot.shot == reply then
            util.resolveReply(pendingScreenshot, 'shot', image)
        end
    end)

    return Citizen.Await(reply)
end

local function takeShots(session, vehicle, model, resource, steps, onLayer, plan, kind)
    local shots = {}
    local at = GetEntityCoords(vehicle)

    SetHdArea(at.x, at.y, at.z, HD_AREA_RADIUS)

    for step = 1, steps do
        local shot = (plan or SHOTS)[step]

        if onLayer then
            onLayer(step, steps)
        end

        nui.send('shooting', { on = true, layer = step, steps = steps, model = model, kind = kind })
        session.scene.backdrop = shot.backdrop

        if shot.isBare then
            outfit.showPiece(session, false)
        end

        if shot.isFormAlone and not session.car.alone and not outfit.showFormAlone(session, true) then
            return nil, 'The mannequin head did not load'
        end

        if shot.primary then
            SetVehicleCustomPrimaryColour(vehicle, shot.primary[1], shot.primary[2], shot.primary[3])
            SetVehicleCustomSecondaryColour(vehicle, shot.secondary[1], shot.secondary[2], shot.secondary[3])
        end

        Wait(REPAINT_WAIT_MS)

        if state.isStale(session) then
            return nil, 'The menu was closed'
        end

        if not DoesEntityExist(vehicle) or session.car.entity ~= vehicle then
            return nil, 'Another car was picked meanwhile'
        end

        shots[shot.key] = takeScreenshot(resource)

        if state.isStale(session) then
            return nil, 'The menu was closed'
        end

        if type(shots[shot.key]) ~= 'string' then
            return nil, 'The screenshot resource did not answer'
        end
    end

    return shots
end

---Takes the shots behind a still picture of the studio as it stood, so nobody sees the backdrop flip or the subject
---jump to the middle of the screen. Hands back where the subject stood in the shots, before the camera goes back.
local function takeShotsUnseen(session, subject, model, resource, steps, onLayer, plan, kind)
    local seen = session.car.kind == 'clothing' and nui.requestFromPage({ action = 'seen' })

    nui.holdStill(true)
    nui.send('shooting', { on = true, layer = 1, steps = steps, model = model, kind = kind })
    Wait(STILL_COPY_MS)

    session.camera.seen = camera.seenPart(seen)
    session.isShooting = true
    local ran, shots, problem = pcall(takeShots, session, subject, model, resource, steps, onLayer, plan, kind)

    if not ran then
        lib.print.error(('photo of %s failed: %s'):format(model, tostring(shots)))
        shots, problem = nil, 'Something went wrong, see the F8 console'
    end

    local framed = { box = session.camera.box, foot = session.camera.footprint }
    session.isShooting = false
    session.camera.seen = nil
    session.scene.backdrop = nil
    session.camera.skipSmoothing = true
    ClearHdArea()

    return shots, problem, framed
end

local function showStudioAgain()
    Wait(STILL_RETURN_MS)
    nui.holdStill(false)
end

---Spawns the model, takes the three shots and has the page cut them into layers.
---@param session StudioSession
---@param model string
---@param onLayer? fun(step: integer, steps: integer)
---@return table? layers
---@return string? problem
function shoot.shoot(session, model, onLayer)
    local resource = shoot.screenshotResource()

    if not resource then
        return nil, 'Screenshot resource not running'
    end

    if session.isShooting then
        return nil, 'A photo is being taken'
    end

    local vehicle, problem = car.spawn(session, model)

    if not vehicle then
        return nil, problem
    end

    if state.isStale(session) then
        return nil, 'The menu was closed'
    end

    local steps = studioSettings.isOnLocation(session.settings) and PAINT_SHOTS or #SHOTS

    local shots, shotProblem, framed = takeShotsUnseen(session, vehicle, model, resource, steps, onLayer)
    car.paintPreview(session)
    showStudioAgain()

    if not shots then
        if not state.isStale(session) then
            nui.send('shooting', { on = false })
        end

        return nil, shotProblem
    end

    nui.send('shooting', { on = true, layer = steps + 1, steps = steps, model = model })

    local result = nui.requestFromPage({
        action = 'cut',
        shots = shots,
        width = session.settings.width,
        scene = studioSettings.isOnLocation(session.settings),
        model = model,
        box = framed.box,
        foot = framed.foot,
        limit = config.MaxLayerKB,
    })

    if not state.isStale(session) then
        nui.send('shooting', { on = false })
    end

    if type(result) ~= 'table' then
        return nil, 'The photo could not be cut out'
    end

    if not result.ok then
        return nil, result.error or 'The photo could not be cut out'
    end

    return result.layers
end

---Shows the prop or the piece of clothing, takes a shot on black and one on white and has the page cut out one picture.
---@param session StudioSession
---@param key string
---@param onLayer? fun(step: integer, steps: integer)
---@return string? image
---@return string? problem
function shoot.shootImage(session, key, onLayer)
    local resource = shoot.screenshotResource()

    if not resource then
        return nil, 'Screenshot resource not running'
    end

    if session.isShooting then
        return nil, 'A photo is being taken'
    end

    local kind = subjects.parseKey(key)
    local entity, problem = subject.show(session, key)

    if not entity then
        return nil, problem
    end

    if state.isStale(session) then
        return nil, 'The menu was closed'
    end

    local isOnLocation = studioSettings.isOnLocation(session.settings)
    local plan = IMAGE_SHOTS

    if session.car.isCutFromBare and not isOnLocation then
        plan = { IMAGE_SHOTS[1], IMAGE_SHOTS[2], BARE_SHOT }

        if session.car.formAlone then
            plan[#plan + 1] = FORM_SHOTS[1]
            plan[#plan + 1] = FORM_SHOTS[2]
        end
    end

    local steps = isOnLocation and SCENE_IMAGE_SHOTS or #plan

    local shots, shotProblem, framed = takeShotsUnseen(session, entity, key, resource, steps, onLayer, plan, kind)

    if plan ~= IMAGE_SHOTS and session.car.entity == entity then
        outfit.showFormAlone(session, false)
        outfit.showPiece(session, true)
    end

    showStudioAgain()

    if not shots then
        if not state.isStale(session) then
            nui.send('shooting', { on = false })
        end

        return nil, shotProblem
    end

    nui.send('shooting', { on = true, layer = steps + 1, steps = steps, model = key, kind = kind })

    local result = nui.requestFromPage({
        action = 'cutImage',
        shots = shots,
        width = session.settings.width,
        scene = isOnLocation,
        model = key,
        crop = session.car.crop,
        grounded = session.car.grounded ~= false,
        box = framed.box,
        foot = framed.foot,
        limit = config.MaxLayerKB,
    })

    if not state.isStale(session) then
        nui.send('shooting', { on = false })
    end

    if type(result) ~= 'table' then
        return nil, 'The photo could not be cut out'
    end

    if not result.ok or type(result.image) ~= 'string' then
        return nil, result.error or 'The photo could not be cut out'
    end

    return result.image
end

return shoot
