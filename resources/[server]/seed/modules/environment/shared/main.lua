--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local govTerritories = Modules.Get('gov-territories')

m.Errors = {
    [0x1] = i18n("generic_error"),
}

m:LoadConfigs(govTerritories and { GovTerritory = govTerritories.GovTerritory } or nil)

if not IS_GTA5 then
    return
end

local CFG = m:CFG()

local DEFAULT_DAY_DURATION <const> = 4
local DEFAULT_WEATHER_TRANSITION_DURATION <const> = 30.0
local DEFAULT_MAX_MESSAGE_RADIUS <const> = 500

m.WeathersHashmap = {
    [`EXTRASUNNY`] = 'EXTRASUNNY',
    [`CLEAR`] = 'CLEAR',
    [`CLOUDS`] = 'CLOUDS',
    [`SMOG`] = 'SMOG',
    [`FOGGY`] = 'FOGGY',
    [`OVERCAST`] = 'OVERCAST',
    [`RAIN`] = 'RAIN',
    [`THUNDER`] = 'THUNDER',
    [`CLEARING`] = 'CLEARING',
    [`NEUTRAL`] = 'NEUTRAL',
    [`SNOW`] = 'SNOW',
    [`BLIZZARD`] = 'BLIZZARD',
    [`SNOWLIGHT`] = 'SNOWLIGHT',
    [`XMAS`] = 'XMAS',
    [`HALLOWEEN`] = 'HALLOWEEN'
}

m.WeathersLabels = {
    [`EXTRASUNNY`] = i18n("environment_weather_extrasunny"),
    [`CLEAR`] = i18n("clear"),
    [`CLOUDS`] = i18n("cloudy"),
    [`SMOG`] = i18n("smog"),
    [`FOGGY`] = i18n("foggy"),
    [`OVERCAST`] = i18n("overcast"),
    [`RAIN`] = i18n("rain"),
    [`THUNDER`] = i18n("thunderstorm"),
    [`CLEARING`] = i18n("clearing"),
    [`NEUTRAL`] = i18n("neutral"),
    [`SNOW`] = i18nU("snow"),
    [`BLIZZARD`] = i18n("blizzard"),
    [`SNOWLIGHT`] = i18n("environment_weather_snowlight"),
    [`XMAS`] = i18n("christmas"),
    [`HALLOWEEN`] = i18n("halloween")
}

m.WeatherOptions = {}

function m.GetDayDuration()
    return CFG.DayDuration or DEFAULT_DAY_DURATION
end

function m.GetWeatherTransitionDuration()
    return CFG.WeatherTransitionDuration or DEFAULT_WEATHER_TRANSITION_DURATION
end

function m.GetMaxMessageRadius()
    return CFG.MaxMessageRadius or DEFAULT_MAX_MESSAGE_RADIUS
end

for weatherHash, weatherName in pairs(m.WeathersHashmap) do
    m.WeatherOptions[#m.WeatherOptions + 1] = { label = m.WeathersLabels[weatherHash] or weatherName, value = weatherName }
end

table.sort(m.WeatherOptions, function(a, b)
    return a.label < b.label
end)

function m.GetWeatherName(weatherHash)
    if type(weatherHash) ~= 'number' then
        return nil
    end

    return m.WeathersHashmap[weatherHash]
end

m.InteriorsPresets = {
    {
        id = 'mazebank_arena',
        ipl = 'gabz_mba_milo_',
        coords = vec3(-324.22030000, -1968.49300000, 20.60336000),
        defaultPreset = 'fame_or_shame',
        presets = {
            ['basketball'] = {
                ipls = { 'gabz_ipl_mba_sign_basketball' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_basketball',
                    'mba_jumbotron'
                }
            },
            ['derby'] = {
                ipls = { 'gabz_ipl_mba_sign_derby' },
                entitySets = {
                    'mba_cover',
                    'mba_terrain',
                    'mba_derby',
                    'mba_ring_of_fire'
                }
            },
            ['paintball'] = {
                ipls = { 'gabz_ipl_mba_sign_paintball' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_paintball',
                    'mba_jumbotron'
                }
            },
            ['concert'] = {
                ipls = { 'gabz_ipl_mba_sign_concert' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_concert',
                    'mba_jumbotron'
                }
            },
            ['fashion'] = {
                ipls = { 'gabz_ipl_mba_sign_fashion' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_fashion',
                    'mba_jumbotron'
                }
            },
            ['fame_or_shame'] = {
                ipls = { 'gabz_ipl_mba_sign_fameorshame' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_backstage',
                    'mba_fameorshame',
                    'mba_jumbotron'
                }
            },
            ['wrestling'] = {
                ipls = { 'gabz_ipl_mba_sign_wrestling' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_wrestling',
                    'mba_jumbotron'
                }
            },
            ['mma'] = {
                ipls = { 'gabz_ipl_mba_sign_mma' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_mma',
                    'mba_jumbotron'
                }
            },
            ['boxing'] = {
                ipls = { 'gabz_ipl_mba_sign_boxing' },
                entitySets = {
                    'mba_tribune',
                    'mba_tarps',
                    'mba_fighting',
                    'mba_boxing',
                    'mba_jumbotron'
                }
            },
            ['curling'] = {
                ipls = { 'gabz_ipl_mba_sign_curling' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_curling'
                }
            },
            ['rocket_league'] = {
                ipls = { 'gabz_ipl_mba_sign_banditoleague' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_rocketleague'
                }
            },
            ['soccer'] = {
                ipls = { 'gabz_ipl_mba_sign_soccer' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_field',
                    'mba_soccer'
                }
            },
            ['ice_hockey'] = {
                ipls = { 'gabz_ipl_mba_sign_icehockey' },
                entitySets = {
                    'mba_tribune',
                    'mba_chairs',
                    'mba_field',
                    'mba_hockey'
                }
            },
            ['gokart_track_1'] = {
                ipls = { 'gabz_ipl_mba_sign_gokart' },
                entitySets = {
                    'mba_cover',
                    'mba_gokart_01'
                }
            },
            ['gokart_track_2'] = {
                ipls = { 'gabz_ipl_mba_sign_gokart' },
                entitySets = {
                    'mba_cover',
                    'mba_gokart_02'
                }
            },
            ['trackmania_track_1'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_01'
                }
            },
            ['trackmania_track_2'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_02'
                }
            },
            ['trackmania_track_3'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_03'
                }
            },
            ['trackmania_track_4'] = {
                ipls = { 'gabz_ipl_mba_sign_banditomania' },
                entitySets = {
                    'mba_cover',
                    'mba_trackmania_04'
                }
            }
        }
    }
}

for _, interior in ipairs(m.InteriorsPresets) do
    for _, preset in pairs(interior.presets or {}) do
        for i, entitySet in ipairs(preset.entitySets or {}) do
            if type(entitySet) == 'string' then
                preset.entitySets[i] = { name = entitySet, enable = true }
            end
        end
    end
end

function m.GetInterior(interiorId)
    for _, interior in ipairs(m.InteriorsPresets) do
        if interior.id == interiorId then
            return interior
        end
    end
end