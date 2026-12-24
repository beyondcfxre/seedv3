--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

local MaterialTypes = MaterialTypes
local RecipesTypes = RecipesTypes

CFG.FridgeMaxWeight = 400.0
CFG.OfflineShopMaxWeight = 400.0

CFG.CupFillingDuration = 15 * 1000
CFG.SteakCookingDuration = DEV and 5 * 1000 or 20 * 1000

CFG.Presets = {
    ['burger'] = {
        label = 'Burger',
        recipes = {
            ['cs_ecola'] = {
                type = RecipesTypes.DRINK,
                name = 'eCola',
                neededItems = {
                    { name = 'cola', amount = 1 }
                }
            },
            ['cs_sprunk'] = {
                type = RecipesTypes.DRINK,
                name = 'Sprunk',
                neededItems = {
                    { name = 'sprunk_mix', amount = 1 }
                }
            }
        }
    }
}

CFG.MappingsData = {
    ['burger_shot'] = {
        preset = 'burger',
        centerCoords = vector3(1243.622, -359.559, 68.208),
        drinkMachineCoords = vector4(1244.551, -353.703, 68.207, 162.491),
        trashCoords = vector4(1246.424, -352.633, 68.0, 325.808),
        cupCoords = {
            vec3(1245.110, -353.340, 69.434),
            vec3(1244.922, -353.302, 69.434),
            vec3(1244.778, -353.246, 69.434),
            vec3(1244.607, -353.225, 69.434),
            vec3(1244.423, -353.175, 69.434)
        },
        steakZone = vector4(1253.748, -355.225, 69.085, 255.0),
        fryerZone = vector4(1254.297, -352.200, 68.012, 74.233)
    },
    ['burger_shot_sandy'] = {
        preset = 'burger',
        centerCoords = vector3(1584.275, 3750.695, 33.431),
        drinkMachineCoords = vector4(1589.246, 3755.471, 33.826, 126.595),
        trashCoords = vector4(1591.033, 3754.997, 33.117, 107.634),
        cupCoords = {
            vec3(1589.160645, 3755.696777, 34.602417),
            vec3(1589.274658, 3755.554932, 34.602417),
            vec3(1589.351562, 3755.397217, 34.602417),
            vec3(1589.468872, 3755.301025, 34.602417),
            vec3(1589.536743, 3755.122803, 34.602417)
        },
        steakZone = vector4(1595.1, 3748.2, 34.3, 217.417),
        fryerZone = vector4(1597.573, 3749.993, 33.168, 34.881)
    }
}

CFG.BurgerElements = {
    { item = 'cs_cheese', model = `bzzz_prop_fastfood_cheese_a`, offsetFromPreviousObject = 0.01 },
    { model = `bzzz_prop_fastfood_meat_a`, label = 'Steak cuit', offsetFromPreviousObject = 0.005, neededMaterialType = MaterialTypes.COOKED_STEAK },
    { item = 'cs_salad', model = `bzzz_prop_fastfood_salad_a`, offsetFromPreviousObject = 0.01 },
    { item = 'cs_tomato', model = `bzzz_restaurant_material_tomato`, offsetFromPreviousObject = 0.005 },
    { item = 'cs_bread', model = `bzzz_prop_fastfood_bun_a`, offsetFromPreviousObject = 0.005 },
}

CFG.FriesCookingDuration = DEV and 2000 or 20000
CFG.MaxFriesPouringDuration = 15000
CFG.TrayEatingDuration = DEV and 5 * 1000 or 30 * 1000

CFG.StatusPerProducts = {
    [MaterialTypes.FILLED_CUP] = { type = 'thirst', amount = 50 },
    [MaterialTypes.BURGER] = { type = 'hunger', amount = 50 },
    [MaterialTypes.COOKED_FRIES] = { type = 'hunger', amount = 50 }
}

CFG.SaleableItemsDefaultPrices = {
    ['cs_fries'] = 300,
    ['cs_burger'] = 600,
    ['cs_ecola'] = 200,
    ['cs_sprunk'] = 200,
}

CFG.PricesUpdateCooldown = 30 * 1000
CFG.PosterUpdateCooldown = 30 * 1000
CFG.PostersCountLimit = DEV and 5 or 1
CFG.TakeAwayBagMaxWeight = 2.0
CFG.OfflineShopObjectModel = `prop_vend_snak_01`

SetSchemaCFG('restaurant', CFG)