--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

local STATE_COLLECTION <const> = 'environment'
local STATE_ID <const> = 'state'

local state = {
    weather = 'CLEAR',
    autoWeatherPaused = false,
    blackout = false,
    clockTime = { 12, 0 },
    autoClockTimePaused = false,
    dayDuration = 4,
}

local function clampInteger(value, min, max, fallback)
    local number = tonumber(value)

    if not number then
        return fallback
    end

    return math.max(min, math.min(max, math.floor(number)))
end

local function isValidWeather(name)
    return type(name) == 'string' and m.WeathersHashmap and m.WeathersHashmap[GetHashKey(name)] ~= nil
end

local function normalizeWeather(weatherName)
    if isValidWeather(weatherName) then
        return weatherName:upper()
    end

    if type(weatherName) == 'string' then
        for hash, name in pairs(m.WeathersHashmap or {}) do
            if name == weatherName:upper() then
                return name
            end
        end
    end

    return nil
end

local function persist()
    DB.Set(STATE_COLLECTION, STATE_ID, state)
    GlobalState.environmentWeather = state.weather
    GlobalState.environmentBlackout = state.blackout
    GlobalState.environmentClockTime = state.clockTime
    GlobalState.environmentDayDuration = state.dayDuration

    GlobalState.EnvironmentConfig = {
        startTime = SEED.BootAt or os.time(),
        weather = state.weather,
        autoWeatherPaused = state.autoWeatherPaused,
        blackout = state.blackout,
        clockTime = { state.clockTime[1], state.clockTime[2] },
        autoClockTimePaused = state.autoClockTimePaused,
        customDayDuration = state.dayDuration,
        dayDuration = state.dayDuration,
    }
end

local function broadcast()
    local playerIds = {}

    for source in pairs(SEED.GetPlayers()) do
        playerIds[#playerIds + 1] = source
    end

    m:EmitClients('environmentState', playerIds, state)
end

local function applyState(saved)
    if type(saved) ~= 'table' then
        return
    end

    state.weather = normalizeWeather(saved.weather) or state.weather
    state.autoWeatherPaused = saved.autoWeatherPaused == true
    state.blackout = saved.blackout == true
    state.autoClockTimePaused = saved.autoClockTimePaused == true
    state.dayDuration = clampInteger(saved.dayDuration, 1, 240, state.dayDuration)

    if type(saved.clockTime) == 'table' then
        state.clockTime[1] = clampInteger(saved.clockTime[1], 0, 23, 12)
        state.clockTime[2] = clampInteger(saved.clockTime[2], 0, 59, 0)
    end
end

function m.GetState()
    return state
end

function m.SendStateTo(playerId)
    m:EmitClient('environmentState', playerId, state)
end

AddEventHandler('playerJoining', function()
    local src = source
    SetTimeout(2000, function()
        if SEED.GetPlayer(src) then
            m.SendStateTo(src)
        end
    end)
end)

m:OnNetCb('setWeather', function(playerId, reply, weatherName)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    weatherName = normalizeWeather(weatherName)

    if not weatherName then
        return reply(0x1)
    end

    state.weather = weatherName
    persist()
    broadcast()

    reply(nil)
end)

m:OnNetCb('setAutoWeatherPaused', function(playerId, reply, paused)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    state.autoWeatherPaused = paused == true
    persist()
    broadcast()

    reply(nil)
end)

m:OnNetCb('setBlackout', function(playerId, reply, blackout)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    state.blackout = blackout == true
    persist()
    broadcast()

    reply(nil)
end)

m:OnNetCb('setClockTime', function(playerId, reply, hours, minutes)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    state.clockTime[1] = clampInteger(hours, 0, 23, state.clockTime[1])
    state.clockTime[2] = clampInteger(minutes, 0, 59, state.clockTime[2])
    persist()
    broadcast()

    reply(nil)
end)

m:OnNetCb('setAutoClockTimePaused', function(playerId, reply, paused)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    state.autoClockTimePaused = paused == true
    persist()
    broadcast()

    reply(nil)
end)

m:OnNetCb('setCustomDayDuration', function(playerId, reply, duration)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('manage_weather') then
        return reply(0x1)
    end

    local value = tonumber(duration)

    if not value or value <= 0 or value > 240 then
        return reply(0x1)
    end

    state.dayDuration = math.floor(value)
    persist()
    broadcast()

    reply(nil)
end)

CreateThread(function()
    Wait(0)

    applyState(DB.Get(STATE_COLLECTION, STATE_ID))
    persist()

    IO.Debug(('environment: weather %s, clock %02d:%02d'):format(state.weather, state.clockTime[1], state.clockTime[2]))
end)
