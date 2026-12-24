--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local GovTerritory = GovTerritory

if CHECK_SERVER(eServerType.HURRICANE) then
    DayDuration = 2
else
    DayDuration = 4
end

MaxMessageRadius = 500

WeatherTransitionDuration = 30.0
WeatherChangeInterval = 30 * (60 * 1000)
WeatherChangeChance = 0.4

if MAP == 'ninja' then
    WeathersWeight = {
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1,
    }

    Zones = {
        {
            territoryId = GovTerritory.KONOHA,
            weathers = { `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY` }
        },
        {
            territoryId = GovTerritory.SUNA,
            weathers = { `EXTRASUNNY`, `CLEAR` }
        }
    }
elseif MAP == 'london' then
    WeathersWeight = {
        [`EXTRASUNNY`] = 0.4,
        [`CLEAR`] = 0.3,
        [`CLOUDS`] = 0.4,
        [`FOGGY`] = 0.1,
        [`OVERCAST`] = 0.3,
        [`CLEARING`] = 0.15,
        [`RAIN`] = 0.1
    }

    Zones = {
        {
            territoryId = GovTerritory.LONDON,
            weathers = { `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY`, `OVERCAST`, `CLEARING`, `RAIN` }
        },
    }
elseif CHECK_SERVER_ID("hurricane") then
    WeathersWeight = {
        [`XMAS`] = 3.2,
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1,
        [`RAIN`] = 0.2
    }

    Zones = {
        {
            territoryId = GovTerritory.LOS_SANTOS_COUNTY,
            weathers = {  `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY`, `RAIN` }
        },
        {
            territoryId = GovTerritory.BLAINE_COUNTY,
            weathers = {  `EXTRASUNNY`, `CLEAR`, `RAIN` }
        },
        {
            territoryId = GovTerritory.CAYO_PERICO,
            weathers = {  `EXTRASUNNY` }
        }
    }
else
    SnowOnGroundByDefault = false

    WeathersWeight = {
        [`XMAS`] = 3.2,
        [`EXTRASUNNY`] = 0.8,
        [`CLEAR`] = 0.5,
        [`CLOUDS`] = 0.2,
        [`FOGGY`] = 0.1
    }

    Zones = {
        {
            territoryId = GovTerritory.LOS_SANTOS_COUNTY,
            weathers = {  `CLEAR`, `EXTRASUNNY`, `CLOUDS`, `FOGGY` }
        },
        {
            territoryId = GovTerritory.BLAINE_COUNTY,
            weathers = {  `EXTRASUNNY`, `CLEAR` }
        },
        {
            territoryId = GovTerritory.CAYO_PERICO,
            weathers = {  `EXTRASUNNY` }
        }
    }
end
