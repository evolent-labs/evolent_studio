local limits = {}

local RATE_WINDOW_MS = 10000
local RATE_MAX_REQUESTS = 30
local RATE_SAME_MODEL_MS = 60000
local SEND_WINDOW_MS = 60000
local MAX_SEND_BYTES = 30000000

local requestRateLimits = {}
local sendBudgets = {}

---True when the player asks too often, or asked for the same picture within the last minute.
---@param playerId integer
---@param key string
---@return boolean
function limits.isOverRateLimit(playerId, key)
    local now = GetGameTimer()
    local window = requestRateLimits[playerId]

    if not window or now - window.startedAt > RATE_WINDOW_MS then
        local askedAt = window?.askedAt or {}

        for asked, at in pairs(askedAt) do
            if now - at >= RATE_SAME_MODEL_MS then
                askedAt[asked] = nil
            end
        end

        window = { startedAt = now, count = 0, askedAt = askedAt }
        requestRateLimits[playerId] = window
    end

    window.count += 1

    local lastAsked = window.askedAt[key]

    if window.count > RATE_MAX_REQUESTS or (lastAsked and now - lastAsked < RATE_SAME_MODEL_MS) then
        return true
    end

    window.askedAt[key] = now

    return false
end

---Counts the bytes against the player's budget for the minute; false when they would go over it.
---@param playerId integer
---@param bytes integer
---@return boolean
function limits.canSend(playerId, bytes)
    local now = GetGameTimer()
    local budget = sendBudgets[playerId]

    if not budget or now - budget.startedAt > SEND_WINDOW_MS then
        budget = { startedAt = now, sent = 0 }
        sendBudgets[playerId] = budget
    end

    if budget.sent > 0 and budget.sent + bytes > MAX_SEND_BYTES then
        return false
    end

    budget.sent += bytes

    return true
end

---@param playerId integer
function limits.forget(playerId)
    requestRateLimits[playerId] = nil
    sendBudgets[playerId] = nil
end

return limits
