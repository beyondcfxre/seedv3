--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local RateLimiter = {}
local __instance = { __index = RateLimiter, __type = 'RateLimiter' }

function RateLimiter.New(options)
    assert(type(options) == 'table', 'RateLimiter.New expects a table')
    assert(type(options.limit) == 'number' and options.limit > 0, 'RateLimiter.New expects a positive limit')
    assert(type(options.window) == 'number' and options.window > 0, 'RateLimiter.New expects a positive window')

    local self = setmetatable({}, __instance)

    self.limit = math.floor(options.limit)
    self.window = math.floor(options.window)
    self.__buckets = {}
    self.__now = options.now or function() return GetGameTimer() end

    return self
end

function RateLimiter:GetTokens(key)
    local bucket = self.__buckets[key]
    if not bucket then
        return self.limit
    end

    if self.__now() - bucket.at >= self.window then
        self.__buckets[key] = nil
        return self.limit
    end

    return bucket.tokens
end

function RateLimiter:IsAllowed(key, cost)
    cost = cost or 1
    local now = self.__now()
    local bucket = self.__buckets[key]

    if not bucket then
        bucket = { tokens = self.limit, at = now }
        self.__buckets[key] = bucket
    elseif now - bucket.at >= self.window then
        bucket.tokens = self.limit
        bucket.at = now
    end

    if bucket.tokens < cost then
        return false, bucket.tokens
    end

    bucket.tokens = bucket.tokens - cost
    return true, bucket.tokens
end

function RateLimiter:Clear(key)
    self.__buckets[key] = nil
end

function RateLimiter:ClearPrefix(prefix)
    for key in pairs(self.__buckets) do
        if type(key) == 'string' and key:sub(1, #prefix) == prefix then
            self.__buckets[key] = nil
        end
    end
end

function RateLimiter:Sweep()
    local now = self.__now()
    local window = self.window

    for key, bucket in pairs(self.__buckets) do
        if now - bucket.at >= window then
            self.__buckets[key] = nil
        end
    end
end

setmetatable(RateLimiter, {
    __call = function(_, ...)
        return RateLimiter.New(...)
    end,
})

_G.RateLimiter = RateLimiter
