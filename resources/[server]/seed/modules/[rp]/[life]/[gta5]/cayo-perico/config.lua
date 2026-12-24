--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.CurrenciesCode = {
    ['cash'] = 'USD',
    ['peso'] = 'MXN'
}

CFG.TaxPercentage = 0.1

CFG.CurrencyExchangeOffices = {
    {
        ped = { model = `csb_popov`, coords = vec3(4519.96, -4514.3, 3.51), heading = 35.22 },
        exchanges = {
            {label = i18n('cayo_exchange_dollar_to_peso'), from = 'cash', to = 'peso'},
            {label = i18n('cayo_exchange_peso_to_dollar'), from = 'peso', to = 'cash'}
        }
    }
}

CFG.Blip = {
    name = i18n('currency_exchange'),
    sprite = 500,
    color = 11
}

if CHECK_SERVER_ID("unity_legacy") then
    CFG.Flights = {
        travelInfo = {
            ls = {
                label = 'Los Santos',
                spawnCoords = vec3(-1041.010, -2745.181, 20.359),
                ped = { model = `mp_m_boatstaff_01`, coords = vec3(-1042.010, -2745.181, 20.359), heading =  327.005 },
                planeCoords = {
                    takeoff = vector4(-1568.342, -3010.389, 12.945, 239.8),
                    flight = vector4(1203.030, -4628.964, 828.312, 240.366),
                    landing = vector4(-939.320, -3370.440, 30.047, 61.124)
                },
                planeModel = 'shamal',
                landingCamCoords = vector3(-1021.089, -3316.546, 14.971),
                possibleNpcs = {
                    `a_f_y_yoga_01`,
                    `a_f_y_gencaspat_01`,
                    `a_f_y_hiker_01`,
                    `a_m_m_indian_01`,
                    `a_m_m_mexlabor_01`,
                    `a_m_m_og_boss_01`,
                    `a_m_m_stlat_02`,
                    `a_m_y_beachvesp_0`,
                    `a_m_y_epsilon_01`,
                    `a_m_y_ktown_01`,
                },
                flightTimes = {
                    takeoff = 11000,
                    flight = 40000,
                    landing = 8000
                },
                price = 500,
                to = 'cayo',
            },
            cayo = {
                label = 'Cayo Perico',
                spawnCoords = vec3(4424.709, -4483.224, 3.279),
                ped = { model = `mp_m_boatstaff_01`, coords = vec3(4425.709, -4483.224, 3.279), heading = 195.288 },
                planeCoords = {
                    takeoff = vector4(4432.134, -4515.243, 3.184, 109.515),
                    flight = vector4(2338.170, -5302.484, 591.435, 102.639),
                    landing = vector4(3916.646, -4703.433, 19.641, 290.021)
                },
                planeModel = 'shamal',
                landingCamCoords = vector3(4032.018, -4662.542, 5.184),
                possibleNpcs = {
                    `a_f_y_yoga_01`,
                    `a_f_y_gencaspat_01`,
                    `a_f_y_hiker_01`,
                    `a_m_m_indian_01`,
                    `a_m_m_mexlabor_01`,
                    `a_m_m_og_boss_01`,
                    `a_m_m_stlat_02`,
                    `a_m_y_beachvesp_0`,
                    `a_m_y_epsilon_01`,
                    `a_m_y_ktown_01`,
                },
                flightTimes = {
                    takeoff = 11000,
                    flight = 40000,
                    landing = 8000
                },
                price = 500,
                to = 'ls'
            }
        },
        flightCams = {
                ['shamal'] = {
                    { entity = 'plane', attachOffset = vector3(-1.6, 1.9, 0.6), pointedOffset = vector3(28.0, -1.7, -6), fov = 60.0 },
                    { entity = 'plane', attachOffset = vector3(8.0, -10.0, 5.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                    { entity = 'plane', attachOffset = vector3(-4.0, -10.0, 5.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                    { entity = 'plane', attachOffset = vector3(-5.0, -10.0, 6.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                },
                ['luxor'] = {
                    { entity = 'plane', attachOffset = vector3(-1.6, 1.9, 0.6), pointedOffset = vector3(28.0, -1.7, -6), fov = 60.0 },
                    { entity = 'plane', attachOffset = vector3(8.0, -10.0, 5.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                    { entity = 'plane', attachOffset = vector3(-4.0, -10.0, 5.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                    { entity = 'plane', attachOffset = vector3(-5.0, -10.0, 6.0), pointedOffset = vector3(-0.7, -0.2, 0.85) },
                },
        },
        blip = {
            sprite = 16,
            label = i18n("airport")
        }
    }
else
    CFG.Flights = {}
end

CFG.FlightCamDurations = { 3000, 6000 }

Modules.Get("cayo-perico"):CFG(CFG)
