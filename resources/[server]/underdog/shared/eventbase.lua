local EventBase = {}

local EventBaseMeta = {
    __index = EventBase,
    __type  = "EventBase",
}

function EventBase.New()
    local self = setmetatable({}, EventBaseMeta)
    self.listeners = {}
    return self
end

function EventBase:removeListener(eventName, fn)
    local current = self.listeners[eventName]
    if not current then
        return self
    end

    local kept = { idTracker = current.idTracker }
    local count = 0

    for i = 1, #current do
        local listener = current[i]
        if listener.fn ~= fn then
            count = count + 1
            kept[count] = listener
        end
    end

    self.listeners[eventName] = kept
    return self
end

function EventBase:on(eventName, fn)
    local list = self.listeners[eventName]
    if not list then
        list = { idTracker = 0 }
        self.listeners[eventName] = list
    end

    if list.idTracker < 65535 then
        list.idTracker = list.idTracker + 1
    else
        list.idTracker = 1
    end

    list[#list + 1] = { id = list.idTracker, fn = fn }
    return self
end

function EventBase:emit(eventName, ...)
    local list = self.listeners[eventName]
    if not list then
        return self
    end

    local args = table.pack(...)
    for i = 1, #list do
        local listener = list[i]
        Citizen.CreateThreadNow(function()
            listener.fn(table.unpack(args, 1, args.n))
        end)
    end
    return self
end

function EventBase:emitSync(eventName, ...)
    local list = self.listeners[eventName]
    if not list then
        return self
    end

    for i = 1, #list do
        list[i].fn(...)
    end
    return self
end

_G.EventBase = EventBase

return EventBase
