--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local CALLBACK_TIMEOUT <const> = 120000

local blacklist <const> = {
    ['backup:createBackup'] = true,
}

local waiting = {}

local sendingHooks = {}

local function newRequestId()
    local requestId = math.random(999999999)

    while waiting[requestId] do
        requestId = math.random(999999999)
    end

    return requestId
end

local function safeCall(name, cb, ...)
    local ok, err = xpcall(cb, debug.traceback, ...)

    if not ok then
        IO.Warn(('callback %s response failed: %s'):format(name, err))
    end
end

local function runSendingHooks(name, args)
    if #sendingHooks == 0 then
        return nil
    end

    local defers = {}
    local newResponse

    local deferrals = {
        defer = function()
            defers[#defers + 1] = promise.new()
        end,
        done = function(response)
            if response then
                newResponse = response

                for i = 1, #defers do
                    defers[i]:resolve()
                end

                defers = {}
                return
            end

            local p = table.remove(defers)
            if p then
                p:resolve()
            end
        end,
    }

    for i = 1, #sendingHooks do
        local ok, err = xpcall(sendingHooks[i], debug.traceback, name, args, deferrals)

        if not ok then
            IO.Warn(('callback %s sending hook failed: %s'):format(name, err))
        end
    end

    if #defers > 0 then
        Citizen.Await(promise.all(defers))
    end

    return newResponse
end

function m.TriggerCallback(name, cb, ...)
    if blacklist[name] then
        IO.Debug(('ignoring blacklisted callback %s'):format(name))
        return
    end

    cb = cb or function() end

    local requestId = newRequestId()
    waiting[requestId] = { cb = cb, name = name }

    SetTimeout(CALLBACK_TIMEOUT, function()
        local request = waiting[requestId]

        if request then
            waiting[requestId] = nil
            IO.Warn(('callback %s timed out after %d ms'):format(name, CALLBACK_TIMEOUT))
            safeCall(name, request.cb, nil)
        end
    end)

    local newResponse = runSendingHooks(name, { ... })

    if newResponse then
        waiting[requestId] = nil
        safeCall(name, cb, table.unpack(newResponse))
        return
    end

    m:EmitServer('cb', requestId, name, ...)
end

function m.AwaitCallback(name, ...)
    local p = promise.new()

    m.TriggerCallback(name, function(...)
        p:resolve(table.pack(...))
    end, ...)

    local result = Citizen.Await(p)

    return table.unpack(result, 1, result.n)
end

m:OnNet('cbr', function(requestId, ...)
    local request = waiting[requestId]

    if not request then
        return
    end

    waiting[requestId] = nil
    safeCall(request.name, request.cb, ...)
end)

m.impl.OnCallbackSending = function(handler)
    sendingHooks[#sendingHooks + 1] = handler
end

local clientCallbacks = {}

function m.RegisterClientCallback(name, handler)
    assert(type(name) == 'string', 'name must be a string')
    assert(clientCallbacks[name] == nil, ('phone client callback %s is already registered'):format(name))
    clientCallbacks[name] = handler
end

m:OnNet('ccb', function(requestId, name, ...)
    local handler = clientCallbacks[name]

    if not handler then
        IO.Debug(('unknown client callback %s'):format(tostring(name)))
        return
    end

    local args = table.pack(...)
    local ok, err = xpcall(function()
        m:EmitServer('ccbr', requestId, handler(table.unpack(args, 1, args.n)))
    end, debug.traceback)

    if not ok then
        IO.Warn(('client callback %s failed: %s'):format(name, err))
    end
end)
