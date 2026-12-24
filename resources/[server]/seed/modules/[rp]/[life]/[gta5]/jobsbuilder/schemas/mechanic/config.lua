--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.CleaningDuration = 5000
CFG.RepairEngineDuration = 20000
CFG.RepairAppearanceDuration = 30000
CFG.RepairTiresDuration = 25000
CFG.ServiceDuration = 30000

CFG.RepairDuration = 1000 * 90

CFG.RepairMinDistance = 2.5

CFG.RepairEnginePrice = 2000
CFG.RepairAppearancePrice = 800
CFG.RepairTiresPrice = 600
CFG.ServicePrice = 2500

if CHECK_SERVER_ID("hurricane") or CHECK_SERVER_ID("hurricane") then
    CFG.RepairEnginePrice = 8000
    CFG.RepairAppearancePrice = 3200
    CFG.RepairTiresPrice = 2400
end

CFG.EnableCustomPlateText = true

CFG.BasicPrices = {
    ['plateIndex'] = 2000,
    ['plate'] = CHECK_SERVER_ID("hurricane") and 8000000 or 400000,
    ['customColor1'] = 10000,
    ['customColor2'] = 10000,
    ['modLivery'] = 20000,
    ['tyreSmokeColor'] = 6000
}

CFG.BiometricLockPrice = 10000
CFG.FlatbedModels = {
    [`flatbed`] = { attachBone = 0,  attachOffset = { x = 0.0, y = -2.5, z = 0.85 }, allowedDistance = 10 },
    [`onx_tftowson`] = { attachBone = 65, attachOffset = { x = 0.0, y = -0.3, z = 0.35 }, allowedDistance = 10 },
    [`onx_tftowson2`] = { attachBone = 71, attachOffset = { x = 0.0, y = -0.3, z = 0.35 }, allowedDistance = 10 }
}

CFG.Colors = {
    ['Noir'] = {
        { index = 0, label = i18nU('black'), price = 8000 },
        { index = 1, label = i18nU('graphite'), price = 8000 },
        { index = 2, label = i18nU('black_metallic'), price = 8000 },
        { index = 3, label = i18nU('caststeel'), price = 8000 },
        { index = 11, label = i18nU('black_anth'), price = 8000 },
        { index = 12, label = i18nU('matteblack'), price = 8000 },
        { index = 15, label = i18nU('darknight'), price = 8000 },
        { index = 16, label = i18nU('deepblack'), price = 8000 },
        { index = 21, label = i18nU('oil'), price = 8000 },
        { index = 147, label = i18nU('carbon'), price = 8000 }
    },
    ['Blanc'] = {
        { index = 106, label = i18nU('vanilla'), price = 8000 },
        { index = 107, label = i18nU('creme'), price = 8000 },
        { index = 111, label = i18nU('white'), price = 8000 },
        { index = 112, label = i18nU('polarwhite'), price = 8000 },
        { index = 113, label = i18nU('beige'), price = 8000 },
        { index = 121, label = i18nU('mattewhite'), price = 8000 },
        { index = 122, label = i18nU('snow'), price = 8000 },
        { index = 131, label = i18nU('cotton'), price = 8000 },
        { index = 132, label = i18nU('alabaster'), price = 8000 },
        { index = 134, label = i18nU('purewhite'), price = 8000 }
    },
    ['Gris'] = {
        { index = 4, label = i18nU('silver'), price = 8000 },
        { index = 5, label = i18nU('metallicgrey'), price = 8000 },
        { index = 6, label = i18nU('laminatedsteel'), price = 8000 },
        { index = 7, label = i18nU('darkgray'), price = 8000 },
        { index = 8, label = i18nU('rockygray'), price = 8000 },
        { index = 9, label = i18nU('graynight'), price = 8000 },
        { index = 10, label = i18nU('aluminum'), price = 8000 },
        { index = 13, label = i18nU('graymat'), price = 8000 },
        { index = 14, label = i18nU('lightgrey'), price = 8000 },
        { index = 17, label = i18nU('asphaltgray'), price = 8000 },
        { index = 18, label = i18nU('grayconcrete'), price = 8000 },
        { index = 19, label = i18nU('darksilver'), price = 8000 },
        { index = 20, label = i18nU('magnesite'), price = 8000 },
        { index = 22, label = i18nU('nickel'), price = 8000 },
        { index = 23, label = i18nU('zinc'), price = 8000 },
        { index = 24, label = i18nU('dolomite'), price = 8000 },
        { index = 25, label = i18nU('bluesilver'), price = 8000 },
        { index = 26, label = i18nU('titanium'), price = 8000 },
        { index = 66, label = i18nU('steelblue'), price = 8000 },
        { index = 93, label = i18nU('champagne'), price = 8000 },
        { index = 144, label = i18nU('grayhunter'), price = 8000 },
        { index = 156, label = i18nU('grey'), price = 8000 }
    },
    ['Rouge'] = {
        { index = 27, label = i18nU('red'), price = 8000 },
        { index = 28, label = i18nU('torino_red'), price = 8000 },
        { index = 29, label = i18nU('poppy'), price = 8000 },
        { index = 30, label = i18nU('copper_red'), price = 8000 },
        { index = 31, label = i18nU('cardinal'), price = 8000 },
        { index = 32, label = i18nU('brick'), price = 8000 },
        { index = 33, label = i18nU('garnet'), price = 8000 },
        { index = 34, label = i18nU('cabernet'), price = 8000 },
        { index = 35, label = i18nU('candy'), price = 8000 },
        { index = 39, label = i18nU('matte_red'), price = 8000 },
        { index = 40, label = i18nU('dark_red'), price = 8000 },
        { index = 43, label = i18nU('red_pulp'), price = 8000 },
        { index = 44, label = i18nU('bril_red'), price = 8000 },
        { index = 46, label = i18nU('pale_red'), price = 8000 },
        { index = 143, label = i18nU('wine_red'), price = 8000 },
        { index = 150, label = i18nU('volcano'), price = 8000 }
    },
    ['Rose'] = {
        { index = 135, label = i18nU('electricpink'), price = 8000 },
        { index = 136, label = i18nU('salmon'), price = 8000 },
        { index = 137, label = i18nU('sugarplum'), price = 8000 }
    },
    ['Bleu'] = {
        { index = 54, label = i18nU('topaz'), price = 8000 },
        { index = 60, label = i18nU('light_blue'), price = 8000 },
        { index = 61, label = i18nU('galaxy_blue'), price = 8000 },
        { index = 62, label = i18nU('dark_blue'), price = 8000 },
        { index = 63, label = i18nU('azure'), price = 8000 },
        { index = 64, label = i18nU('navy_blue'), price = 8000 },
        { index = 65, label = i18nU('lapis'), price = 8000 },
        { index = 67, label = i18nU('blue_diamond'), price = 8000 },
        { index = 68, label = i18nU('surfer'), price = 8000 },
        { index = 69, label = i18nU('pastel_blue'), price = 8000 },
        { index = 70, label = i18nU('celeste_blue'), price = 8000 },
        { index = 73, label = i18nU('rally_blue'), price = 8000 },
        { index = 74, label = i18nU('blue_paradise'), price = 8000 },
        { index = 75, label = i18nU('blue_night'), price = 8000 },
        { index = 77, label = i18nU('cyan_blue'), price = 8000 },
        { index = 78, label = i18nU('cobalt'), price = 8000 },
        { index = 79, label = i18nU('electric_blue'), price = 8000 },
        { index = 80, label = i18nU('horizon_blue'), price = 8000 },
        { index = 82, label = i18nU('metallic_blue'), price = 8000 },
        { index = 83, label = i18nU('aquamarine'), price = 8000 },
        { index = 84, label = i18nU('blue_agathe'), price = 8000 },
        { index = 85, label = i18nU('zirconium'), price = 8000 },
        { index = 86, label = i18nU('spinel'), price = 8000 },
        { index = 87, label = i18nU('tourmaline'), price = 8000 },
        { index = 127, label = i18nU('paradise'), price = 8000 },
        { index = 140, label = i18nU('bubble_gum'), price = 8000 },
        { index = 141, label = i18nU('midnight_blue'), price = 8000 },
        { index = 146, label = i18nU('forbidden_blue'), price = 8000 },
        { index = 157, label = i18nU('glacier_blue'), price = 8000 }
    },
    ['Jaune'] = {
        { index = 42, label = i18nU('yellow'), price = 8000 },
        { index = 88, label = i18nU('wheat'), price = 8000 },
        { index = 89, label = i18nU('raceyellow'), price = 8000 },
        { index = 91, label = i18nU('paleyellow'), price = 8000 },
        { index = 126, label = i18nU('lightyellow'), price = 8000 }
    },
    ['Vert'] = {
        { index = 49, label = i18nU('met_dark_green'), price = 8000 },
        { index = 50, label = i18nU('rally_green'), price = 8000 },
        { index = 51, label = i18nU('pine_green'), price = 8000 },
        { index = 52, label = i18nU('olive_green'), price = 8000 },
        { index = 53, label = i18nU('light_green'), price = 8000 },
        { index = 55, label = i18nU('lime_green'), price = 8000 },
        { index = 56, label = i18nU('forest_green'), price = 8000 },
        { index = 57, label = i18nU('lawn_green'), price = 8000 },
        { index = 58, label = i18nU('imperial_green'), price = 8000 },
        { index = 59, label = i18nU('green_bottle'), price = 8000 },
        { index = 92, label = i18nU('citrus_green'), price = 8000 },
        { index = 125, label = i18nU('green_anis'), price = 8000 },
        { index = 128, label = i18nU('khaki'), price = 8000 },
        { index = 133, label = i18nU('army_green'), price = 8000 },
        { index = 151, label = i18nU('dark_green'), price = 8000 },
        { index = 152, label = i18nU('hunter_green'), price = 8000 },
        { index = 155, label = i18nU('matte_foilage_green'), price = 8000 }
    },
    ['Orange'] = {
        { index = 36, label = i18nU('tangerine'), price = 8000 },
        { index = 38, label = i18nU('orange'), price = 8000 },
        { index = 41, label = i18nU('matteorange'), price = 8000 },
        { index = 123, label = i18nU('lightorange'), price = 8000 },
        { index = 124, label = i18nU('peach'), price = 8000 },
        { index = 130, label = i18nU('pumpkin'), price = 8000 },
        { index = 138, label = i18nU('orangelambo'), price = 8000 }
    },
    ['Marron'] = {
        { index = 45, label = i18nU('copper'), price = 8000 },
        { index = 47, label = i18nU('lightbrown'), price = 8000 },
        { index = 48, label = i18nU('darkbrown'), price = 8000 },
        { index = 90, label = i18nU('bronze'), price = 8000 },
        { index = 94, label = i18nU('brownmetallic'), price = 8000 },
        { index = 95, label = i18nU('espresso'), price = 8000 },
        { index = 96, label = i18nU('chocolate'), price = 8000 },
        { index = 97, label = i18nU('terracotta'), price = 8000 },
        { index = 98, label = i18nU('marble'), price = 8000 },
        { index = 99, label = i18nU('sand'), price = 8000 },
        { index = 100, label = i18nU('sepia'), price = 8000 },
        { index = 101, label = i18nU('bison'), price = 8000 },
        { index = 102, label = i18nU('palm'), price = 8000 },
        { index = 103, label = i18nU('caramel'), price = 8000 },
        { index = 104, label = i18nU('rust'), price = 8000 },
        { index = 105, label = i18nU('chestnut'), price = 8000 },
        { index = 108, label = i18nU('brown'), price = 8000 },
        { index = 109, label = i18nU('hazelnut'), price = 8000 },
        { index = 110, label = i18nU('shell'), price = 8000 },
        { index = 114, label = i18nU('mahogany'), price = 8000 },
        { index = 115, label = i18nU('cauldron'), price = 8000 },
        { index = 116, label = i18nU('blond'), price = 8000 },
        { index = 129, label = i18nU('gravel'), price = 8000 },
        { index = 153, label = i18nU('darkearth'), price = 8000 },
        { index = 154, label = i18nU('desert'), price = 8000 }
    },
    ['Violet'] = {
        { index = 71, label = i18nU('indigo'), price = 8000 },
        { index = 72, label = i18nU('deeppurple'), price = 8000 },
        { index = 76, label = i18nU('darkviolet'), price = 8000 },
        { index = 81, label = i18nU('amethyst'), price = 8000 },
        { index = 142, label = i18nU('mysticalviolet'), price = 8000 },
        { index = 145, label = i18nU('purplemetallic'), price = 8000 },
        { index = 148, label = i18nU('matteviolet'), price = 8000 },
        { index = 149, label = i18nU('mattedeeppurple'), price = 8000 }
    },
    ['Chrome'] = {
        { index = 117, label = i18nU('brushedchrome'), price = 8000 },
        { index = 118, label = i18nU('blackchrome'), price = 8000 },
        { index = 119, label = i18nU('brushedaluminum'), price = 8000 },
        { index = 120, label = i18nU('chrome'), price = 8000 }
    },
    ['Or'] = {
        { index = 37, label = i18nU('gold'), price = 8000 },
        { index = 158, label = i18nU('puregold'), price = 8000 },
        { index = 159, label = i18nU('brushedgold'), price = 8000 },
        { index = 160, label = i18nU('lightgold'), price = 8000 }
    },
}

CFG.Wheels = {
    [0] = { label = 'Sport', pricePercentage = 4.0 },
    [1] = { label = 'Muscle', pricePercentage = 2.0 },
    [2] = { label = 'Lowrider', pricePercentage = 3.0 },
    [3] = { label = 'SUV', pricePercentage = 2.5 },
    [4] = { label = 'Tout-terrain', pricePercentage = 5.0 },
    [5] = { label = 'Tuning', pricePercentage = 6.0 },
    [6] = { label = 'Moto', pricePercentage = 1.5 },
    [7] = { label = 'Haut de gamme', pricePercentage = 5.0 },
    [8] = { label = 'Benny\'s Original', pricePercentage = 4.0 },
    [9] = { label = 'Benny\'s Bespoke', pricePercentage = 4.0 },
    [10] = { label = 'Open Wheel', pricePercentage = 4.0 },
    [11] = { label = 'Street', pricePercentage = 5.0 },
    [12] = { label = 'Track', pricePercentage = 4.0 }
}

CFG.ModsPricePercentages = {
    [16] = { 0, 40, 45, 55, 70, 90 },
    [11] = { 0, 20, 25, 35, 50, 70 },
    [12] = { 0, 8, 10, 14, 20 },
    [15] = { 0, 2, 4, 6, 7, 8, 10, 12 },
    [13] = { 0, 15, 20, 30, 45 },
    [18] = { 0, 55 }
}

CFG.ExtraMods = {
    [0] = { label = i18n('veh_mod_0'), pricePercentage = 1.0 },
    [1] = { label = i18n('veh_mod_1'), pricePercentage = 1.0 },
    [2] = { label = i18n('veh_mod_2'), pricePercentage = 1.0 },
    [3] = { label = i18n('veh_mod_3'), pricePercentage = 1.0 },
    [4] = { label = i18n('veh_mod_4'), pricePercentage = 1.0 },
    [5] = { label = i18n('veh_mod_5'), pricePercentage = 1.0 },
    [6] = { label = i18n('veh_mod_6'), pricePercentage = 1.0 },
    [7] = { label = i18n('hood'), pricePercentage = 1.0 },
    [8] = { label = i18n('veh_mod_8'), pricePercentage = 1.0 },
    [9] = { label = i18n('veh_mod_9'), pricePercentage = 1.0 },
    [10] = { label = i18n('veh_mod_10'), pricePercentage = 1.0 },
    [14] = { label = i18n('veh_mod_14'), pricePercentage = 1.0 },
    [19] = { label = i18n('veh_mod_19'), pricePercentage = 1.0 },
    [21] = { label = i18n('veh_mod_21'), pricePercentage = 1.0 },
    [25] = { label = i18n('veh_mod_25'), pricePercentage = 1.0 },
    [26] = { label = i18n('veh_mod_26'), pricePercentage = 1.0 },
    [27] = { label = i18n('veh_mod_27'), pricePercentage = 1.0 },
    [28] = { label = i18n('veh_mod_28'), pricePercentage = 1.0 },
    [30] = { label = i18n('veh_mod_30'), pricePercentage = 1.0 },
    [32] = { label = i18n('seats'), pricePercentage = 1.0 },
    [33] = { label = i18n('veh_mod_33'), pricePercentage = 1.0 },
    [34] = { label = i18n('veh_mod_34'), pricePercentage = 1.0 },
    [35] = { label = i18n('veh_mod_35'), pricePercentage = 1.0 },
    [37] = { label = i18n('trunk'), pricePercentage = 1.0, doorsToOpen = { 5 } },
    [39] = { label = i18n('veh_mod_39'), pricePercentage = 1.0, doorsToOpen = { 4 } },
    [46] = { label = i18n('veh_mod_46'), pricePercentage = 1.0 },
    [47] = { label = i18n('veh_mod_47'), pricePercentage = 1.0 },
    [49] = { label = i18n('veh_mod_49'), pricePercentage = 1.0 },
}

CFG.WindowTints = {
    { label = i18nU('none_f'), price = 0 },
    { label = 'Pure black', price = 12000 },
    { label = 'Dark smoke', price = 8000 },
    { label = 'Light smoke', price = 3000 },
    { label = 'Stock', price = 2000 },
    { label = 'Limo', price = 1000 },
    { label = 'Green', price = 1000 }
}

CFG.XenonColors = {
    { label = i18nU('white'), price = 10000 },
    { label = i18nU('blue'), price = 10000 },
    { label = i18nU('electric_blue'), price = 10000 },
    { label = i18nU('mint_green'), price = 10000 },
    { label = i18n('lime_green'), price = 10000 },
    { label = i18nU('yellow'), price = 10000 },
    { label = 'Golden Shower', price = 10000 },
    { label = i18nU('orange'), price = 10000 },
    { label = i18nU('red'), price = 10000 },
    { label = i18n('pony_pink'), price = 10000 },
    { label = i18n('hot_pink'), price = 10000 },
    { label = i18nU('purple'), price = 10000 },
    { label = i18n('ultra_purple'), price = 10000 },
}

CFG.Neons = {
    { label = i18nU('white'), r = 255, g = 255, b = 255, price = 10000 },
    { label = "Slate Gray", r = 112, g = 128, b = 144, price = 10000 },
    { label = "Blue", r = 0, g = 0, b = 255, price = 10000 },
    { label = "Light Blue", r = 0, g = 150, b = 255, price = 10000 },
    { label = "Navy Blue", r = 0, g = 0, b = 128, price = 10000 },
    { label = "Sky Blue", r = 135, g = 206, b = 235, price = 10000 },
    { label = "Turquoise", r = 0, g = 245, b = 255, price = 10000 },
    { label = "Mint Green", r = 50, g = 255, b = 155, price = 10000 },
    { label = "Lime Green", r = 0, g = 255, b = 0, price = 10000 },
    { label = "Olive", r = 128, g = 128, b = 0, price = 10000 },
    { label = i18nU('yellow'), r = 255, g = 255, b = 0, price = 10000 },
    { label = i18nU('gold'), r = 255, g = 215, b = 0, price = 10000 },
    { label = i18nU('orange'), r = 255, g = 165, b = 0, price = 10000 },
    { label = i18nU('wheat'), r = 245, g = 222, b = 179, price = 10000 },
    { label = i18nU('red'), r = 255, g = 0, b = 0, price = 10000 },
    { label = i18nU('pink'), r = 255, g = 161, b = 211, price = 10000 },
    { label = i18nU('brightpink'), r = 255, g = 0, b = 255, price = 10000 },
    { label = i18nU('purple'), r = 153, g = 0, b = 153, price = 10000 },
    { label = "Ivory", r = 41, g = 36, b = 33, price = 10000 }
}

CFG.VehicleModNeedsExtra = {
    [ujoaat('omnis')] = {
        [0] = {
            onValue = -1,
            toggleExtra = { 1 },
            needRespawnToApply = true
        }
    }
}

CFG.AntiLockpickPricePercentage = 5

CFG.AntiLockpickUpgrades = {
    {
        label = "Anti-crochetage Niv. 1",
        price = 5000,
    },
    {
        label = "Anti-crochetage Niv. 2",
        price = 15000,
    },
    {
        label = "Anti-crochetage Niv. 3",
        price = 40000,
    }
}

CFG.NeonsRemovalPrice = 4000
CFG.ExtraPrice = 6000

SetSchemaCFG('mechanic', CFG)
