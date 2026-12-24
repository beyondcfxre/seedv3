--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

EventBase = {}
local __instance = {
    __index = EventBase,
    __type = "EventBase"
}

function EventBase.New()
    return setmetatable({}, __instance)
end

function EventBase:removeListener(name, fn)
    local allListeners = self.listeners
    if not allListeners then
        return
    end

    local listeners = allListeners[name]
    if not listeners then
        return
    end

    if type(listeners) == 'function' then
        if listeners == fn then
            allListeners[name] = nil
        end
        return self
    end

    local _listeners, _count = {}, 0

    for i = 1, #listeners do
        local listener = listeners[i]
        local listenerFn = type(listener) == 'function' and listener or listener.fn

        if listenerFn ~= fn then
            _count += 1
            _listeners[_count] = listener
        end
    end

    if _count == 0 then
        allListeners[name] = nil
    elseif _count == 1 and type(_listeners[1]) == 'function' then
        allListeners[name] = _listeners[1]
    else
        allListeners[name] = _listeners
    end

    return self
end

function EventBase:removeListeners(name)
    if self.listeners then
        self.listeners[name] = nil
    end

    return self
end

function EventBase:removeAllListeners()
    self.listeners = nil
    return self
end

local function eventBaseOnInternal(self, name, fn, once)
    local allListeners = self.listeners
    if not allListeners then
        allListeners = {}
        self.listeners = allListeners
    end

    local entry = (not once and type(fn) == 'function') and fn or { fn = fn, once = once or nil }
    local existing = allListeners[name]

    if not existing then
        if not once and type(fn) == 'function' then
            allListeners[name] = fn
        else
            allListeners[name] = { entry }
        end
    elseif type(existing) == 'function' then
        allListeners[name] = { existing, entry }
    else
        existing[#existing + 1] = entry
    end
end

function EventBase:on(name, fn)
    eventBaseOnInternal(self, name, fn, false)
    return self
end

function EventBase:once(name, fn)
    eventBaseOnInternal(self, name, fn, true)
    return self
end

function EventBase:emitSync(name, ...)
    local allListeners = self.listeners
    if not allListeners then
        return
    end

    local listeners = allListeners[name]
    if not listeners then
        return
    end

    if type(listeners) == 'function' then
        listeners(...)
        return self
    end

    for i = 1, #listeners do
        local listener = listeners[i]

        if type(listener) == 'function' then
            listener(...)
        else
            if listener.once then
                self:removeListener(name, listener.fn)
            end

            listener.fn(...)
        end
    end

    return self
end

local function removeListenersInternal(listeners, fns)
    local _listeners, _count = {}, 0

    for i = 1, #listeners do
        local listener = listeners[i]
        local listenerFn = type(listener) == 'function' and listener or listener.fn

        if not fns[listenerFn] then
            _count += 1
            _listeners[_count] = listener
        end
    end

    if _count == 0 then
        return nil
    elseif _count == 1 and type(_listeners[1]) == 'function' then
        return _listeners[1]
    end

    return _listeners
end

function EventBase:emit(name, ...)
    local allListeners = self.listeners
    if not allListeners then
        return
    end

    local listeners = allListeners[name]
    if not listeners then
        return
    end

    local args = select('#', ...) > 0 and { ... } or nil

    if type(listeners) == 'function' then
        if args == nil then
            Citizen.CreateThreadNow(listeners)
        else
            Citizen.CreateThreadNow(function()
                listeners(table.unpack(args))
            end)
        end

        return self
    end

    local fnsToDelete = nil

    for i = 1, #listeners do
        local listener = listeners[i]
        local isFn = type(listener) == 'function'
        local fn = isFn and listener or listener.fn

        if not isFn and listener.once then
            fnsToDelete = fnsToDelete or {}
            fnsToDelete[fn] = true
        end

        if args == nil and type(fn) == 'function' then
            Citizen.CreateThreadNow(fn)
        else
            Citizen.CreateThreadNow(function()
                fn(table.unpack(args or {}))
            end)
        end
    end

    if fnsToDelete and self.listeners then
        self.listeners[name] = removeListenersInternal(listeners, fnsToDelete)
    end

    return self
end

setmetatable(EventBase, {
    __call = function(self, ...)
        return EventBase.New(...)
    end
})