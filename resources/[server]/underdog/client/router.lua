local RouterType = {
    EVENT          = 0,
    EVENT_CALLBACK = 1,
}

local routers = {}
local worldSeed = GlobalState.WorldSeed or 0

local BASE62 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

local function toBase62(n)
    local value = n
    if n < 0 then
        value = 4294967296 + n
    end
    if value == 0 then
        return "0"
    end

    local digits = {}
    while value > 0 do
        digits[#digits + 1] = value % 62
        value = value // 62
    end

    local chars = {}
    for i = #digits, 1, -1 do
        local idx = digits[i] + 1
        chars[#chars + 1] = BASE62:sub(idx, idx)
    end
    return table.concat(chars)
end

local MSG_ID_SUFFIX = "@" .. toBase62(worldSeed + 5827)

local function prependEventHash(payload, length, eventHash)
    local header = string.byte(payload, 1)
    local packedHash = msgpack.pack(eventHash)

    if header == 0xDD then
        local count = string.unpack(">I4", payload, 2) + 1
        if count > 0xFFFFFFFF then
            error("overflow in pack 'array'")
        end
        payload = string.char(0xDD) .. string.pack(">I4", count) .. packedHash .. payload:sub(6)
        length = length + #packedHash

    elseif header == 0xDC then
        local count = string.unpack(">I2", payload, 2) + 1
        if count <= 0xFFFF then
            payload = string.char(0xDC) .. string.pack(">I2", count) .. packedHash .. payload:sub(4)
            length = length + #packedHash
        else
            payload = string.char(0xDD) .. string.pack(">I4", count) .. packedHash .. payload:sub(4)
            length = length + 2 + #packedHash
        end

    elseif header >= 0x90 and header <= 0x9F then
        local count = (header & 0x0F) + 1
        if count <= 15 then
            payload = string.char(0x90 + count) .. packedHash .. payload:sub(2)
            length = length + #packedHash
        else
            payload = string.char(0xDC) .. string.pack(">I2", count) .. packedHash .. payload:sub(2)
            length = length + 2 + #packedHash
        end

    else
        error("invalid type for packed 'array'")
    end

    return payload, length
end

local nativeTriggerEvent                     = TriggerEvent
local nativeAddEventHandler                  = AddEventHandler
local nativeRemoveEventHandler               = RemoveEventHandler
local nativeRegisterNetEvent                 = RegisterNetEvent
local nativeTriggerServerEventInternal       = TriggerServerEventInternal
local nativeTriggerLatentServerEventInternal = TriggerLatentServerEventInternal

local logDebug = IO.Debug
local newEmitter, removeListener, emitSync, addListener =
    EventBase.New, EventBase.removeListener, EventBase.emitSync, EventBase.on

local MAX_CALLBACK_ID = 65535

local function createRouter(name, routerType, keepGlobals)
    if routers[name] then
        return nil
    end

    routerType = routerType or RouterType.EVENT

    local msgId = tostring(GetHashKey(name .. MSG_ID_SUFFIX))

    local hashCache = {}
    local function hashEventName(eventName)
        local hash = hashCache[eventName]
        if not hash then
            hash = GetHashKey(name .. "@" .. eventName)
            hashCache[eventName] = hash
        end
        return hash
    end

    local nameByHash = {}
    local localHandlers = {}
    local legacyCompat = false

    if routerType == RouterType.EVENT then
        local emitter = EventBase.New()

        nativeRegisterNetEvent(msgId, function(hash, ...)
            if type(hash) ~= "number" then
                return
            end

            local eventName = nameByHash[hash]
            if not eventName then
                return
            end

            if legacyCompat then
                nativeTriggerEvent(eventName, ...)
                return
            end

            if localHandlers[eventName] then
                nativeTriggerEvent(eventName, ...)
            end

            emitSync(emitter, eventName, ...)
        end)

        local function onNet(eventName, handler)
            nameByHash[hashEventName(eventName)] = eventName
            addListener(emitter, eventName, handler)
        end

        local function emitServerInternal(eventName, payload, length)
            payload, length = prependEventHash(payload, length, hashEventName(eventName))
            nativeTriggerServerEventInternal(msgId, payload, length)
        end

        local function emitServer(eventName, ...)
            local payload = msgpack.pack_args(hashEventName(eventName), ...)
            local length  = #payload

            logDebug("EmitServer [C->S]", name, eventName, string.format("%d B", length))
            nativeTriggerServerEventInternal(msgId, payload, length)
        end

        local function emitLatentServerInternal(eventName, payload, length, bps)
            bps = tonumber(bps)
            payload, length = prependEventHash(payload, length, hashEventName(eventName))
            nativeTriggerLatentServerEventInternal(msgId, payload, length, bps)
        end

        local function emitLatentServer(eventName, bps, ...)
            bps = tonumber(bps)
            local payload = msgpack.pack_args(hashEventName(eventName), ...)
            local length  = #payload

            logDebug("EmitLatentServer [C->S]", name, eventName, string.format("%d B", length), bps)
            nativeTriggerLatentServerEventInternal(msgId, payload, length, bps)
        end

        if not keepGlobals then
            ForceNetEventLegacyCompatibility = function()
                legacyCompat = true
            end

            CfxAddEventHandler = nativeAddEventHandler

            AddEventHandler = function(eventName, handler)
                localHandlers[eventName] = true
                return nativeAddEventHandler(eventName, handler)
            end

            CfxRegisterNetEvent = nativeRegisterNetEvent

            RegisterNetEvent = function(eventName, handler)
                if not handler then
                    nameByHash[hashEventName(eventName)] = eventName
                    return
                end

                if legacyCompat then
                    nameByHash[hashEventName(eventName)] = eventName
                    localHandlers[eventName] = true
                    return nativeAddEventHandler(eventName, handler)
                end

                onNet(eventName, handler)
                return { name = eventName, key = handler, ud = true }
            end

            RemoveEventHandler = function(ref)
                if ref and ref.ud then
                    removeListener(emitter, ref.name, ref.key)
                    return
                end
                nativeRemoveEventHandler(ref)
            end

            TriggerServerEventInternal       = emitServerInternal
            TriggerServerEvent               = emitServer
            TriggerLatentServerEventInternal = emitLatentServerInternal
            TriggerLatentServerEvent         = emitLatentServer
        end

        local router = {
            msgId             = msgId,
            onNet             = onNet,
            emitServer        = emitServer,
            emitLatentServer  = emitLatentServer,
            emitServerInternal = emitServerInternal,
            emitLatentServerInternal = emitLatentServerInternal,
        }
        routers[name] = router
        return router

    elseif routerType == RouterType.EVENT_CALLBACK then
        local pending   = {}
        local requestId = 0

        local function nextRequestId()
            if requestId < MAX_CALLBACK_ID then
                requestId = requestId + 1
            else
                requestId = 1
            end
            return requestId
        end

        nativeRegisterNetEvent(msgId, function(id, ...)
            local cb = pending[id]
            if cb then
                cb(...)
                pending[id] = nil
            end
        end)

        local function emitServerCb(eventName, callback, ...)
            local id = nextRequestId()
            pending[id] = callback

            local payload = msgpack.pack_args(hashEventName(eventName), id, ...)
            local length  = #payload

            logDebug("EmitServerCb [C->S]", name, eventName, string.format("%d B", length))
            nativeTriggerServerEventInternal(msgId, payload, length)
        end

        local function emitLatentServerCb(eventName, callback, bps, ...)
            bps = tonumber(bps)

            local id = nextRequestId()
            pending[id] = callback

            local payload = msgpack.pack_args(hashEventName(eventName), id, ...)
            local length  = #payload

            logDebug("EmitLatentServerCb [C->S]", name, eventName, string.format("%d B", length), bps)
            nativeTriggerLatentServerEventInternal(msgId, payload, length, bps)
        end

        local router = {
            msgId             = msgId,
            emitServer        = emitServerCb,
            emitLatentServer  = emitLatentServerCb,
        }
        routers[name] = router
        return router
    end

    return nil
end

createRouter("baseEvent")

if GetCurrentResourceName() == "seed" then
    local seedEvent = createRouter("seedEvent", RouterType.EVENT, true)
    SEED.OnNet            = seedEvent.onNet
    SEED.EmitServer       = seedEvent.emitServer
    SEED.EmitLatentServer = seedEvent.emitLatentServer

    local seedEventCb = createRouter("seedEventCb", RouterType.EVENT_CALLBACK, true)
    SEED.EmitServerCb         = seedEventCb.emitServer
    SEED.TriggerServerCallback = SEED.EmitServerCb
    SEED.EmitLatentServerCb   = seedEventCb.emitLatentServer

    local Module = Modules and Modules.Module

    if Module then
        function Module.ExtendNew(module)
            module.router   = createRouter(string.format("seedEvent:%s",   module.name), RouterType.EVENT,          true)
            module.routerCb = createRouter(string.format("seedEventCb:%s", module.name), RouterType.EVENT_CALLBACK, true)
        end

        function Module.OnNet(self, ...)
            self.router.onNet(...)
            return self
        end

        function Module.EmitServer(self, ...)
            self.router.emitServer(...)
            return self
        end

        function Module.EmitLatentServer(self, ...)
            self.router.emitLatentServer(...)
            return self
        end

        function Module.EmitServerCb(self, ...)
            self.routerCb.emitServer(...)
            return self
        end
        Module.TriggerServerCallback = Module.EmitServerCb

        function Module.EmitLatentServerCb(self, ...)
            self.routerCb.emitLatentServer(...)
            return self
        end
    end
end

_G.UD_Routers = routers
_G.UD_RouterType = RouterType
_G.UD_CreateRouter = createRouter
_G.UD_MsgIdSuffix = MSG_ID_SUFFIX
