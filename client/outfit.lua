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
local POSE_SETTLE_MS = 150
local POSE_SETTLE_TIMEOUT_MS = 2000
local POSE_STILL = 0.0005
local ANIM_LOOPING = 1
local ANIM_BLEND = 8.0
local COUNT_DEPTH = 20.0
local HIDDEN = -1
local FACE_CLIP = 'pose_normal_1'
local STILL_FACE_CLIP = 'mood_sleeping_1'
local HEAD = 0
local HAIR = 2
local ARMS = 3
local SHOES = 6
local COVER_SEGMENTS = 12
local COVER_RINGS = 6
local ROTATION_ORDER = 2
local UNSEEN = 0
local LEVEL_SEGMENTS = 20
local PED_TYPE = { male = 4, female = 5 }
local MAKE_HEAD_INVISIBLE = 166
local HEAD_ROOM = 0.1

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
        or { rot = config.Studio.Rotation, height = config.Studio.Height }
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
    SetPedCanHeadIk(ped, false)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayGestureAnims(ped, false)
    SetPedCanPlayVisemeAnims(ped, false, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedCanUseAutoConversationLookat(ped, false)
    StopPedSpeaking(ped, true)
    DisablePedPainAudio(ped, true)
    SetFacialIdleAnimOverride(ped, FACE_CLIP, nil)
    SetEntityAlpha(ped, UNSEEN, false)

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

local function whyNotWearable(ped, piece)
    if piece.drawable >= drawableCount(ped, piece.slot, piece.isProp) then
        return 'This piece does not exist for this gender'
    end

    if piece.texture >= textureCount(ped, piece.slot, piece.drawable, piece.isProp) then
        return 'This texture does not exist for this piece'
    end
end

local function skinOf(id)
    for _, skin in ipairs(config.Clothes.Skins or {}) do
        if skin.id == id then
            return skin
        end
    end
end

---The look the studio person gets for a gender: face, skin, hair and hair colour from the saved settings.
---@param session StudioSession
---@param gender string
---@return table
local function personOf(session, gender)
    local suffix = gender == 'female' and 'Female' or 'Male'
    local settings = session.settings

    return {
        face = settings['personFace' .. suffix],
        skin = skinOf(settings['personSkin' .. suffix]),
        hair = settings['personHair' .. suffix],
        hairColour = settings['personHairColour' .. suffix],
        hides = { [ARMS] = settings.personArms == 'off', [SHOES] = settings.personShoes == 'off' },
    }
end

local function blendFace(ped, look, gender, person)
    local face = math.floor(tonumber(look.Face) or 0)
    local skinFirst, skinSecond, skinMix = face, face, 0.0

    if person then
        face = math.floor(tonumber(look.Faces and look.Faces[(tonumber(person.face) or 0) + 1]) or face)
        skinFirst, skinSecond, skinMix = face, face, 0.0

        local tone = person.skin and person.skin[gender]

        if type(tone) == 'table' then
            skinFirst = math.floor(tonumber(tone[1]) or face)
            skinSecond = math.floor(tonumber(tone[2]) or skinFirst)
            skinMix = util.clamp(tone[3], 0.0, 1.0, 0.0, 0.01)
        end
    end

    SetPedHeadBlendData(ped, face, face, 0, skinFirst, skinSecond, 0, 0.0, skinMix, 0.0, false)
    waitUntil(function() return util.isTrue(HasPedHeadBlendFinished(ped)) end, PRELOAD_TIMEOUT_MS)
end

local function hairOf(ped, person)
    local hair = math.floor(tonumber(person.hair) or 0)

    if hair < 0 then
        return HIDDEN
    end

    if hair < drawableCount(ped, HAIR, false) then
        return hair
    end
end

---The arms the game puts on together with a piece, so no skin pokes through a top.
---@param ped integer
---@param look table
---@param piece ClothingPiece
---@return table<integer, integer>
local function partsWornWith(ped, look, piece)
    local parts = {}

    if piece.isProp then
        return parts
    end

    local fitted = look.Fitted and look.Fitted[piece.slot]
    local arms = fitted and fitted[piece.drawable]

    if arms then
        parts[ARMS] = arms
        return parts
    end

    local hash = GetHashNameForComponent(ped, piece.slot, piece.drawable, piece.texture)

    if not hash or hash == 0 or piece.slot == ARMS then
        return parts
    end

    for index = 0, GetShopPedApparelForcedComponentCount(hash) - 1 do
        local _, drawable, slot = GetForcedComponent(hash, index)

        if slot == ARMS and drawable >= 0 and drawable < drawableCount(ped, slot, false) then
            parts[slot] = drawable
        end
    end

    return parts
end

local function dressBody(ped, look, category, piece, person)
    local kept = keptSlots(category, piece)
    local wornWith = partsWornWith(ped, look, piece)

    for slot in pairs(subjects.COMPONENTS) do
        local isThePiece = not piece.isProp and slot == piece.slot
        local drawable = wornWith[slot] or look.Base and look.Base[slot]

        if slot == HAIR and person then
            drawable = hairOf(ped, person) or drawable
        end

        local isTakenOff = person ~= nil and person.hides[slot] == true

        if not isThePiece and (isTakenOff or kept and not kept[slot] or drawable == HIDDEN) then
            SetPedComponentVariation(ped, slot, HIDDEN, 0, 0)
        elseif drawable and not isThePiece then
            wear(ped, slot, drawable, 0, false)
        end
    end
end

local function hideBody(ped)
    for slot in pairs(subjects.COMPONENTS) do
        SetPedComponentVariation(ped, slot, HIDDEN, 0, 0)
    end
end

---Dresses the ped for the picture and tells whether a cover has to hide its head.
---@param ped integer
---@param look table
---@param category table
---@param piece ClothingPiece
---@param wornBy string
---@param form? table
---@param variant? string
---@return boolean coversHead
local function dress(ped, look, category, piece, wornBy, form, variant, person)
    SetPedDefaultComponentVariation(ped)
    blendFace(ped, look, piece.gender, person)

    if wornBy == 'person' then
        dressBody(ped, look, category, piece, person)
    else
        hideBody(ped)
    end

    ClearAllPedProps(ped)
    wear(ped, piece.slot, piece.drawable, piece.texture, piece.isProp)

    if person and (tonumber(person.hairColour) or 0) > 0 then
        SetPedHairColor(ped, person.hairColour, person.hairColour)
    end

    Wait(0)
    Wait(0)

    if form then
        return mannequin.leavesHead(form, variant)
    end

    if wornBy == 'item' then
        return category.bare ~= true
    end

    return category.hideHead == true
end

local function coversOf(look, category, wornBy, form, variant)
    if form then
        return mannequin.coversOf(form, look, variant)
    end

    if wornBy == 'person' then
        return config.Clothes.Covers[category.covers]
    end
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

local function waitForStillPose(ped)
    local deadline = GetGameTimer() + POSE_SETTLE_TIMEOUT_MS
    local before

    repeat
        Wait(POSE_SETTLE_MS)

        if not DoesEntityExist(ped) then
            return
        end

        local hands = GetPedBoneCoords(ped, BONES.SKEL_L_Hand, 0.0, 0.0, 0.0) + GetPedBoneCoords(ped, BONES.SKEL_R_Hand, 0.0, 0.0, 0.0)
        local isStill = before ~= nil and #(hands - before) < POSE_STILL
        before = hands
    until isStill or GetGameTimer() > deadline
end

local function withHead(region)
    local bones = { 'SKEL_Head' }

    for _, boneName in ipairs(region.bones or {}) do
        bones[#bones + 1] = boneName
    end

    local shown = {}

    for key, value in pairs(region) do
        shown[key] = value
    end

    shown.bones = bones
    shown.above = HEAD_ROOM

    return shown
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

    local shift = region.shift or {}
    local moved = vector3(tonumber(shift[1]) or 0.0, tonumber(shift[2]) or 0.0, tonumber(shift[3]) or 0.0)

    return low + moved - vector3(pad, pad, below), high + moved + vector3(pad, pad, above)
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
    local problem = whyNotWearable(ped, piece)

    if problem then
        DeleteEntity(ped)
        return nil, problem
    end

    local look = lookOf(piece.gender)
    local centre = session.scene.studioCentre
    local form, variant

    SetEntityCoordsNoOffset(ped, centre.x, centre.y, centre.z - GetModelDimensions(hash).z, false, false, false)

    if wornBy == 'mannequin' then
        form = select(2, mannequin.formFor(session, category, piece))
        variant = mannequin.variantOf(look, piece)
    end

    local person = wornBy == 'person' and personOf(session, piece.gender) or nil
    local showsHead = person ~= nil and session.settings.personHead == 'on' and category.on ~= 'head'
    local coversHead = dress(ped, look, category, piece, wornBy, form, variant, person) and not showsHead

    if not form and category.bare == true and wornBy == 'item' then
        SetFacialIdleAnimOverride(ped, STILL_FACE_CLIP, nil)
    elseif wornBy == 'person' then
        SetFacialIdleAnimOverride(ped, config.Clothes.Expressions[session.settings.expression] or FACE_CLIP, nil)
    end

    holdPose(ped, look.Pose)
    holdPose(ped, category.pose and config.Clothes.Poses[category.pose])
    waitForStillPose(ped)

    if not isCurrent() or not DoesEntityExist(ped) then
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end

        return nil, state.isStale(session) and 'The menu was closed' or 'Another subject was picked meanwhile'
    end

    local low, high = regionBox(ped, showsHead and withHead(region) or region)

    if not low then
        DeleteEntity(ped)
        return nil, 'The bones of this region are not in config.lua'
    end

    local parts
    local headAlone = form and category.bare == true and mannequin.headAlone(form) or nil
    local alone, bareHidesForms

    if form then
        parts, problem = mannequin.attach(ped, piece.gender, mannequin.partsOf(form, category, variant), false)

        if not parts then
            DeleteEntity(ped)
            return nil, problem
        end

        mannequin.paint(session.settings.mannequinColour)

        if headAlone then
            alone = { headAlone }
        elseif form.covers and #parts > 0 then
            bareHidesForms = true
        end
    end

    if not isCurrent() then
        mannequin.remove(parts)
        DeleteEntity(ped)
        return nil, state.isStale(session) and 'The menu was closed' or 'Another subject was picked meanwhile'
    end

    local isHeadPiece = category.on == 'head'
    local hidesRealHead = not isHeadPiece and not showsHead and (form ~= nil and #parts > 0 or wornBy == 'item' or category.hideHead == true)
    local reachesFloor = category.region == 'feet' or category.region == 'legs'
    local grounded = form == config.Clothes.Mannequin.Forms.full and reachesFloor

    car.swap(session, ped, {
        kind = 'clothing',
        name = name,
        hash = hash,
        low = low,
        high = high,
        turn = tonumber(region.turn) or 0.0,
        hidesHead = coversHead,
        crop = category.crop == true and wornBy ~= 'item',
        covers = coversOf(look, category, wornBy, form, variant),
        piece = piece,
        attached = parts,
        isCutFromBare = alone ~= nil or bareHidesForms == true or category.bare == true and wornBy == 'item',
        bareHidesForms = bareHidesForms == true,
        hidesRealHead = hidesRealHead,
        grounded = grounded,
        isSunless = isHeadPiece and (alone ~= nil or category.bare == true and wornBy == 'item'),
        coversPreview = wornBy == 'item' and category.bare == true and not isHeadPiece,
        formAlone = alone,
        camera = presetOf(session, piece),
    })
    ResetEntityAlpha(ped)
    mannequin.reveal(parts)
    nui.send('subject', { kind = 'clothing', name = name })

    return ped
end

---What the page needs to draw the person look choices: skin swatches, face counts and the real hair colours.
---@return table
function outfit.personView()
    local skins = {}
    local hairColours = {}

    for _, skin in ipairs(config.Clothes.Skins or {}) do
        skins[#skins + 1] = { id = skin.id, name = skin.name, colour = skin.colour }
    end

    for _, index in ipairs(config.Clothes.HairColours or {}) do
        local r, g, b = GetPedHairRgbColor(index)
        hairColours[#hairColours + 1] = { id = index, colour = ('#%02x%02x%02x'):format(r or 0, g or 0, b or 0) }
    end

    return {
        skins = skins,
        hairColours = hairColours,
        faces = { male = #(lookOf('male').Faces or {}), female = #(lookOf('female').Faces or {}) },
    }
end

---Shows the head form on its own for the shots a head piece is laid over: the ped and the forms on it are not
---drawn, and the form of config.lua stands free at exactly the place it has on the bone. Puts everything back after.
---@param session StudioSession
---@param isAlone boolean
---@return boolean ok
function outfit.showFormAlone(session, isAlone)
    local carState = session.car
    local ped = carState.entity

    mannequin.remove(carState.alone)
    carState.alone = nil

    if not ped or not DoesEntityExist(ped) then
        return false
    end

    if isAlone then
        local piece = carState.piece
        local forms = piece and carState.formAlone and mannequin.attach(ped, piece.gender, carState.formAlone)

        if not forms then
            return false
        end

        Wait(0)

        for _, form in ipairs(forms) do
            local at, turn = GetEntityCoords(form), GetEntityRotation(form, ROTATION_ORDER)

            DetachEntity(form, false, false)
            FreezeEntityPosition(form, true)
            SetEntityCoordsNoOffset(form, at.x, at.y, at.z, false, false, false)
            SetEntityRotation(form, turn.x, turn.y, turn.z, ROTATION_ORDER, false)
        end

        carState.alone = forms
    end

    SetEntityVisible(ped, not isAlone, false)

    for _, form in ipairs(carState.attached or {}) do
        if DoesEntityExist(form) then
            SetEntityVisible(form, not isAlone, false)
        end
    end

    return true
end

---Puts the piece of the studio on the person or takes it off, for the shot that tells the piece from the head. Forms
---that end below the real head are hidden with the piece, so only the head is left in that shot.
---@param session StudioSession
---@param isShown boolean
function outfit.showPiece(session, isShown)
    local ped, piece = session.car.entity, session.car.piece

    if not piece or not ped or not DoesEntityExist(ped) then
        return
    end

    if session.car.bareHidesForms then
        for _, form in ipairs(session.car.attached or {}) do
            if DoesEntityExist(form) then
                SetEntityVisible(form, isShown, false)
            end
        end
    end

    if isShown then
        wear(ped, piece.slot, piece.drawable, piece.texture, piece.isProp)
    elseif piece.isProp then
        ClearPedProp(ped, piece.slot)
    else
        SetPedComponentVariation(ped, piece.slot, HIDDEN, 0, 0)
    end
end

local coverShape

local function coverTriangles()
    if coverShape then
        return coverShape
    end

    local function at(ring, segment)
        local tilt = math.pi * ring / COVER_RINGS
        local turn = 2 * math.pi * segment / COVER_SEGMENTS

        return { math.sin(tilt) * math.cos(turn), math.sin(tilt) * math.sin(turn), math.cos(tilt) }
    end

    coverShape = {}

    for ring = 0, COVER_RINGS - 1 do
        for segment = 0, COVER_SEGMENTS - 1 do
            local a, b = at(ring, segment), at(ring, segment + 1)
            local c, d = at(ring + 1, segment + 1), at(ring + 1, segment)

            coverShape[#coverShape + 1] = { a, b, c }
            coverShape[#coverShape + 1] = { a, c, d }
        end
    end

    return coverShape
end

local function drawLevelCover(shape, ped, heading, colour)
    local middle = shape.Middle
    local at = middle and GetOffsetFromEntityInWorldCoords(ped, middle[1], middle[2], 0.0) or GetPedBoneCoords(ped, BONES.SKEL_Head, 0.0, 0.0, 0.0)
    local base = GetEntityCoords(ped).z
    local cos, sin = math.cos(heading), math.sin(heading)
    local forward = tonumber(shape.Forward) or 0.0
    local x, y = at.x - sin * forward, at.y + cos * forward
    local bottom, top = base + shape.Bottom, base + shape.Top
    local halfWidth, halfDepth = shape.Width / 2, shape.Depth / 2
    local r, g, b = colour[1], colour[2], colour[3]

    local function rim(segment)
        local turn = 2 * math.pi * segment / LEVEL_SEGMENTS
        local across, along = math.cos(turn) * halfWidth, math.sin(turn) * halfDepth

        return x + across * cos - along * sin, y + across * sin + along * cos
    end

    local function face(ax, ay, az, bx, by, bz, cx, cy, cz)
        DrawPoly(ax, ay, az, bx, by, bz, cx, cy, cz, r, g, b, 255)
        DrawPoly(cx, cy, cz, bx, by, bz, ax, ay, az, r, g, b, 255)
    end

    for segment = 0, LEVEL_SEGMENTS - 1 do
        local ax, ay = rim(segment)
        local bx, by = rim(segment + 1)

        face(ax, ay, bottom, bx, by, bottom, bx, by, top)
        face(ax, ay, bottom, bx, by, top, ax, ay, top)
        face(x, y, bottom, ax, ay, bottom, bx, by, bottom)
        face(x, y, top, ax, ay, top, bx, by, top)
    end
end

local function drawCover(shape, ped, heading, colour)
    if shape.Bottom then
        drawLevelCover(shape, ped, heading, colour)
        return
    end

    local at = GetPedBoneCoords(ped, BONES[shape.Bone] or BONES.SKEL_Head, 0.0, 0.0, 0.0)
    local cos, sin = math.cos(heading), math.sin(heading)
    local forward = tonumber(shape.Forward) or 0.0
    local centre = vector3(at.x - sin * forward, at.y + cos * forward, at.z + shape.Lift)
    local halfWidth, halfDepth, halfHeight = shape.Width / 2, shape.Depth / 2, shape.Height / 2
    local r, g, b = colour[1], colour[2], colour[3]

    local function place(point)
        local x, y = point[1] * halfWidth, point[2] * halfDepth

        return centre.x + x * cos - y * sin, centre.y + x * sin + y * cos, centre.z + point[3] * halfHeight
    end

    for _, triangle in ipairs(coverTriangles()) do
        local ax, ay, az = place(triangle[1])
        local bx, by, bz = place(triangle[2])
        local cx, cy, cz = place(triangle[3])

        DrawPoly(ax, ay, az, bx, by, bz, cx, cy, cz, r, g, b, 255)
        DrawPoly(cx, cy, cz, bx, by, bz, ax, ay, az, r, g, b, 255)
    end
end

---Keeps the real head of the person undrawn for a piece that is not on the head and is shown without the head, so no
---face shows through a form and no neck skin shows above a collar or a form. The game forgets the flag every frame.
---@param session StudioSession
function outfit.hideRealHead(session)
    local carState = session.car
    local ped = carState.entity

    if carState.hidesRealHead and ped and DoesEntityExist(ped) then
        SetPedResetFlag(ped, MAKE_HEAD_INVISIBLE, true)
    end
end

---Draws covers in the backdrop colour: rounded ones over the head and the neck, so the cut out picture has no head,
---or only the live view when the photo itself tells the piece from the head with a shot without the piece,
---and level ones where a mannequin form ends in a flat cap below the real head.
---@param session StudioSession
---@param colour integer[]
function outfit.coverHead(session, colour)
    local carState = session.car
    local ped = carState.entity

    if not ped or not DoesEntityExist(ped) then
        return
    end

    if carState.alone or session.isShooting and carState.isCutFromBare then
        return
    end

    local heading = math.rad(GetEntityHeading(ped))

    if carState.hidesHead or carState.coversPreview then
        for _, shape in ipairs(config.Clothes.HeadCover) do
            drawCover(shape, ped, heading, colour)
        end
    end

    for _, shape in ipairs(carState.covers or {}) do
        drawCover(shape, ped, heading, colour)
    end
end

return outfit
