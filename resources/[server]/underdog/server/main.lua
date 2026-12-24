local RouterType = {
    EVENT          = 0,
    EVENT_CALLBACK = 1,
}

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

local serverRouters = {}

local function createServerRouter(name, routerType)
    routerType = routerType or RouterType.EVENT

    if serverRouters[name] then
        return serverRouters[name]
    end

    local msgId = tostring(GetHashKey(name .. MSG_ID_SUFFIX))
    local handlers = {}

    local function hashEventName(eventName)
        return GetHashKey(name .. "@" .. eventName)
    end

    RegisterNetEvent(msgId, function(first, ...)
        local eventHash = type(first) == "number" and first or nil
        if not eventHash then
            return
        end

        local handler = handlers[eventHash]
        if not handler then
            return
        end

        if routerType == RouterType.EVENT_CALLBACK then
            local requestId = eventHash
            local payload = { ... }
        end

        handler(...)
    end)

    local function on(eventName, fn)
        handlers[hashEventName(eventName)] = fn
    end

    local function emit(eventName, ...)
        local payload = msgpack.pack_args(hashEventName(eventName), ...)
        TriggerClientEvent(msgId, -1, hashEventName(eventName), ...)
    end

    local router = {
        name    = name,
        msgId   = msgId,
        on      = on,
        emit    = emit,
        type    = routerType,
    }

    serverRouters[name] = router
    return router
end

local function getServerRouter(name)
    return serverRouters[name] or createServerRouter(name)
end

_G.UD_ServerRouters = serverRouters
_G.UD_RouterType = RouterType
_G.UD_CreateServerRouter = createServerRouter
_G.UD_GetServerRouter = getServerRouter
_G.UD_MsgIdSuffix = MSG_ID_SUFFIX

exports("getServerRouter", getServerRouter)
exports("createServerRouter", createServerRouter)
exports("getMsgIdSuffix", function()
    return MSG_ID_SUFFIX
end)
