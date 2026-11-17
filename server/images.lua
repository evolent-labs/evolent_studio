local subjects = require 'shared.subjects'
local util = require 'shared.util'

local images = {}

local RETRY_MS = 5000
local IMAGE_CACHE_LIMIT = 20

local versionOf = { prop = {}, clothing = {} }
local urlOf = { prop = {}, clothing = {} }
local propOfHash = {}
local imageCache = {}
local isReady = false

local function rememberImage(kind, name, version)
    versionOf[kind][name] = version

    if kind == 'prop' then
        propOfHash[GetHashKey(name)] = name
    end
end

local function createTable()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `evolent_studio_images` (
        `kind` VARCHAR(16) NOT NULL,
        `name` VARCHAR(64) NOT NULL,
        `image` MEDIUMTEXT NOT NULL,
        `updated_at` INT NOT NULL,
        `size` INT NOT NULL DEFAULT 0,
        `url` VARCHAR(500) NULL,
        PRIMARY KEY (`kind`, `name`)
    )]])
end

local function loadImageIndex()
    local rows = MySQL.query.await('SELECT `kind`, `name`, `updated_at`, `url` FROM `evolent_studio_images`')

    for _, row in ipairs(rows or {}) do
        if subjects.IMAGE_KINDS[row.kind] then
            rememberImage(row.kind, row.name, row.updated_at)
            urlOf[row.kind][row.name] = row.url
        end
    end
end

CreateThread(function()
    while true do
        local ok, problem = pcall(function()
            createTable()
            loadImageIndex()
        end)

        if ok then
            break
        end

        lib.print.warn(('image table not ready, trying again: %s'):format(problem))
        Wait(RETRY_MS)
    end

    isReady = true
end)

---Waits until the table exists and the image index is loaded.
function images.waitReady()
    lib.waitFor(function() return isReady or nil end, nil, false)
end

---@param kind string
---@param name string
---@return integer?
function images.versionOf(kind, name)
    local versions = versionOf[kind]
    return versions and versions[name]
end

local function propFromHash(hash)
    return propOfHash[hash] or propOfHash[hash - 0x100000000] or propOfHash[hash + 0x100000000]
end

---The kind and the name of an export call; props also by their model hash.
---@param kind any
---@param nameOrHash any
---@return string? kind
---@return string? name
local function subjectFrom(kind, nameOrHash)
    if not subjects.IMAGE_KINDS[kind] then
        return nil
    end

    if kind == 'prop' and type(nameOrHash) == 'number' then
        nameOrHash = propFromHash(nameOrHash)
    end

    if kind == 'prop' then
        return kind, util.modelName(nameOrHash)
    end

    return kind, tostring(nameOrHash or '')
end

---@return { kind: string, name: string, updated_at: integer, size: integer, url: string? }[]
function images.rows()
    local sql = 'SELECT `kind`, `name`, `updated_at`, `size`, `url` FROM `evolent_studio_images`'
    local ok, rows = pcall(MySQL.query.await, sql)
    return ok and rows or {}
end

---@param kind string
---@param name string
---@param image string
---@return boolean
function images.save(kind, name, image)
    local version = math.max(os.time(), (images.versionOf(kind, name) or 0) + 1)

    local ok = pcall(MySQL.query.await, [[INSERT INTO `evolent_studio_images`
        (`kind`, `name`, `image`, `updated_at`, `size`) VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE `image` = VALUES(`image`), `updated_at` = VALUES(`updated_at`),
        `size` = VALUES(`size`), `url` = NULL]],
        { kind, name, image, version, #image })

    if not ok then
        return false
    end

    rememberImage(kind, name, version)
    urlOf[kind][name] = nil

    return true
end

---@param kind string
---@param name string
function images.delete(kind, name)
    MySQL.query.await('DELETE FROM `evolent_studio_images` WHERE `kind` = ? AND `name` = ?', { kind, name })

    versionOf[kind][name] = nil
    urlOf[kind][name] = nil
    imageCache[subjects.keyOf(kind, name)] = nil
end

---@param kind string
---@param name string
---@param url string
function images.setUrl(kind, name, url)
    MySQL.update('UPDATE `evolent_studio_images` SET `url` = ? WHERE `kind` = ? AND `name` = ?', { url, kind, name })
    urlOf[kind][name] = url
end

local function dropOldestCached()
    local oldest

    for key, entry in pairs(imageCache) do
        if not oldest or entry.usedAt < imageCache[oldest].usedAt then
            oldest = key
        end
    end

    imageCache[oldest] = nil
end

local function readImage(kind, name)
    local sql = 'SELECT `image` FROM `evolent_studio_images` WHERE `kind` = ? AND `name` = ?'
    local ok, row = pcall(MySQL.single.await, sql, { kind, name })

    if not ok then
        return nil
    end

    if not row then
        return false
    end

    return row.image
end

---The stored picture, `false` when there is none, `nil` when the database did not answer.
---@param kind string
---@param name string
---@return string|false|nil
function images.imageOf(kind, name)
    local key = subjects.keyOf(kind, name)
    local version = images.versionOf(kind, name)
    local cached = imageCache[key]

    if cached and cached.version == version then
        cached.usedAt = GetGameTimer()
        return cached.image
    end

    local image = readImage(kind, name)

    if image == nil then
        return nil
    end

    imageCache[key] = { version = version, image = image, usedAt = GetGameTimer() }

    if util.count(imageCache) > IMAGE_CACHE_LIMIT then
        dropOldestCached()
    end

    return image
end

exports('GetImageVersion', function(kind, nameOrHash)
    kind, nameOrHash = subjectFrom(kind, nameOrHash)
    return kind and images.versionOf(kind, nameOrHash) or nil
end)

exports('HasImage', function(kind, nameOrHash)
    kind, nameOrHash = subjectFrom(kind, nameOrHash)
    return kind ~= nil and images.versionOf(kind, nameOrHash) ~= nil
end)

exports('GetImageUrl', function(kind, nameOrHash)
    kind, nameOrHash = subjectFrom(kind, nameOrHash)
    return kind and urlOf[kind][nameOrHash] or nil
end)

return images
