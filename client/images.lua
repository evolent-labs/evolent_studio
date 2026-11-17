local net = require 'shared.net'
local nui = require 'client.nui'
local state = require 'client.state'
local subjects = require 'shared.subjects'
local util = require 'shared.util'

local images = {}

local IMAGE_REQUEST_TIMEOUT_MS = 30000
local UPLOAD_TIMEOUT_MS = 60000
local IMAGE_CACHE_LIMIT = 300

local imageCache = {}
local imageCount = 0
local imageRequests = {}
local pendingUploads = {}

local function remember(key, entry)
    if not imageCache[key] then
        imageCount += 1
    end

    if imageCount > IMAGE_CACHE_LIMIT then
        table.wipe(imageCache)
        imageCount = 1
    end

    imageCache[key] = entry
end

net.on('image', function(kind, name, version, image, isBusy)
    local key = subjects.keyOf(kind, name)

    if not isBusy then
        remember(key, { version = version, image = image or nil })
    end

    util.resolveReply(imageRequests, key, true)
end)

---The stored picture of a prop or a piece of clothing, asked from the server when the cached one is older than `version`.
---@param kind string
---@param name string
---@param version? integer
---@return string? image
---@return integer? version
function images.imageOf(kind, name, version)
    local key = subjects.keyOf(kind, name)
    local cached = imageCache[key]

    if cached and (version == nil or cached.version >= version) then
        return cached.image, cached.version
    end

    local request = imageRequests[key]

    if not request then
        request = util.expectReply(imageRequests, key, IMAGE_REQUEST_TIMEOUT_MS, false)
        net.send('image:request', kind, name)
    end

    Citizen.Await(request)
    cached = imageCache[key]

    if cached then
        return cached.image, cached.version
    end
end

---@param kind string
---@param name string
function images.forget(kind, name)
    local key = subjects.keyOf(kind, name)

    if imageCache[key] then
        imageCache[key] = nil
        imageCount -= 1
    end
end

local function readSubject(data)
    if type(data) ~= 'table' then
        return nil
    end

    local kind = data.kind
    local name = kind == 'prop' and util.modelName(data.name) or data.name

    if subjects.isValidName(kind, name) then
        return kind, name
    end
end

exports('GetImage', function(kind, name, cb)
    if type(cb) ~= 'function' and type(cb) ~= 'table' then
        return
    end

    kind, name = readSubject({ kind = kind, name = name })

    CreateThread(function()
        cb(kind and images.imageOf(kind, name) or nil)
    end)
end)

nui.on('image', function(data, cb)
    local kind, name = readSubject(data)

    if not kind then
        cb({})
        return
    end

    CreateThread(function()
        cb({ image = images.imageOf(kind, name, tonumber(data.version)) })
    end)
end)

nui.on('images', function(_, cb)
    cb({ ok = true })
    net.send('images')
end)

net.on('images', function(lists)
    if state.session and type(lists) == 'table' then
        nui.send('images', { props = lists.props, clothes = lists.clothes })
    end
end)

nui.onStudioAction('image:delete', function(_, data)
    local kind, name = readSubject(data)

    if not kind then
        return
    end

    CreateThread(function()
        if not net.await('image:delete', kind, name) then return end

        images.forget(kind, name)

        if state.session then
            nui.send('image', { kind = kind, name = name, status = 'missing' })
        end
    end)
end)

net.on('image:uploaded', function(kind, name, ok, urlOrError)
    local reply = { ok = ok }

    if ok then
        reply.url = urlOrError
    else
        reply.error = urlOrError
    end

    util.resolveReply(pendingUploads, subjects.keyOf(kind, name), reply)
end)

nui.on('image:upload', function(data, cb)
    local kind, name = readSubject(data)
    local key = kind and subjects.keyOf(kind, name)
    local canUpload = state.session and key and not pendingUploads[key] and type(data.image) == 'string'

    if not canUpload then
        cb({ ok = false, error = 'Could not be uploaded' })
        return
    end

    local reply = util.expectReply(
        pendingUploads,
        key,
        UPLOAD_TIMEOUT_MS,
        { ok = false, error = 'No answer from the server' }
    )

    net.sendLarge('image:upload', kind, name, data.image)

    CreateThread(function()
        cb(Citizen.Await(reply))
    end)
end)

return images
