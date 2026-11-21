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
local FORM_LOD_DISTANCE = 10000
local AUTO = 'auto'
local NO_FORM = 'none'

local paintTexture
local isPainted = false

local function modelOf(gender, part)
    return joaat(config.Clothes.Mannequin.Models[gender]:format(part))
end

local function hasModels(parts)
    for _, part in ipairs(parts or {}) do
        if not util.isTrue(IsModelInCdimage(modelOf('male', part))) or not util.isTrue(IsModelInCdimage(modelOf('female', part))) then
            return false
        end
    end

    return true
end

local function partLists(form)
    return { form.parts, form.slim, form.shoes, form.left, form.right }
end

local function isAvailable(form)
    for _, parts in pairs(partLists(form)) do
        if not hasModels(parts) then
            return false
        end
    end

    return true
end

---True while the resource with the mannequin forms runs.
---@return boolean
function mannequin.isStarted()
    return GetResourceState(RESOURCE) == 'started'
end

---Whether the forms can be used: the resource runs and it has the forms this studio is made for.
---@return 'ready'|'missing'|'old'
function mannequin.status()
    if not mannequin.isStarted() then
        return 'missing'
    end

    return hasModels({ config.Clothes.Mannequin.Probe }) and 'ready' or 'old'
end

---The forms of config.lua whose models the running resource has, with the body parts each one carries.
---@return { id: string, carries: string[] }[]
function mannequin.forms()
    local forms = {}

    if mannequin.status() ~= 'ready' then
        return forms
    end

    for _, name in ipairs(config.Clothes.Mannequin.Order) do
        local form = config.Clothes.Mannequin.Forms[name]

        if form and isAvailable(form) then
            forms[#forms + 1] = { id = name, carries = form.carries or {} }
        end
    end

    return forms
end

local function bodyParts(categories)
    local parts = {}

    for slot, category in pairs(categories) do
        parts[tostring(slot)] = category.on
    end

    return parts
end

---What the page needs to know about the mannequin: whether it can be used, its forms, the usual form of each body
---part and the body part of each clothes category.
---@return table
function mannequin.view()
    return {
        status = mannequin.status(),
        forms = mannequin.forms(),
        usual = config.Clothes.Mannequin.Usual,
        components = bodyParts(config.Clothes.Components),
        props = bodyParts(config.Clothes.PedProps),
    }
end

---How the piece of the session is worn: by a person, by nobody or by the mannequin.
---@param session StudioSession
---@return 'person'|'item'|'mannequin'
function mannequin.wornBy(session)
    local wornBy = session.settings.wornBy

    if wornBy == 'mannequin' and mannequin.status() ~= 'ready' then
        return 'person'
    end

    return wornBy
end

local function carries(form, region)
    for _, carried in ipairs(form.carries or {}) do
        if carried == region then
            return true
        end
    end

    return false
end

---True when the form takes the place of the real head, so the real head must not be drawn under it.
---@param form table
---@return boolean
function mannequin.carriesHead(form)
    return carries(form, 'head')
end

---The form a piece is shown on: the one picked for the gender when it carries the body part of the piece and the
---resource has it, the usual one of that body part otherwise.
---@param session StudioSession
---@param category table
---@param piece ClothingPiece
---@return string name
---@return table form
function mannequin.formFor(session, category, piece)
    local forms = config.Clothes.Mannequin.Forms
    local picked = session.settings[piece.gender == 'female' and 'mannequinFormFemale' or 'mannequinFormMale']
    local form = picked ~= AUTO and forms[picked]

    if form and carries(form, category.on) and isAvailable(form) then
        return picked, form
    end

    local usual = config.Clothes.Mannequin.Usual[category.on] or 'full'

    return usual, forms[usual] or forms.full
end

---How a single piece asks to be shown, when the look of its gender names it: `boots` for shoes with a shaft, `none`
---for pieces that bring their own skin and stand without a form.
---@param look table
---@param piece ClothingPiece
---@return string?
function mannequin.variantOf(look, piece)
    local pieces = not piece.isProp and look.Mannequin and look.Mannequin.Pieces
    local own = pieces and pieces[piece.slot]

    return own and own[piece.drawable] or nil
end

---True when the real head stands free beside or above a form and no level cover of the form hides it.
---@param form table
---@param variant? string
---@return boolean
function mannequin.leavesHead(form, variant)
    return variant == NO_FORM or not carries(form, 'head') and not form.covers
end

---The models of a form for a piece: slim where clothes lie on the form, with slim ankles for shoes, one side for a
---piece on a wrist.
---@param form table
---@param category table
---@param variant? string
---@return string[]
function mannequin.partsOf(form, category, variant)
    if variant == NO_FORM then
        return {}
    end

    if category.side and form[category.side] then
        return form[category.side]
    end

    if variant and form[variant] and hasModels(form[variant]) then
        return form[variant]
    end

    if category.fit == 'shoes' and form.shoes then
        return form.shoes
    end

    if category.fit and form.slim then
        return form.slim
    end

    return form.parts or {}
end

---The level covers in the backdrop colour a form needs, such as the one over the real head above a neck cap.
---@param form table
---@param look table
---@param variant? string
---@return table[]?
function mannequin.coversOf(form, look, variant)
    local covers = {}

    if variant == NO_FORM then
        return nil
    end

    for _, name in ipairs(form.covers or {}) do
        local cover = config.Clothes.Mannequin.Covers[name]
        local from = cover and look.Mannequin and tonumber(look.Mannequin[cover.From])

        if cover and from then
            local to = from + cover.Rise

            covers[#covers + 1] = {
                Bottom = math.min(from, to),
                Top = math.max(from, to),
                Width = cover.Width,
                Depth = cover.Depth,
                Forward = cover.Forward,
                Middle = cover.Middle and look.Mannequin[cover.Middle],
            }
        end
    end

    return #covers > 0 and covers or nil
end

---The head that is photographed on its own for a head piece, with the ped not drawn: the first model of config.lua
---the running resource has. Nil for every other form.
---@param form table
---@return string?
function mannequin.headAlone(form)
    if form ~= config.Clothes.Mannequin.Forms.head then
        return nil
    end

    for _, part in ipairs(config.Clothes.Mannequin.HeadAlone or {}) do
        if config.Clothes.Mannequin.Bones[part] and hasModels({ part }) then
            return part
        end
    end
end

---Shows forms that were attached unseen.
---@param forms? integer[]
function mannequin.reveal(forms)
    for _, form in ipairs(forms or {}) do
        if DoesEntityExist(form) then
            SetEntityVisible(form, true, false)
        end
    end
end

---Deletes mannequin forms.
---@param forms? integer[]
function mannequin.remove(forms)
    for _, form in ipairs(forms or {}) do
        if DoesEntityExist(form) then
            DeleteEntity(form)
        end
    end
end

---Colours the mannequin by swapping its one shared texture for a plain colour.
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

    if isPainted then
        RemoveReplaceTexture(texture.dict, texture.name)
    end

    AddReplaceTexture(texture.dict, texture.name, PAINT_DICT, PAINT_NAME)
    isPainted = true
end

---Gives the mannequin its own texture back.
function mannequin.clearPaint()
    if isPainted then
        local texture = config.Clothes.Mannequin.Texture

        RemoveReplaceTexture(texture.dict, texture.name)
        isPainted = false
    end
end

---Creates the models of a form and fixes each one to its bone of the person, whose pose they are made for.
---@param ped integer
---@param gender string
---@param parts string[]
---@param isShown? boolean
---@return integer[]? attached
---@return string? problem
function mannequin.attach(ped, gender, parts, isShown)
    local at = GetEntityCoords(ped)
    local attached = {}

    for _, part in ipairs(parts) do
        local bone = config.Clothes.Mannequin.Bones[part]
        local hash = modelOf(gender, part)

        if not bone or not util.isTrue(IsModelInCdimage(hash)) or not pcall(lib.requestModel, hash, MODEL_LOAD_TIMEOUT_MS) then
            mannequin.remove(attached)
            return nil, ('The mannequin form %s did not load'):format(part)
        end

        local object = CreateObjectNoOffset(hash, at.x, at.y, at.z, false, false, false)
        SetModelAsNoLongerNeeded(hash)

        if object == 0 then
            mannequin.remove(attached)
            return nil, ('The mannequin form %s did not load'):format(part)
        end

        SetEntityCollision(object, false, false)
        SetEntityVisible(object, isShown ~= false, false)
        SetEntityLodDist(object, FORM_LOD_DISTANCE)
        AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, bone), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, ROTATION_ORDER, true)
        attached[#attached + 1] = object
    end

    return attached
end

local function tellPage(resource)
    if resource == RESOURCE and state.session then
        SetTimeout(0, function()
            nui.send('mannequin', mannequin.view())
        end)
    end
end

AddEventHandler('onClientResourceStart', tellPage)

AddEventHandler('onClientResourceStop', function(resource)
    if resource == RESOURCE then
        isPainted = false

        if state.session then
            nui.send('mannequin', { status = 'missing' })
        end
    end
end)

return mannequin
