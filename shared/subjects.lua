local util = require 'shared.util'

local subjects = {}

local MAX_NAME_LENGTH = 64
local MAX_DRAWABLE = 4095
local MAX_TEXTURE = 255

subjects.IMAGE_KINDS = { prop = true, clothing = true }
subjects.GENDERS = { male = true, female = true }
subjects.COMPONENTS = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true }
subjects.PED_PROPS = { [0] = true, [1] = true, [2] = true, [6] = true, [7] = true }
subjects.FOLDERS = { prop = 'props', clothing = 'clothing' }

---@class ClothingPiece
---@field gender 'male'|'female'
---@field isProp boolean
---@field slot integer
---@field drawable integer
---@field texture integer

---@param piece ClothingPiece
---@return string
function subjects.clothingName(piece)
    if piece.isProp then
        return ('%s_prop_%d_%d_%d'):format(piece.gender, piece.slot, piece.drawable, piece.texture)
    end

    return ('%s_%d_%d_%d'):format(piece.gender, piece.slot, piece.drawable, piece.texture)
end

---Reads a clothing name such as `male_11_15_0` or `female_prop_0_3_0`.
---@param name any
---@return ClothingPiece?
function subjects.parseClothing(name)
    if type(name) ~= 'string' or #name > MAX_NAME_LENGTH then
        return nil
    end

    local gender, slot, drawable, texture = name:match('^(%l+)_prop_(%d+)_(%d+)_(%d+)$')
    local isProp = gender ~= nil

    if not isProp then
        gender, slot, drawable, texture = name:match('^(%l+)_(%d+)_(%d+)_(%d+)$')
    end

    if not gender or not subjects.GENDERS[gender] then
        return nil
    end

    local piece = {
        gender = gender,
        isProp = isProp,
        slot = tonumber(slot),
        drawable = tonumber(drawable),
        texture = tonumber(texture),
    }
    local slots = isProp and subjects.PED_PROPS or subjects.COMPONENTS

    if not slots[piece.slot] or piece.drawable > MAX_DRAWABLE or piece.texture > MAX_TEXTURE then
        return nil
    end

    if subjects.clothingName(piece) ~= name then
        return nil
    end

    return piece
end

---@param kind any
---@param name any
---@return boolean
function subjects.isValidName(kind, name)
    if kind == 'prop' then
        return util.isValidModel(name)
    end

    if kind == 'clothing' then
        return subjects.parseClothing(name) ~= nil
    end

    return false
end

---The queue key of a subject: the model for a vehicle, `kind:name` for a picture.
---@param kind string
---@param name string
---@return string
function subjects.keyOf(kind, name)
    if kind == 'vehicle' then
        return name
    end

    return kind .. ':' .. name
end

---@param key any
---@return string? kind
---@return string? name
function subjects.parseKey(key)
    if type(key) ~= 'string' then
        return nil
    end

    local kind, name = key:match('^(%l+):(.+)$')

    if not kind then
        if util.isValidModel(key) then
            return 'vehicle', key
        end

        return nil
    end

    if subjects.IMAGE_KINDS[kind] and subjects.isValidName(kind, name) then
        return kind, name
    end

    return nil
end

---@param key any
---@return boolean
function subjects.isImageKey(key)
    local kind = subjects.parseKey(key)
    return kind ~= nil and kind ~= 'vehicle'
end

return subjects
