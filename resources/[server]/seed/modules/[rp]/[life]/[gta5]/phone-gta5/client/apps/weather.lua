--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local weathers <const> = {
    [`BLIZZARD`] = { background = 'snow', icon = 'snow', temperature = { -15, 10 } },
    [`CLEAR`] = { background = 'sunny', icon = 'sunny', temperature = { 80, 95 } },
    [`CLEARING`] = { background = 'rain', icon = 'cloudy', temperature = { 75, 85 } },
    [`CLOUDS`] = { background = 'cloudy', icon = 'cloudy', temperature = { 80, 90 } },
    [`EXTRASUNNY`] = { background = 'sunny', icon = 'sunny', temperature = { 90, 110 } },
    [`FOGGY`] = { background = 'cloudy', icon = 'fog', temperature = { 80, 90 } },
    [`HALLOWEEN`] = { background = 'night', icon = 'tornado', temperature = { 50, 60 } },
    [`NEUTRAL`] = { background = 'cloudy', icon = 'partly-cloudy', temperature = { 80, 95 } },
    [`OVERCAST`] = { background = 'cloudy', icon = 'partly-cloudy', temperature = { 80, 85 } },
    [`RAIN`] = { background = 'rain', icon = 'cloudy', temperature = { 75, 90 } },
    [`SMOG`] = { background = 'cloudy', icon = 'fog', temperature = { 90, 95 } },
    [`SNOW`] = { background = 'snow', icon = 'snow', temperature = { 0, 32 } },
    [`SNOWLIGHT`] = { background = 'snow', icon = 'snow', temperature = { 0, 32 } },
    [`THUNDER`] = { background = 'rain', icon = 'thunder', temperature = { 75, 90 } },
    [`XMAS`] = { background = 'snow', icon = 'snow', temperature = { -5, 15 } },
}

local function getCurrentWeatherHash()
    local hash <const> = GetWeatherTypeTransition()

    local pack <const> = Modules.Get('graphics-pack')

    return pack and pack.BaseWeatherHash(hash) or hash
end

local function getData()
    local currentWeather = getCurrentWeatherHash()
    local preset = weathers[currentWeather] or weathers[`CLEAR`]
    local rainLevel = GetRainLevel()
    local windSpeed = GetWindSpeed()
    local windDirection = GetWindDirection()
    local hour = GetClockHours()
    local night = hour >= 21 or hour <= 5
    local data = { background = preset.background, icon = preset.icon }

    if rainLevel > 0.6 then
        data.icon = 'heavy-rain'
    elseif rainLevel > 0.3 then
        data.icon = 'rain'
    elseif rainLevel > 0.0 then
        data.icon = 'drizzle'
    end

    if data.icon == 'partly-cloudy' then
        data.icon = night and 'partly-cloudy-night' or 'partly-cloudy-sunny'
    elseif data.icon == 'sunny' and night then
        data.icon = 'night'
    end

    if data.background == 'sunny' and night then
        data.background = 'night'
    end

    if not data.icon:find('snow') and not data.icon:find('rain') and windSpeed > 10 then
        data.icon = 'windy'
    end

    local low, high = preset.temperature[1], preset.temperature[2]
    local temperature = math.random(math.min(low, high), math.max(low, high))
    data.temperature = temperature

    if windSpeed > 4 and temperature < 50 then
        local windSpeedMph = windSpeed * 2.236936
        local feelsLike = 35.74 + 0.6215 * temperature - 35.75 * windSpeedMph ^ 0.16 + 0.4275 * temperature * windSpeedMph ^ 0.16

        data.feelsLike = math.min(math.floor(feelsLike), temperature)
    end

    data.windAngle = math.atan(windDirection.x, windDirection.y) * 180 / math.pi + 180
    data.windSpeed = windSpeed
    data.city = m:CFG().CityName

    return data
end

m.UI.On('Weather', function(data, cb)
    if type(data) == 'table' and data.action == 'getData' then
        cb(getData())
    end
end)
