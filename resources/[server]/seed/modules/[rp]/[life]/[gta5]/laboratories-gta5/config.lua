--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.ComputerInteractionDistance = 2.0

CFG.DeliveryVehicleModels = {
    'rumpo'
}

CFG.DeliveryPedModels = {
    `g_m_m_chicold_01`
}

CFG.DeliveryBoxModels = {
    `hei_prop_carrier_cargo_04b`
}

CFG.DeliveryPath = {
    { from = vec4(-2830.681, 3519.265, 7.523, 82.092),   to = vec4(-3024.747, 3325.551, 10.255, 116.435), zone = vec3(-3028.082, 3347.235, 8.690) },
    { from = vec4(1220.701, -1195.910, 35.456, 181.605), to = vec4(1122.198, -1243.541, 20.051, 27.622),  zone = vec3(1119.788, -1239.560, 20.066) },
    { from = vec4(606.402, 1401.064, 315.398, 255.788),  to = vec4(828.977, 1280.455, 359.322, 92.236),   zone = vec3(825.126, 1265.568, 359.279) },
    { from = vec4(-644.534, 5086.438, 130.998, 248.365), to = vec4(-510.873, 4937.626, 146.352, 226.221), zone = vec3(-511.881, 4934.686, 146.355) }
}

if CHECK_SERVER(eServerType.UNITY) then
    CFG.DeliveryItems = {
        ['tungsten'] = {
            name = i18n('tungsten'),
            icon = 'tungsten',
            description = i18n("laboratories_tungsten_desc"),
            weight = 0.4,
            price = 6800,
            maxDelivery = 1840,
            maxPerWeek = 4600
        },
        ['chrome'] = {
            name = i18nU('chrome'),
            icon = 'chrome',
            description = i18n("laboratories_chrome_desc"),
            weight = 1.0,
            price = 9300,
            maxDelivery = 560,
            maxPerWeek = 2000
        },
        ['titanium'] = {
            name = i18n('titanium'),
            icon = 'titanium',
            description = i18n("laboratories_titanium_desc"),
            weight = 3.0,
            price = 14000,
            maxDelivery = 190,
            maxPerWeek = 650
        }
    }
elseif CHECK_SERVER_ID("hurricane") then
    CFG.DeliveryItems = {
        ['tungsten'] = {
            name = i18n('tungsten'),
            icon = 'tungsten',
            description = i18n("laboratories_tungsten_desc"),
            weight = 0.2,
            price = 1200,
            maxDelivery = 0,
            maxPerWeek = 0
        },
        ['chrome'] = {
            name = i18nU('chrome'),
            icon = 'chrome',
            description = i18n("laboratories_chrome_desc"),
            weight = 0.15,
            price = 1000,
            maxDelivery = 0,
            maxPerWeek = 0
        },
        ['titanium'] = {
            name = i18n('titanium'),
            icon = 'titanium',
            description = i18n("laboratories_titanium_desc"),
            weight = 0.3,
            price = 20000,
            maxDelivery = 40,
            maxPerWeek = 40
        }
    }
else
    CFG.DeliveryItems = {
        ['tungsten'] = {
            name = i18n('tungsten'),
            icon = 'tungsten',
            description = i18n("laboratories_tungsten_desc"),
            weight = 0.2,
            price = 1200,
            maxDelivery = 10,
            maxPerWeek = 20
        },
        ['chrome'] = {
            name = i18nU('chrome'),
            icon = 'chrome',
            description = i18n("laboratories_chrome_desc"),
            weight = 0.15,
            price = 1000,
            maxDelivery = 10,
            maxPerWeek = 20
        },
        ['titanium'] = {
            name = i18n('titanium'),
            icon = 'titanium',
            description = i18n("laboratories_titanium_desc"),
            weight = 0.3,
            price = 1500,
            maxDelivery = 10,
            maxPerWeek = 20
        }
    }
end

CFG.AllowedHoursToStartDelivery = {
    start = 21,
    stop = 1
}

CFG.PayWithOneCurrencyAtATime = true
CFG.PreparationTimeSecs = 60 * 60
CFG.AllowedTimeToRetrieveDeliverySecs = 2 * 60 * 60

if DEV then
    CFG.AllowedHoursToStartDelivery = nil
    CFG.PreparationTimeSecs = 5
end

Modules.Get("laboratories-gta5"):CFG(CFG)
