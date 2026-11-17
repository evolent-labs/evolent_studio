local nui = require 'client.nui'
local state = require 'client.state'
local util = require 'shared.util'

local mannequin = {}

local RESOURCE = 'evolent_studio_mannequin'
local COLLECTIONS = { male = 'mp_m_evolent_mannequin', female = 'mp_f_evolent_mannequin' }
local HEAD = 0

mannequin.EMPTY_HEAD = 0
mannequin.TEST_HEAD = 1
mannequin.NOT_LOADED = 'The mannequin files are not loaded. Restart the server with evolent_studio_mannequin started.'

---True while the resource with the mannequin parts runs.
---@return boolean
function mannequin.isStarted()
    return GetResourceState(RESOURCE) == 'started'
end

---How the piece of the session is worn: by a person, by nobody, or by a person with the test head.
---@param session StudioSession
---@return 'person'|'item'|'head'|'blend'
function mannequin.wornBy(session)
    if not mannequin.isStarted() then
        return 'person'
    end

    if session.headTest then
        return session.headTest
    end

    return session.settings.wornBy == 'item' and 'item' or 'person'
end

---@param ped integer
---@param gender string
---@param head integer
---@return boolean
function mannequin.hasHead(ped, gender, head)
    return util.isTrue(IsPedCollectionComponentVariationValid(ped, HEAD, COLLECTIONS[gender], head, 0))
end

---Puts a head of the mannequin collection on a ped that has no head blend.
---@param ped integer
---@param gender string
---@param head integer
function mannequin.wearHead(ped, gender, head)
    SetPedCollectionComponentVariation(ped, HEAD, COLLECTIONS[gender], head, 0, 0)
end

---What the game says about the head the ped wears, for the head test.
---@param ped integer
---@param gender string
---@param head integer
---@return string
function mannequin.describeHead(ped, gender, head)
    local collection = COLLECTIONS[gender]
    local wanted = GetPedDrawableGlobalIndexFromCollection(ped, HEAD, collection, head)
    local worn = GetPedDrawableVariation(ped, HEAD)
    local wornCollection = GetPedCollectionNameFromDrawable(ped, HEAD, worn)
    local wornLocal = GetPedCollectionLocalIndexFromDrawable(ped, HEAD, worn)

    return ('head %s of %s is drawable %s, the ped wears drawable %s (%s, local %s) out of %s'):format(
        head,
        collection,
        wanted,
        worn,
        wornCollection and wornCollection ~= '' and wornCollection or 'base game',
        wornLocal,
        GetNumberOfPedDrawableVariations(ped, HEAD)
    )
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
end)

return mannequin
