--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Task = {}

local _type = type
local _pcall = pcall
local _assert = assert
local _select = select
local _tostring = tostring
local _setmetatable = setmetatable

local coroutine_create = coroutine.create
local coroutine_resume = coroutine.resume
local coroutine_running = coroutine.running
local coroutine_status = coroutine.status
local coroutine_yield = coroutine.yield
local coroutine_close = coroutine.close

local table_pack = table.pack
local table_unpack = table.unpack

local math_max = math.max
local math_floor = math.floor

local IS_NANOS = Package and Package.Require
local IS_CFX = not IS_NANOS

local nativeSetTimeout
local citizen_CreateThreadNow
local nowMs

if IS_CFX then
    nativeSetTimeout = Citizen.SetTimeout
    citizen_CreateThreadNow = Citizen.CreateThreadNow
    nowMs = GetGameTimer
else
    local Timer_SetTimeout = Timer.SetTimeout
    nativeSetTimeout = function(ms, cb) Timer_SetTimeout(cb, ms) end
    local os_clock = os.clock
    nowMs = function() return os_clock() * 1000 end
end

local cfxManaged = _setmetatable({}, { __mode = 'k' })
local cancelled = _setmetatable({}, { __mode = 'k' })

local io_Error
local function reportError(msg)
    io_Error = io_Error or IO.Error
    io_Error(msg)
end

local function safeTostring(x)
    local ok, s = _pcall(_tostring, x)
    return ok and s or '<unprintable error>'
end

local function asThread(x)
    return _type(x) == 'thread' and x or coroutine_create(x)
end

local function safeResume(co, ...)
    if cancelled[co] or coroutine_status(co) == 'dead' then
        return
    end

    local ok, err = coroutine_resume(co, ...)
    if not ok then
        reportError('Task error: ' .. safeTostring(err))
    end
end

local resumers = _setmetatable({}, {
    __mode = 'k',
    __index = function(self, co)
        local r = function() safeResume(co) end
        self[co] = r
        return r
    end,
})

function Task.Spawn(fnOrThread, ...)
    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    safeResume(co, ...)
    return co
end

function Task.Defer(fnOrThread, ...)
    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(0)
                if cancelled[capturedCo] then return end
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(0)
                if cancelled[capturedCo] then return end
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    if _select('#', ...) == 0 then
        nativeSetTimeout(0, resumers[co])
    else
        local args = table_pack(...)
        nativeSetTimeout(0, function()
            safeResume(co, table_unpack(args, 1, args.n))
        end)
    end
    return co
end

function Task.Delay(ms, fnOrThread, ...)
    local clamped = math_max(0, math_floor(ms))

    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(clamped)
                if cancelled[capturedCo] then return end
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(clamped)
                if cancelled[capturedCo] then return end
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    if _select('#', ...) == 0 then
        nativeSetTimeout(clamped, resumers[co])
    else
        local args = table_pack(...)
        nativeSetTimeout(clamped, function()
            safeResume(co, table_unpack(args, 1, args.n))
        end)
    end
    return co
end

function Task.Wait(ms)
    ms = ms or 0
    local clamped = math_max(0, math_floor(ms))
    local co = coroutine_running()
    _assert(co, 'Task.Wait must be called from a coroutine')

    local start = nowMs()

    if cfxManaged[co] then
        coroutine_yield(clamped)
    else
        nativeSetTimeout(clamped, resumers[co])
        coroutine_yield()
    end

    return nowMs() - start
end

function Task.Cancel(thread)
    _assert(_type(thread) == 'thread', 'Task.Cancel expects a thread')
    cancelled[thread] = true
    if coroutine_close then
        _pcall(coroutine_close, thread)
    end
end
