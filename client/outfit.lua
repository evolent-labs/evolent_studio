local car = require 'client.car'
local config = require 'config'
local mannequin = require 'client.mannequin'
local nui = require 'client.nui'
local state = require 'client.state'
local subjects = require 'shared.subjects'
local util = require 'shared.util'

local outfit = {}

local MODEL_LOAD_TIMEOUT_MS = 10000
local ANIM_LOAD_TIMEOUT_MS = 5000
local PRELOAD_TIMEOUT_MS = 800
local POSE_START_TIMEOUT_MS = 1000
local POSE_SETTLE_MS = 300
local ANIM_LOOPING = 1
local ANIM_BLEND = 8.0
local COUNT_DEPTH = 20.0
local HIDDEN = -1
local HEAD = 0
local MARKER_SPHERE = 28
local PED_TYPE = { male = 4, female = 5 }

local BONES = {
    SKEL_Head = 31086,
    SKEL_Neck_1 = 39317,
    SKEL_Spine0 = 23553,
    SKEL_Spine1 = 24816,
    SKEL_Spine2 = 24817,
    SKEL_Spine3 = 24818,
    SKEL_Pelvis = 11816,
    SKEL_L_Clavicle = 64729,
    SKEL_R_Clavicle = 10706,
    SKEL_L_UpperArm = 45509,
    SKEL_R_UpperArm = 40269,
    SKEL_L_Forearm = 61163,
    SKEL_R_Forearm = 28252,
    SKEL_L_Hand = 18905,
    SKEL_R_Hand = 57005,
    SKEL_L_Thigh = 58271,
    SKEL_R_Thigh = 51826,
    SKEL_L_Calf = 63931,
    SKEL_R_Calf = 36864,
    SKEL_L_Foot = 14201,
    SKEL_R_Foot = 52301,
    SKEL_L_Toe0 = 2108,
    SKEL_R_Toe0 = 20781,
}

local function lookOf(gender)
    return config.Clothes[gender == 'female' and 'Female' or 'Male']
end

local function categoryOf(piece)
    local categories = piece.isProp and config.Clothes.PedProps or config.Clothes.Components
    return categories[piece.slot]
end

local function regionOf(category)
    return category and config.Clothes.Regions[category.region]
end

---The name a camera of a clothing category is saved under.
---@param gender string
---@param isProp boolean
---@param slot integer
---@return string
function outfit.cameraKey(gender, isProp, slot)
    return ('%s:%s:%d'):format(gender, isProp and 'prop' or 'component', slot)
end

local function presetOf(session, piece)
    local cameras = session.cameras
    local otherGender = piece.gender == 'male' and 'female' or 'male'

    return cameras[outfit.cameraKey(piece.gender, piece.isProp, piece.slot)]
        or cameras[outfit.cameraKey(otherGender, piece.isProp, piece.slot)]
end

local function waitUntil(isDone, timeoutMs)
    local deadline = GetGameTimer() + timeoutMs

    while not isDone() and GetGameTimer() < deadline do
        Wait(0)
    end
end

local function loadPedModel(gender)
    local hash = joaat(lookOf(gender).Model)

    if not util.isTrue(IsModelInCdimage(hash)) or not pcall(lib.requestModel, hash, MODEL_LOAD_TIMEOUT_MS) then
        return nil
    end

    return hash
end

local function createPed(gender, hash, at)
    local ped = CreatePed(PED_TYPE[gender], hash, at.x, at.y, at.z, 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)

    if ped == 0 then
        return nil
    end

    FreezeEntityPosition(ped, true)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    return ped
end

local function drawableCount(ped, slot, isProp)
    if isProp then
        return GetNumberOfPedPropDrawableVariations(ped, slot)
    end

    return GetNumberOfPedDrawableVariations(ped, slot)
end

local function textureCount(ped, slot, drawable, isProp)
    if isProp then
        return GetNumberOfPedPropTextureVariations(ped, slot, drawable)
    end

    return GetNumberOfPedTextureVariations(ped, slot, drawable)
end

local function readCounts(ped, slot, isProp)
    local drawables = math.max(0, drawableCount(ped, slot, isProp))
    local textures = {}

    for drawable = 0, drawables - 1 do
        textures[#textures + 1] = math.max(1, textureCount(ped, slot, drawable, isProp))
    end

    return { drawables = drawables, textures = textures }
end

---How many drawables a category has for the gender, and how many textures each drawable has.
---@param session StudioSession
---@param gender string
---@param slot integer
---@param isProp boolean
---@return { drawables: integer, textures: integer[] }?
function outfit.counts(session, gender, slot, isProp)
    local slots = isProp and subjects.PED_PROPS or subjects.COMPONENTS

    if not subjects.GENDERS[gender] or not slots[slot] then
        return nil
    end

    local shown = subjects.parseClothing(session.car.kind == 'clothing' and session.car.name or nil)
    local ped = session.car.entity

    if shown and shown.gender == gender and ped and DoesEntityExist(ped) then
        return readCounts(ped, slot, isProp)
    end

    local hash = loadPedModel(gender)

    if not hash or state.isStale(session) then
        return nil
    end

    local centre = session.scene.studioCentre
    local helper = createPed(gender, hash, vector3(centre.x, centre.y, centre.z - COUNT_DEPTH))

    if not helper then
        return nil
    end

    SetEntityVisible(helper, false, false)

    local counts = readCounts(helper, slot, isProp)
    DeleteEntity(helper)

    return counts
end

local function wear(ped, slot, drawable, texture, isProp)
    if isProp then
        SetPedPreloadPropData(ped, slot, drawable, texture)
        waitUntil(function() return util.isTrue(HasPedPreloadPropDataFinished(ped)) end, PRELOAD_TIMEOUT_MS)
        SetPedPropIndex(ped, slot, drawable, texture, true)
        ReleasePedPreloadPropData(ped)
        return
    end

    SetPedPreloadVariationData(ped, slot, drawable, texture)
    waitUntil(function() return util.isTrue(HasPedPreloadVariationDataFinished(ped)) end, PRELOAD_TIMEOUT_MS)
    SetPedComponentVariation(ped, slot, drawable, texture, 0)
    ReleasePedPreloadVariationData(ped)
end

local function keptSlots(category, piece)
    if type(category.keep) ~= 'table' then
        return nil
    end

    local kept = { [HEAD] = true }

    for _, slot in ipairs(category.keep) do
        kept[slot] = true
    end

    if not piece.isProp then
        kept[piece.slot] = true
    end

    return kept
end

local function whyNotWearable(ped, piece, wornBy)
    local head = wornBy == 'item' and mannequin.EMPTY_HEAD or mannequin.TEST_HEAD

    if wornBy ~= 'person' and not mannequin.hasHead(ped, piece.gender, head) then
        return mannequin.NOT_LOADED
    end

    if piece.drawable >= drawableCount(ped, piece.slot, piece.isProp) then
        return 'This piece does not exist for this gender'
    end

    if piece.texture >= textureCount(ped, piece.slot, piece.drawable, piece.isProp) then
        return 'This texture does not exist for this piece'
    end
end

local function blendFace(ped, look)
    local face = math.floor(tonumber(look.Face) or 0)

    SetPedHeadBlendData(ped, face, face, 0, face, face, 0, 0.0, 0.0, 0.0, false)
    waitUntil(function() return util.isTrue(HasPedHeadBlendFinished(ped)) end, PRELOAD_TIMEOUT_MS)
end

local function dressBody(ped, look, category, piece)
    local kept = keptSlots(category, piece)

    for slot in pairs(subjects.COMPONENTS) do
        local isThePiece = not piece.isProp and slot == piece.slot
        local drawable = look.Base and look.Base[slot]

        if kept and not kept[slot] then
            SetPedComponentVariation(ped, slot, HIDDEN, 0, 0)
        elseif drawable and not isThePiece then
            wear(ped, slot, drawable, 0, false)
        end
    end
end

local function hideBody(ped, gender)
    for slot in pairs(subjects.COMPONENTS) do
        SetPedComponentVariation(ped, slot, HIDDEN, 0, 0)
    end

    mannequin.wearHead(ped, gender, mannequin.EMPTY_HEAD)
end

local function dress(ped, look, category, piece, wornBy)
    SetPedDefaultComponentVariation(ped)

    if wornBy == 'item' then
        hideBody(ped, piece.gender)
    elseif wornBy == 'person' then
        blendFace(ped, look)
        dressBody(ped, look, category, piece)
    else
        dressBody(ped, look, category, piece)
        mannequin.wearHead(ped, piece.gender, mannequin.TEST_HEAD)
    end

    if wornBy == 'blend' then
        blendFace(ped, look)
    end

    ClearAllPedProps(ped)
    wear(ped, piece.slot, piece.drawable, piece.texture, piece.isProp)
    Wait(0)
    Wait(0)
end

local function holdPose(ped, pose)
    if type(pose) ~= 'table' or type(pose.dict) ~= 'string' or type(pose.clip) ~= 'string' then
        return
    end

    if not pcall(lib.requestAnimDict, pose.dict, ANIM_LOAD_TIMEOUT_MS) then
        lib.print.warn(('pose %s %s did not load, the person stands without it'):format(pose.dict, pose.clip))
        return
    end

    local flag = math.floor(tonumber(pose.flag) or ANIM_LOOPING)
    local phase = util.clamp(pose.phase, 0.0, 1.0, 0.0, 0.001)

    TaskPlayAnim(ped, pose.dict, pose.clip, ANIM_BLEND, ANIM_BLEND, -1, flag, 0.0, false, false, false)
    waitUntil(function() return util.isTrue(IsEntityPlayingAnim(ped, pose.dict, pose.clip, 3)) end, POSE_START_TIMEOUT_MS)
    SetEntityAnimCurrentTime(ped, pose.dict, pose.clip, phase)
    SetEntityAnimSpeed(ped, pose.dict, pose.clip, 0.0)
end

local function regionBox(ped, region)
    local low, high

    for _, boneName in ipairs(region.bones or {}) do
        local bone = BONES[boneName]

        if bone then
            local at = GetPedBoneCoords(ped, bone, 0.0, 0.0, 0.0)
            local offset = GetOffsetFromEntityGivenWorldCoords(ped, at.x, at.y, at.z)

            if low then
                low = vector3(math.min(low.x, offset.x), math.min(low.y, offset.y), math.min(low.z, offset.z))
                high = vector3(math.max(high.x, offset.x), math.max(high.y, offset.y), math.max(high.z, offset.z))
            else
                low, high = offset, offset
            end
        end
    end

    if not low then
        return nil
    end

    local pad = tonumber(region.pad) or 0.1
    local below = pad + (tonumber(region.below) or 0.0)
    local above = pad + (tonumber(region.above) or 0.0)

    return low - vector3(pad, pad, below), high + vector3(pad, pad, above)
end

---Swaps the studio subject for a person of the gender wearing the one piece of the name: in the base outfit, or with
---every body part hidden when the piece is photographed on its own.
---@param session StudioSession
---@param name string
---@return integer? ped
---@return string? problem
function outfit.spawn(session, name)
    local piece = subjects.parseClothing(name)

    if not piece then
        return nil, 'Not a clothing name'
    end

    local category = categoryOf(piece)
    local region = regionOf(category)

    if not region then
        return nil, 'This category has no framing in config.lua'
    end

    local spawn = car.nextSpawn(session)
    local hash = loadPedModel(piece.gender)

    if not hash then
        return nil, 'Model did not load'
    end

    local function isCurrent()
        return car.isCurrentSpawn(session, spawn)
    end

    if not isCurrent() then
        SetModelAsNoLongerNeeded(hash)
        return nil, state.isStale(session) and 'The menu was closed' or 'Another subject was picked meanwhile'
    end

    local ped = createPed(piece.gender, hash, session.scene.studioCentre)

    if not ped then
        return nil, 'Model did not load'
    end

    local wornBy = mannequin.wornBy(session)
    local problem = whyNotWearable(ped, piece, wornBy)

    if problem then
        DeleteEntity(ped)
        return nil, problem
    end

    local look = lookOf(piece.gender)

    dress(ped, look, category, piece, wornBy)
    holdPose(ped, look.Pose)
    holdPose(ped, category.pose and config.Clothes.Poses[category.pose])
    Wait(POSE_SETTLE_MS)

    if not isCurrent() or not DoesEntityExist(ped) then
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end

        return nil, state.isStale(session) and 'The menu was closed' or 'Another subject was picked meanwhile'
    end

    local low, high = regionBox(ped, region)

    if not low then
        DeleteEntity(ped)
        return nil, 'The bones of this region are not in config.lua'
    end

    car.swap(session, ped, {
        kind = 'clothing',
        name = name,
        hash = hash,
        low = low,
        high = high,
        turn = tonumber(region.turn) or 0.0,
        hidesHead = category.hideHead == true and wornBy == 'person',
        camera = presetOf(session, piece),
    })
    nui.send('subject', { kind = 'clothing', name = name })

    if session.headTest then
        lib.print.info(('head test %s: %s'):format(wornBy, mannequin.describeHead(ped, piece.gender, mannequin.TEST_HEAD)))
    end

    return ped
end

---Draws a ball in the backdrop colour over the head, so the cut out picture of a top has no head.
---@param session StudioSession
---@param colour integer[]
function outfit.coverHead(session, colour)
    local carState = session.car
    local ped = carState.entity

    if not carState.hidesHead or not ped or not DoesEntityExist(ped) then
        return
    end

    local cover = config.Clothes.HeadCover
    local at = GetPedBoneCoords(ped, BONES.SKEL_Head, 0.0, 0.0, 0.0)

    DrawMarker(
        MARKER_SPHERE,
        at.x, at.y, at.z + cover.Lift,
        0.0, 0.0, 0.0,
        0.0, 0.0, GetEntityHeading(ped),
        cover.Width + 0.0, cover.Depth + 0.0, cover.Height + 0.0,
        colour[1], colour[2], colour[3], 255,
        false, false, 2, false, nil, nil, false
    )
end

return outfit
