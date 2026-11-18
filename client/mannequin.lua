local config = require 'config'
local nui = require 'client.nui'
local state = require 'client.state'
local util = require 'shared.util'

local mannequin = {}

local RESOURCE = 'evolent_studio_mannequin'
local MODEL_LOAD_TIMEOUT_MS = 10000
local PAINT_DICT = 'evolent_studio_mannequin'
local PAINT_NAME = 'colour'
local PAINT_SIZE = 4
local ROTATION_ORDER = 2
local PART_LOD_DISTANCE = 10000
local VARIANTS = { '_slim$', '_wide$' }

local paintTexture
local isPainted = false

---True while the resource with the mannequin parts runs.
---@return boolean
function mannequin.isStarted()
    return GetResourceState(RESOURCE) == 'started'
end

---How the piece of the session is worn: by a person, by nobody or by the mannequin.
---@param session StudioSession
---@return 'person'|'item'|'mannequin'
function mannequin.wornBy(session)
    local wornBy = session.settings.wornBy

    if wornBy == 'mannequin' and not mannequin.isStarted() then
        return 'person'
    end

    return wornBy
end

---The name of the set of mannequin parts a piece is shown on: its own from the look of the gender, or that of its category.
---@param look table
---@param category table
---@param piece ClothingPiece
---@return string
function mannequin.setName(look, category, piece)
    local own = not piece.isProp and look.Mannequin and look.Mannequin[piece.slot]

    return own and own[piece.drawable] or category.mannequin or 'top'
end

---The parts of a set.
---@param name string
---@return string[]
function mannequin.setOf(name)
    local sets = config.Clothes.Mannequin.Sets
    return sets[name] or sets.top
end

local function hasPart(parts, name)
    for _, part in ipairs(parts) do
        if part:find('^' .. name) then
            return true
        end
    end

    return false
end

---True when the head part is among the parts, so the real head needs no cover.
---@param parts string[]
---@return boolean
function mannequin.hasHead(parts)
    return hasPart(parts, 'head')
end

---The covers in the backdrop colour that end the parts of a set cleanly, such as the bust under a head.
---@param name string
---@return table[]?
function mannequin.coversOf(name)
    return config.Clothes.Mannequin.Covers[name]
end

local function boneOf(part)
    local name = part

    for _, variant in ipairs(VARIANTS) do
        name = name:gsub(variant, '')
    end

    return config.Clothes.Mannequin.Bones[name]
end

---Deletes mannequin parts.
---@param parts? integer[]
function mannequin.remove(parts)
    for _, part in ipairs(parts or {}) do
        if DoesEntityExist(part) then
            DeleteEntity(part)
        end
    end
end

---Colours every part of the mannequin by swapping its one shared texture for a plain colour.
---@param hex string
function mannequin.paint(hex)
    local texture = config.Clothes.Mannequin.Texture
    local r, g, b = util.rgbOf(hex)

    if not paintTexture then
        paintTexture = CreateRuntimeTexture(CreateRuntimeTxd(PAINT_DICT), PAINT_NAME, PAINT_SIZE, PAINT_SIZE)
    end

    for x = 0, PAINT_SIZE - 1 do
        for y = 0, PAINT_SIZE - 1 do
            SetRuntimeTexturePixel(paintTexture, x, y, r, g, b, 255)
        end
    end

    CommitRuntimeTexture(paintTexture)

    if not isPainted then
        AddReplaceTexture(texture.dict, texture.name, PAINT_DICT, PAINT_NAME)
        isPainted = true
    end
end

---Gives the mannequin its own texture back.
function mannequin.clearPaint()
    if isPainted then
        local texture = config.Clothes.Mannequin.Texture

        RemoveReplaceTexture(texture.dict, texture.name)
        isPainted = false
    end
end

---Creates the parts and fixes each one to its bone of the person, whose pose they are made for.
---@param ped integer
---@param gender string
---@param parts string[]
---@return integer[]? attached
---@return string? problem
function mannequin.attach(ped, gender, parts)
    local pattern = config.Clothes.Mannequin.Models[gender]
    local at = GetEntityCoords(ped)
    local attached = {}

    for _, part in ipairs(parts) do
        local bone = boneOf(part)
        local hash = joaat(pattern:format(part))

        if not bone or not util.isTrue(IsModelInCdimage(hash)) or not pcall(lib.requestModel, hash, MODEL_LOAD_TIMEOUT_MS) then
            mannequin.remove(attached)
            return nil, ('The mannequin part %s did not load'):format(part)
        end

        local object = CreateObjectNoOffset(hash, at.x, at.y, at.z, false, false, false)
        SetModelAsNoLongerNeeded(hash)

        if object == 0 then
            mannequin.remove(attached)
            return nil, ('The mannequin part %s did not load'):format(part)
        end

        SetEntityCollision(object, false, false)
        SetEntityLodDist(object, PART_LOD_DISTANCE)
        AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, bone), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, ROTATION_ORDER, true)
        attached[#attached + 1] = object
    end

    return attached
end

local function tellPage(resource, isStarted)
    if resource == RESOURCE and state.session then
        nui.send('mannequin', { ready = isStarted })
    end
end

AddEventHandler('onClientResourceStart', function(resource)
    tellPage(resource, true)
end)

AddEventHandler('onClientResourceStop', function(resource)
    tellPage(resource, false)

    if resource == RESOURCE then
        isPainted = false
    end
end)

return mannequin
