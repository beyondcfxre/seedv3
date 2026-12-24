--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV or not Citizen then
    return
end

local running, getinfo, count = coroutine.running, debug.getinfo, collectgarbage
local sethook = debug and debug.sethook or nil

local resumedAt = setmetatable({}, { __mode = 'k' })
local threads = setmetatable({}, { __mode = 'k' })
local hookedCos = setmetatable({}, { __mode = 'k' })
local coYielded = setmetatable({}, { __mode = 'k' })

local tracePrevSrc = setmetatable({}, { __mode = 'k' })
local tracePrevLine = setmetatable({}, { __mode = 'k' })
local tracePrevKb = setmetatable({}, { __mode = 'k' })

ALLOCPROF = {
    active = false,
    traceActive = false,
    traceFilter = nil,
    sites = {},
    handlers = {},
    sinks = {},
    traceLines = {},
    overheadKb = 0,
    threadSpawns = 0,
    hasSethook = sethook ~= nil,
    threads = threads,
}
local P = ALLOCPROF

local function addStat(bucket, key, deltaKb)
    local entry = bucket[key]
    if not entry then
        entry = { kb = 0, calls = 0, maxKb = 0 }
        bucket[key] = entry
    end

    if deltaKb < 0 then
        deltaKb = 0
    end

    entry.kb = entry.kb + deltaKb
    entry.calls = entry.calls + 1
    if deltaKb > entry.maxKb then
        entry.maxKb = deltaKb
    end
end

local function callerKey(level)
    local info = getinfo(level, 'Sl')
    if not info then
        return '?:0'
    end

    return (info.short_src or '?') .. ':' .. (info.currentline or 0)
end

local function fnLocation(fn)
    local info = getinfo(fn, 'S')
    if not info then
        return '?:0'
    end

    return (info.short_src or '?') .. ':' .. (info.linedefined or 0)
end

local function lineHook(_, line)
    if not P.traceActive then
        return
    end

    local nowKb = count('count')
    local co = running()
    local prevKb = tracePrevKb[co]
    local prevSrc = tracePrevSrc[co]
    local prevLine = tracePrevLine[co]

    if prevKb and prevSrc and prevLine then
        local delta = nowKb - prevKb
        if delta > 0 then
            local filter = P.traceFilter
            if not filter or prevSrc:find(filter, 1, true) then
                addStat(P.traceLines, prevSrc .. ':' .. prevLine, delta)
            end
        end
    end

    local info = getinfo(2, 'S')
    tracePrevSrc[co] = info and info.short_src or nil
    tracePrevLine[co] = line
    tracePrevKb[co] = count('count')
    P.overheadKb = P.overheadKb + (tracePrevKb[co] - nowKb)
end

local function ensureTraceHook(co)
    if not sethook or not P.traceActive or not co or hookedCos[co] then
        return
    end

    hookedCos[co] = true
    tracePrevKb[co] = nil
    tracePrevSrc[co] = nil
    tracePrevLine[co] = nil
    sethook(co, lineHook, 'l')
end

function P.Reset()
    P.sites = {}
    P.handlers = {}
    P.sinks = {}
    P.traceLines = {}
    P.overheadKb = 0
    P.threadSpawns = 0
end

function P.StartTrace(filter)
    if not sethook then
        return false
    end

    P.Reset()
    P.traceFilter = (filter and filter ~= '*' and filter ~= '') and filter or nil
    P.traceActive = true
    P.active = true

    for co in next, threads do
        if coroutine.status(co) ~= 'dead' then
            ensureTraceHook(co)
        end
    end

    return true
end

function P.StopTrace()
    P.traceActive = false
    P.active = false
    P.traceFilter = nil

    if sethook then
        for co in next, hookedCos do
            if coroutine.status(co) ~= 'dead' then
                pcall(sethook, co)
            end
            hookedCos[co] = nil
            tracePrevKb[co] = nil
            tracePrevSrc[co] = nil
            tracePrevLine[co] = nil
        end
    end
end

function P.threadCount()
    local n = 0
    for co in next, threads do
        if coroutine.status(co) ~= 'dead' then
            n = n + 1
        end
    end
    return n
end

local rawWait = Citizen.Wait
local function wait(ms)
    local co = running()
    if co then
        threads[co] = true
    end

    if not P.active then
        return rawWait(ms)
    end

    coYielded[co] = true
    tracePrevKb[co] = nil

    if not P.traceActive then
        local startKb = resumedAt[co]
        if startKb then
            local nowKb = count('count')
            local delta = nowKb - startKb
            if delta > 0 then
                addStat(P.sites, callerKey(3), delta)
                P.overheadKb = P.overheadKb + (count('count') - nowKb)
            end
        end
    end

    local result = rawWait(ms)

    if P.active then
        if P.traceActive then
            ensureTraceHook(co)
        else
            resumedAt[co] = count('count')
        end
    else
        resumedAt[co] = nil
    end

    return result
end

Citizen.Wait = wait
Wait = wait

local function wrapCallback(label, fn)
    if type(fn) ~= 'function' then
        return fn
    end

    local key = nil

    local function finish(co, startKb, prevResumed, prevYielded, ...)
        local yielded = coYielded[co]
        local nowKb = count('count')
        if P.active and not P.traceActive and not yielded and startKb then
            if not key then
                key = label .. ' @ ' .. fnLocation(fn)
            end
            addStat(P.handlers, key, nowKb - startKb)
            local afterKb = count('count')
            P.overheadKb = P.overheadKb + (afterKb - nowKb)
            if prevResumed then
                resumedAt[co] = prevResumed + (afterKb - startKb)
            end
        elseif prevResumed and P.active and not P.traceActive and not yielded then
            resumedAt[co] = prevResumed
        end
        coYielded[co] = prevYielded or yielded or nil
        tracePrevKb[co] = nil
        return ...
    end

    return function(...)
        if not P.active then
            return fn(...)
        end

        local co = running()
        local prevYielded = coYielded[co]
        coYielded[co] = nil

        if P.traceActive then
            ensureTraceHook(co)
            return finish(co, nil, nil, prevYielded, fn(...))
        end

        local prevResumed = resumedAt[co]
        local startKb = count('count')
        resumedAt[co] = nil
        return finish(co, startKb, prevResumed, prevYielded, fn(...))
    end
end

local function wrapThreadStarter(rawStarter, kind)
    if type(rawStarter) ~= 'function' then
        return rawStarter
    end

    return function(fn)
        if not P.active then
            return rawStarter(fn)
        end

        if P.traceActive then
            return rawStarter(wrapCallback('thread', fn))
        end

        local co = running()
        local prevResumed = resumedAt[co]
        local startKb = count('count')
        P.threadSpawns = P.threadSpawns + 1
        local spawnKey = kind .. ' @ ' .. callerKey(3)
        local wrapped = wrapCallback('thread', fn)
        local res = rawStarter(wrapped)
        local nowKb = count('count')
        addStat(P.sinks, spawnKey, nowKb - startKb)
        local afterKb = count('count')
        P.overheadKb = P.overheadKb + (afterKb - nowKb)
        if prevResumed and kind == 'CreateThreadNow' then
            resumedAt[co] = prevResumed + (afterKb - startKb)
        end
        return res
    end
end

if Citizen.CreateThread then
    local wrapped = wrapThreadStarter(Citizen.CreateThread, 'CreateThread')
    Citizen.CreateThread = wrapped
    if CreateThread then
        CreateThread = wrapped
    end
end

if Citizen.CreateThreadNow then
    Citizen.CreateThreadNow = wrapThreadStarter(Citizen.CreateThreadNow, 'CreateThreadNow')
end

if type(Citizen.SetTimeout) == 'function' then
    local rawSetTimeout = Citizen.SetTimeout
    local function wrappedSetTimeout(ms, fn)
        if not P.active then
            return rawSetTimeout(ms, fn)
        end

        if P.traceActive then
            return rawSetTimeout(ms, wrapCallback('timeout', fn))
        end

        local startKb = count('count')
        local spawnKey = 'SetTimeout @ ' .. callerKey(3)
        local wrapped = wrapCallback('timeout', fn)
        local res = rawSetTimeout(ms, wrapped)
        local nowKb = count('count')
        addStat(P.sinks, spawnKey, nowKb - startKb)
        P.overheadKb = P.overheadKb + (count('count') - nowKb)
        return res
    end

    Citizen.SetTimeout = wrappedSetTimeout
    if SetTimeout then
        SetTimeout = wrappedSetTimeout
    end
end

if type(AddEventHandler) == 'function' then
    local rawAddEventHandler = AddEventHandler
    AddEventHandler = function(eventName, cb)
        return rawAddEventHandler(eventName, wrapCallback('event:' .. tostring(eventName), cb))
    end
end

if type(RegisterNetEvent) == 'function' then
    local rawRegisterNetEvent = RegisterNetEvent
    RegisterNetEvent = function(eventName, cb)
        if type(cb) == 'function' then
            return rawRegisterNetEvent(eventName, wrapCallback('net:' .. tostring(eventName), cb))
        end
        return rawRegisterNetEvent(eventName, cb)
    end
end

if type(AddStateBagChangeHandler) == 'function' then
    local rawAddStateBagChangeHandler = AddStateBagChangeHandler
    AddStateBagChangeHandler = function(keyFilter, bagFilter, handler)
        return rawAddStateBagChangeHandler(keyFilter, bagFilter, wrapCallback('statebag:' .. tostring(keyFilter or '*'), handler))
    end
end

if type(RegisterRawNuiCallback) == 'function' then
    local rawRegisterRawNuiCallback = RegisterRawNuiCallback
    RegisterRawNuiCallback = function(cbType, cb)
        return rawRegisterRawNuiCallback(cbType, wrapCallback('nui:' .. tostring(cbType), cb))
    end
end

if type(RegisterNuiCallback) == 'function' then
    local rawRegisterNuiCallback = RegisterNuiCallback
    RegisterNuiCallback = function(cbType, cb)
        return rawRegisterNuiCallback(cbType, wrapCallback('nui:' .. tostring(cbType), cb))
    end
end

local function wrapSink(rawFn, kind)
    if type(rawFn) ~= 'function' then
        return rawFn
    end

    local function finish(startKb, ...)
        local nowKb = count('count')
        addStat(P.sinks, kind .. ' @ ' .. callerKey(3), nowKb - startKb)
        P.overheadKb = P.overheadKb + (count('count') - nowKb)
        return ...
    end

    return function(...)
        if not P.active or P.traceActive then
            return rawFn(...)
        end

        return finish(count('count'), rawFn(...))
    end
end

if type(SendNUIMessage) == 'function' then
    SendNUIMessage = wrapSink(SendNUIMessage, 'SendNUIMessage')
end

if type(Entity) == 'function' then
    Entity = wrapSink(Entity, 'Entity()')
end

if type(Player) == 'function' then
    Player = wrapSink(Player, 'Player()')
end

if type(TriggerServerEvent) == 'function' then
    TriggerServerEvent = wrapSink(TriggerServerEvent, 'TriggerServerEvent')
end

if type(TriggerEvent) == 'function' then
    TriggerEvent = wrapSink(TriggerEvent, 'TriggerEvent')
end

if type(json) == 'table' then
    if type(json.encode) == 'function' then
        json.encode = wrapSink(json.encode, 'json.encode')
    end
    if type(json.decode) == 'function' then
        json.decode = wrapSink(json.decode, 'json.decode')
    end
end
