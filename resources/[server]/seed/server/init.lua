--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local BASE62 <const> = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'

local function toBase62(n)
    local value = n

    if value < 0 then
        value = 4294967296 + value
    end

    if value == 0 then
        return '0'
    end

    local digits = {}

    while value > 0 do
        local index = value % 62
        digits[#digits + 1] = BASE62:sub(index + 1, index + 1)
        value = value // 62
    end

    local chars = {}

    for i = #digits, 1, -1 do
        chars[#chars + 1] = digits[i]
    end

    return table.concat(chars)
end

local WORLD_SEED <const> = GlobalState.WorldSeed or 0
local MSG_ID_SUFFIX <const> = '@' .. toBase62(WORLD_SEED + 5827)

SEED.NetworkSuffix = MSG_ID_SUFFIX

local routers = {}

local function createRouter(name, callback)
    local existing = routers[name]

    if existing then
        return existing
    end

    local router = {
        name = name,
        msgId = tostring(GetHashKey(name .. MSG_ID_SUFFIX)),
        callback = callback,
        handlers = {},
    }

    routers[name] = router

    RegisterNetEvent(router.msgId, function(first, second, ...)
        local src = source

        if type(first) ~= 'number' then
            return
        end

        if router.callback then
            if type(second) ~= 'number' then
                return
            end

            local requestId = second
            local handler = router.handlers[first]

            if not handler then
                return
            end

            local ok, err = pcall(handler, src, requestId, ...)
            if not ok then
                IO.Error(('net callback error (%s): %s'):format(router.name, tostring(err)))
            end

            return
        end

        local handler = router.handlers[first]

        if not handler then
            return
        end

        local ok, err = pcall(handler, src, second, ...)
        if not ok then
            IO.Error(('net event error (%s): %s'):format(router.name, tostring(err)))
        end
    end)

    return router
end

local baseRouter = createRouter('seedEvent', false)
local baseCallbackRouter = createRouter('seedEventCb', true)

local function hashEvent(routerName, eventName)
    return GetHashKey(routerName .. '@' .. eventName)
end

local eventLimiter
local callbackLimiter

local function ensureLimiters()
    if eventLimiter or not _G.RateLimiter then
        return
    end

    eventLimiter = _G.RateLimiter.New({ limit = 80, window = 1000 })
    callbackLimiter = _G.RateLimiter.New({ limit = 40, window = 1000 })
end

local function allowed(playerId, hash, callback)
    ensureLimiters()

    local limiter = callback and callbackLimiter or eventLimiter

    if not limiter then
        return true
    end

    local ok = limiter:IsAllowed(('%d:%d'):format(playerId, hash))
    if not ok then
        IO.Warn(('rate limit reached for player %d (%s)'):format(playerId, callback and 'callback' or 'event'))
    end

    return ok
end

local function forgetLimiterKey(playerId)
    local prefix = ('%d:'):format(playerId)

    if eventLimiter then
        eventLimiter:ClearPrefix(prefix)
    end

    if callbackLimiter then
        callbackLimiter:ClearPrefix(prefix)
    end
end

function SEED.OnNet(eventName, handler)
    local hash = hashEvent(baseRouter.name, eventName)

    baseRouter.handlers[hash] = function(playerId, ...)
        if not allowed(playerId, hash, false) then
            return
        end

        handler(playerId, ...)
    end

    return SEED
end

function SEED.OnNetCb(eventName, handler)
    local hash = hashEvent(baseCallbackRouter.name, eventName)

    baseCallbackRouter.handlers[hash] = function(playerId, requestId, ...)
        if not allowed(playerId, hash, true) then
            return
        end

        local function reply(...)
            if playerId and playerId > 0 then
                TriggerClientEvent(baseCallbackRouter.msgId, playerId, requestId, ...)
            end
        end

        handler(playerId, reply, ...)
    end

    return SEED
end

function SEED.EmitClient(eventName, playerId, ...)
    TriggerClientEvent(baseRouter.msgId, playerId, hashEvent(baseRouter.name, eventName), ...)
end

function SEED.EmitClients(eventName, playersId, ...)
    local hash = hashEvent(baseRouter.name, eventName)

    for i = 1, #playersId do
        TriggerClientEvent(baseRouter.msgId, playersId[i], hash, ...)
    end
end

function SEED.EmitClientsMap(eventName, playersIdMap, exceptId, ...)
    local hash = hashEvent(baseRouter.name, eventName)

    for playerId in pairs(playersIdMap) do
        if playerId ~= exceptId then
            TriggerClientEvent(baseRouter.msgId, playerId, hash, ...)
        end
    end
end

function SEED.EmitAll(eventName, ...)
    local hash = hashEvent(baseRouter.name, eventName)
    local playerIds = GetPlayers()

    for i = 1, #playerIds do
        TriggerClientEvent(baseRouter.msgId, tonumber(playerIds[i]), hash, ...)
    end
end

function SEED.EmitLatentClient(eventName, playerId, bps, ...)
    TriggerLatentClientEvent(baseRouter.msgId, playerId, bps, hashEvent(baseRouter.name, eventName), ...)
end

function SEED.EmitLatentClients(eventName, playersId, bps, ...)
    local hash = hashEvent(baseRouter.name, eventName)

    for i = 1, #playersId do
        TriggerLatentClientEvent(baseRouter.msgId, playersId[i], bps, hash, ...)
    end
end

SEED.RegisterServerCallback = SEED.OnNetCb

CreateThread(function()
    while true do
        Wait(60 * 1000)

        for name in pairs(routers) do
            if name:find('^seedEvent:') or name:find('^seedEventCb:') then
                local moduleName = name:match('^seedEvent[^:]*:(.+)$')

                if not Modules.Get(moduleName) then
                    routers[name] = nil
                end
            end
        end
    end
end)

local rawRouter = createRouter('baseEvent', false)

SEED.RawNet = {}

function SEED.RawNet.On(eventName, handler)
    rawRouter.handlers[hashEvent(rawRouter.name, eventName)] = handler
end

function SEED.RawNet.EmitClient(eventName, playerId, ...)
    TriggerClientEvent(rawRouter.msgId, playerId, hashEvent(rawRouter.name, eventName), ...)
end

function SEED.RawNet.EmitAll(eventName, ...)
    local hash = hashEvent(rawRouter.name, eventName)
    local playerIds = GetPlayers()

    for i = 1, #playerIds do
        TriggerClientEvent(rawRouter.msgId, tonumber(playerIds[i]), hash, ...)
    end
end

function SEED.RawNet.EmitLatentClient(eventName, playerId, bps, ...)
    TriggerLatentClientEvent(rawRouter.msgId, playerId, bps, hashEvent(rawRouter.name, eventName), ...)
end

function SEED.RawNet.OnServer(eventName, handler)
    AddEventHandler(eventName, handler)
end

local function getModuleEventRouter(moduleName)
    return createRouter(('seedEvent:%s'):format(moduleName), false)
end

local function getModuleCallbackRouter(moduleName)
    return createRouter(('seedEventCb:%s'):format(moduleName), true)
end

local Module = Modules and Modules.Module

if Module then
    local previousExtendNew = Module.ExtendNew

    function Module.ExtendNew(module)
        if previousExtendNew then
            previousExtendNew(module)
        end

        module.__eventRouter = getModuleEventRouter(module.name)
        module.__callbackRouter = getModuleCallbackRouter(module.name)
    end

    function Module.OnNet(self, eventName, handler)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        local hash = hashEvent(router.name, eventName)

        router.handlers[hash] = function(playerId, ...)
            if not allowed(playerId, hash, false) then
                return
            end

            handler(playerId, ...)
        end

        return self
    end

    function Module.OnNetCb(self, eventName, handler)
        local router = self.__callbackRouter or getModuleCallbackRouter(self.name)
        local hash = hashEvent(router.name, eventName)

        router.handlers[hash] = function(playerId, requestId, ...)
            if not allowed(playerId, hash, true) then
                return
            end

            local function reply(...)
                TriggerClientEvent(router.msgId, playerId, requestId, ...)
            end

            handler(playerId, reply, ...)
        end

        return self
    end

    Module.RegisterServerCallback = Module.OnNetCb

    function Module.EmitClient(self, eventName, playerId, ...)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        TriggerClientEvent(router.msgId, playerId, hashEvent(router.name, eventName), ...)

        return self
    end

    function Module.EmitClients(self, eventName, playersId, ...)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        local hash = hashEvent(router.name, eventName)

        for i = 1, #playersId do
            TriggerClientEvent(router.msgId, playersId[i], hash, ...)
        end

        return self
    end

    function Module.EmitClientsMap(self, eventName, playersIdMap, exceptId, ...)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        local hash = hashEvent(router.name, eventName)

        for playerId in pairs(playersIdMap) do
            if playerId ~= exceptId then
                TriggerClientEvent(router.msgId, playerId, hash, ...)
            end
        end

        return self
    end

    function Module.EmitLatentClient(self, eventName, playerId, bps, ...)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        TriggerLatentClientEvent(router.msgId, playerId, bps, hashEvent(router.name, eventName), ...)

        return self
    end

    function Module.EmitLatentClients(self, eventName, playersId, bps, ...)
        local router = self.__eventRouter or getModuleEventRouter(self.name)
        local hash = hashEvent(router.name, eventName)

        for i = 1, #playersId do
            TriggerLatentClientEvent(router.msgId, playersId[i], bps, hash, ...)
        end

        return self
    end
end

AddEventHandler('playerDropped', function()
    local src = source
    forgetLimiterKey(src)
end)

function SEED.SendCommandsSuggestions(playerId)
    SEED.EmitClient('commands:suggestions', playerId, SEED.CommandsSuggestions)
end

SEED.OnNet('commands:ask', function(playerId)
    SEED.SendCommandsSuggestions(playerId)
end)
