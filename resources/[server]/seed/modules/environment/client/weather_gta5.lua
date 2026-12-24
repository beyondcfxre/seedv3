--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')
local CFG = m:CFG()

local govTerritories = Modules.Get('gov-territories')

local worldEditorMod = Modules.Get('world-editor')

local ui = Modules.Get('ui')

local cachedZonesWeathers = {}
local currentWeather = nil
local currentUiTheme = nil

local localEnvironmentConfig = {
    startTime = 0
}

m.snowOnGround = false

local function applySnowOnGround()
    m.snowOnGround = CFG.SnowOnGroundByDefault or false
    ForceSnowPass(m.snowOnGround)
end

m:On('settingsInit', applySnowOnGround)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'SnowOnGroundByDefault') then
        applySnowOnGround()
    end
end)

function m.GetWeatherNameByHash(weatherHash)
    return m.GetWeatherName(weatherHash)
end

function m.ResolveWeatherName(weatherName)
    local pack <const> = Modules.Get('graphics-pack')

    return pack and pack.WeatherName(weatherName) or weatherName
end

function m.SetWeather(weatherName, duration)
    SetWeatherTypeOvertimePersist(m.ResolveWeatherName(weatherName), duration)
end

function m.IsNextWeatherType(weatherName)
    return IsNextWeatherType(m.ResolveWeatherName(weatherName))
end

AddEventHandler('graphics-pack:naturalVisionChanged', function()
    m.SyncWeather()
end)

function m.GetCurrentWeather()
    return currentWeather
end

function m.PauseAutoWeatherUpdate(state)
    localEnvironmentConfig.autoWeatherPaused = state
end

function m.SyncWeather()
    local weatherName = m.GetWeatherNameByHash(currentWeather)

    if weatherName then
        m.SetWeather(weatherName, 0.0)
    end
end

local FROZEN_MS_PER_GAME_MINUTE = 60 * 60 * 1000
local CLOCK_DRIFT_TOLERANCE_MINUTES = 2
local appliedMsPerGameMinute

local CLOCK_GLIDE_DURATION_MS <const> = 3000

local function applyClockPace()
    local ms = localEnvironmentConfig.autoClockTimePaused and FROZEN_MS_PER_GAME_MINUTE
        or math.floor((localEnvironmentConfig.customDayDuration or m.GetDayDuration()) * 2500)

    if ms == appliedMsPerGameMinute then return end

    appliedMsPerGameMinute = ms
    NetworkOverrideClockMillisecondsPerGameMinute(ms)
end

function m.PauseAutoClockTimeUpdate(value)
    localEnvironmentConfig.autoClockTimePaused = value
    applyClockPace()
end

local function updateLocalWeather(weatherName, instant)
    if not weatherName then
        return
    end

    m.SetWeather(weatherName, instant and 0.0 or m.GetWeatherTransitionDuration())
    currentWeather = GetHashKey(weatherName)
end

local function getCurrentTerritoryWeather()
    local currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
    if currentTerritory == nil then
        while currentTerritory == nil do
            currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
            Wait(100)
        end
    end

    return cachedZonesWeathers[currentTerritory]
end

AddStateBagChangeHandler('ZonesWeathers', 'global', function(bagName, key, value)
    cachedZonesWeathers = value or {}

    local currentTerritoryWeather = getCurrentTerritoryWeather()
    if currentTerritoryWeather ~= currentWeather and not localEnvironmentConfig.autoWeatherPaused then
        updateLocalWeather(m.GetWeatherNameByHash(currentTerritoryWeather), false)
    end
end)

local function updateEnvironmentConfigState(newEnvironmentConfigState, updatedNow)
    if type(newEnvironmentConfigState) ~= 'table' then return end

    local wasAutoWeatherPaused = localEnvironmentConfig.autoWeatherPaused

    if newEnvironmentConfigState.autoWeatherPaused then
        m.PauseAutoWeatherUpdate(true)
    else
        m.PauseAutoWeatherUpdate(false)

        if wasAutoWeatherPaused then
            m:Thread(function()
                local currentTerritoryWeather = getCurrentTerritoryWeather()

                if currentTerritoryWeather ~= currentWeather and not localEnvironmentConfig.autoWeatherPaused then
                    updateLocalWeather(m.GetWeatherNameByHash(currentTerritoryWeather), false)
                end
            end)
        end
    end

    if newEnvironmentConfigState.weather and (not updatedNow or newEnvironmentConfigState.weather ~= currentWeather) then
        updateLocalWeather(m.GetWeatherNameByHash(newEnvironmentConfigState.weather), not updatedNow)
    end

    localEnvironmentConfig.autoClockTimePausedAt = newEnvironmentConfigState.autoClockTimePausedAt
    localEnvironmentConfig.customDayDuration = newEnvironmentConfigState.customDayDuration
    localEnvironmentConfig.clockDate = newEnvironmentConfigState.clockDate
    localEnvironmentConfig.clockTime = newEnvironmentConfigState.clockTime
    localEnvironmentConfig.clockTimeOffset = newEnvironmentConfigState.clockTimeOffset

    m.PauseAutoClockTimeUpdate(newEnvironmentConfigState.autoClockTimePaused)

    if updatedNow then
        m.GlideClockTime()
    else
        m.SyncClockTime()
    end

    if newEnvironmentConfigState.blackout then
        if not localEnvironmentConfig.blackout then
            SetArtificialLightsState(true)
            SetArtificialLightsStateAffectsVehicles(false)

            if updatedNow then
                SEED.PlaySoundFile('no_power.ogg', E.SoundTypes.EFFECT, 0.5)
            end
        end
    else
        if localEnvironmentConfig.blackout then
            SetArtificialLightsState(false)
            SetArtificialLightsStateAffectsVehicles(true)

            if updatedNow then
                SEED.PlaySoundFile('restored_power.ogg', E.SoundTypes.EFFECT, 0.5)
            end
        end
    end

    localEnvironmentConfig.blackout = newEnvironmentConfigState.blackout
end

AddStateBagChangeHandler('EnvironmentConfig', 'global', function(bagName, key, value)
    updateEnvironmentConfigState(value, true)
end)

m:Thread(function()
    SetWeatherOwnedByNetwork(false)

    while true do
        local currentTerritoryWeather = getCurrentTerritoryWeather()

        if currentTerritoryWeather ~= currentWeather and not localEnvironmentConfig.autoWeatherPaused then
            updateLocalWeather(m.GetWeatherNameByHash(currentTerritoryWeather), false)
        end

        Wait(15000)
    end
end)

local function calculateTimeOffset(clockPausedAt)
    local startTime = localEnvironmentConfig.startTime

    local serverStartHour = math.floor((startTime % 86400) / 3600)
    local serverStartMinute = math.floor(((startTime % 86400) % 3600) / 60)

    local currentRealTime = clockPausedAt or SEED.GetSvTime()
    local elapsedRealSeconds = currentRealTime - startTime

    local dayDuration = localEnvironmentConfig.customDayDuration or m.GetDayDuration()
    local dayDurationSeconds = dayDuration * 3600
    local gameTimeElapsedMinutes = (elapsedRealSeconds / dayDurationSeconds) * 1440

    local gameStartMinutes = serverStartHour * 60 + serverStartMinute
    local currentGameMinutes = (gameStartMinutes + gameTimeElapsedMinutes) % 1440

    local currentRealMinutes = math.floor((currentRealTime % 86400) / 60)

    local offset = currentGameMinutes - currentRealMinutes
    if offset > 720 then
        offset = offset - 1440
    elseif offset < -720 then
        offset = offset + 1440
    end

    return math.floor(offset)
end

local function getServerClockMinutes()
    local _, _, _, serverHour, serverMinute = GetUtcTime()

    local customDayDurationClockOffset = 0
    if localEnvironmentConfig.startTime then
        customDayDurationClockOffset = calculateTimeOffset(localEnvironmentConfig.autoClockTimePaused and localEnvironmentConfig.autoClockTimePausedAt)
    end

    if localEnvironmentConfig.autoClockTimePaused and localEnvironmentConfig.clockTime then
        serverHour = localEnvironmentConfig.clockTime[1]
        serverMinute = localEnvironmentConfig.clockTime[2]
    end

    return (serverHour * 60 + serverMinute + (localEnvironmentConfig.clockTimeOffset or 0) + customDayDurationClockOffset + 1440) % 1440
end

local function getMinutesToServerTime(minutes)
    return (getServerClockMinutes() - minutes + 720) % 1440 - 720
end

local function overrideClockMinutes(minutes)
    minutes = minutes % 1440
    NetworkOverrideClockTime(math.floor(minutes / 60), math.floor(minutes % 60), math.floor(minutes % 1 * 60))
end

local activeClockGlide

function m.SyncClockTime(onlyIfDrifted)
    applyClockPace()

    local drift <const> = math.abs(getMinutesToServerTime(GetClockHours() * 60 + GetClockMinutes()))

    if not onlyIfDrifted or drift > CLOCK_DRIFT_TOLERANCE_MINUTES then
        activeClockGlide = nil
        overrideClockMinutes(getServerClockMinutes())
    end

    if localEnvironmentConfig.clockDate then
        SetClockDate(localEnvironmentConfig.clockDate[1], localEnvironmentConfig.clockDate[2], GetClockYear())
    end
end

local isOverridenClockTimeNextFrame = { 0, 0 }

function m.GlideClockTime()
    local from <const> = GetClockHours() * 60 + GetClockMinutes() + GetClockSeconds() / 60

    if math.abs(getMinutesToServerTime(from)) <= CLOCK_DRIFT_TOLERANCE_MINUTES then
        return
    end

    local glide <const> = {}
    activeClockGlide = glide

    m:Thread(function()
        local startedAt <const> = GetGameTimer()

        while activeClockGlide == glide do
            local progress <const> = math.min((GetGameTimer() - startedAt) / CLOCK_GLIDE_DURATION_MS, 1)
            overrideClockMinutes(from + getMinutesToServerTime(from) * progress * progress * (3 - 2 * progress))

            if progress == 1 then
                activeClockGlide = nil
                return
            end

            Wait(0)
        end
    end)
end

function m.OverrideClockTimeNextFrame()
    isOverridenClockTimeNextFrame[1] = isOverridenClockTimeNextFrame[2]
    isOverridenClockTimeNextFrame[2] = GetFrameCount() + 1
end

function m.UpdateUiTheme()
    local hour = GetClockHours()
    local theme = (hour >= 20 or hour < 6) and 'night' or 'day'

    if theme == currentUiTheme then return end
    currentUiTheme = theme

    ui.SendHud({ action = 'ui_setTheme', theme = theme })
end

function m.GetUiTheme()
    return currentUiTheme
end

m:Thread(function()
    while not GlobalState.EnvironmentConfig do
        Wait(0)
    end

    localEnvironmentConfig.startTime = GlobalState.EnvironmentConfig.startTime

    while true do
        local frameCount = GetFrameCount()

        if not activeClockGlide and isOverridenClockTimeNextFrame[1] ~= frameCount and isOverridenClockTimeNextFrame[2] ~= frameCount then
            m.SyncClockTime(true)
        end

        m.UpdateUiTheme()

        Wait(1000)
    end
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then return end

    cachedZonesWeathers = GlobalState.ZonesWeathers or {}

    local zoneWeather = getCurrentTerritoryWeather()
    if zoneWeather then
        updateLocalWeather(m.GetWeatherNameByHash(zoneWeather), true)
    end

    updateEnvironmentConfigState(GlobalState.EnvironmentConfig, false)
end)
