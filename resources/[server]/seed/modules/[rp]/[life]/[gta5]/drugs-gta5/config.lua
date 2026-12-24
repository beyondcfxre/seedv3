--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local FurnitureType = FurnitureType
local MethIngredients = MethIngredients

LabPlantInteriorDeadZonesCoords = {
    {
        vector3(1065.993, -3191.039, -40.872),
        vector3(1064.892, -3191.039, -40.161),
        vector3(1064.973, -3202.136, -40.048),
        vector3(1065.935, -3201.896, -40.135)
    },
    {
        vector3(1059.278, -3208.210, -40.010),
        vector3(1058.997, -3207.381, -40.049),
        vector3(1049.027, -3207.599, -40.161),
        vector3(1049.014, -3208.380, -40.517)
    }
}

SellersNpcs = {}

Plants = {
    weed = {
        model = {
            "sf_prop_sf_weed_01_small_01a",
            "sf_prop_sf_weed_med_01a",
            "sf_prop_sf_weed_lrg_01a",
        },
        duration = DEV and 10 or 30 * 60,
        caring = {
            water = {
                duration = 12 * 60,
                decrease = { 1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0 }
            },
            light = {
                decrease = { 1.0, 0.0 }
            }
        },
        loot = "new_weed_pooch",
        lootBaseAmount = { min = 1, max = 2 },
        lootQualityAmountScaler = 50
    },
    opium = {
        model = {
            "bzzz_plants_poppy_2a",
            "bzzz_plants_poppy_2b",
            "bzzz_plants_poppy_2c",
        },
        duration = DEV and 10 or 45 * 60,
        caring = {
            water = {
                duration = 12 * 60,
                decrease = { 1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0 }
            },
            light = {
                decrease = { 1.0, 0.0 }
            }
        },
        loot = "opium_capsule",
        lootBaseAmount = 1,
        lootQualityAmountScaler = 50
    },
    coca = {
        model = {
            "bzzz_plants_coca_a2",
            "bzzz_plants_coca_b2",
            "bzzz_plants_coca_c2",
        },
        duration = DEV and 10 or 30 * 60,
        caring = {
            water = {
                duration = 12 * 60,
                decrease = { 1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0 }
            },
            light = {
                decrease = { 1.0, 0.0 }
            }
        },
        loot = "coca_leaf",
        lootBaseAmount = 42,
        lootQualityAmountScaler = 7.5
    }
}

SeedPlants = {
    weed_seed = {
        label = i18n("hemp_seed"),
        icon = "weed_seed",
        description = i18n("drugs_item_weed_seed_desc"),
        plant = "weed",
        modifiedName = "modified_seed_weed",
        price = 1200,
        weight = 0.8
    },
    modified_seed_weed = {
        label = i18n("drugs_item_modified_weed_seed"),
        icon = "modified_seed_weed",
        description = i18n("drugs_item_modified_weed_seed_desc"),
        plant = "weed",
        isUnique = true,
        weight = 0.8
    },
    opium_seed = {
        label = i18n("poppy_seed"),
        icon = "opium_seed",
        description = i18n("drugs_item_opium_seed_desc"),
        plant = "opium",
        modifiedName = "modified_seed_opium",
        price = 2000,
        weight = 0.8
    },
    modified_seed_opium = {
        label = i18n("drugs_item_modified_opium_seed"),
        icon = "modified_seed_opium",
        description = i18n("drugs_item_modified_opium_seed_desc"),
        plant = "opium",
        isUnique = true,
        weight = 0.8
    },
    coca_seed = {
        label = i18n("coca_seed"),
        icon = "coca_seed",
        description = i18n("drugs_item_coca_seed_desc"),
        plant = "coca",
        modifiedName = "modified_seed_coca",
        price = 2000,
        weight = 0.8
    },
    modified_seed_coca = {
        label = i18n("drugs_item_modified_coca_seed"),
        icon = "modified_seed_coca",
        description = i18n("drugs_item_modified_coca_seed_desc"),
        plant = "coca",
        isUnique = true,
        weight = 0.8
    }
}

Items = {
    opium_capsule = {
        label = i18n("poppy_capsule"),
        icon = "opium_capsule",
        description = i18n("drugs_item_poppy_capsule_desc")
    },
}

if not CHECK_SERVER(eServerType.HURRICANE) then
    Drugs = {
        {
            id = "weed",
            item = "new_weed_pooch",
            label = i18n("weed_baggie"),
            description = i18n("drugs_item_weed_pouch_desc"),
            icon = "new_weed_pooch",
            weight = 0.5,
            isUnique = false,
            consumption = "joint",
            effect = "speed",
            minNetworkLevel = 1,
            basePrice = 3400,
            minAmount = 1,
            maxAmount = 7,
            xpPerUnit = 42
        },
        {
            id = "opium",
            item = "new_opium_pooch",
            label = i18n("opium_baggie"),
            description = i18n("drugs_item_opium_pouch_desc"),
            icon = "new_opium_pooch",
            weight = 0.5,
            isUnique = false,
            consumption = "pipe",
            effect = "heal",
            minNetworkLevel = 6,
            basePrice = 10500,
            minAmount = 1,
            maxAmount = 4,
            xpPerUnit = 118
        },
        {
            id = "coke",
            item = "new_coke_pooch",
            label = i18n("coke_baggie"),
            description = i18n("drugs_item_coke_pouch_desc"),
            icon = "new_coke_pooch",
            weight = 0.5,
            isUnique = false,
            consumption = "snort",
            effect = "none",
            minNetworkLevel = 16,
            basePrice = 13000,
            minAmount = 1,
            maxAmount = 5,
            xpPerUnit = 192
        },
        {
            id = "meth",
            item = "new_meth_pooch",
            label = i18n("meth_baggie"),
            description = i18n("drugs_item_meth_pouch_desc"),
            icon = "new_meth_pooch",
            weight = 0.5,
            isUnique = false,
            consumption = "pipe",
            effect = "none",
            minNetworkLevel = 11,
            basePrice = 12500,
            minAmount = 1,
            maxAmount = 5,
            xpPerUnit = 132
        }
    }
else
    Drugs = {
        {
            id = "weed",
            item = "new_weed_pooch",
            label = i18n("weed_baggie"),
            description = i18n("drugs_item_weed_pouch_desc"),
            icon = "new_weed_pooch",
            weight = 0.75,
            isUnique = false,
            consumption = "joint",
            effect = "speed",
            minNetworkLevel = 1,
            basePrice = 3400,
            minAmount = 1,
            maxAmount = 7,
            xpPerUnit = 42
        },
        {
            id = "opium",
            item = "new_opium_pooch",
            label = i18n("drugs_item_crack_pouch"),
            description = i18n("drugs_item_crack_pouch_desc"),
            icon = "new_opium_pooch",
            weight = 0.75,
            isUnique = false,
            consumption = "pipe",
            effect = "heal",
            minNetworkLevel = 6,
            basePrice = 10500,
            minAmount = 1,
            maxAmount = 4,
            xpPerUnit = 118
        },
        {
            id = "coke",
            item = "new_coke_pooch",
            label = i18n("coke_baggie"),
            description = i18n("drugs_item_coke_pouch_desc"),
            icon = "new_coke_pooch",
            weight = 0.75,
            isUnique = false,
            consumption = "snort",
            effect = "none",
            minNetworkLevel = 16,
            basePrice = 13000,
            minAmount = 1,
            maxAmount = 5,
            xpPerUnit = 192
        },
        {
            id = "meth",
            item = "new_meth_pooch",
            label = i18n("meth_baggie"),
            description = i18n("drugs_item_meth_pouch_desc"),
            icon = "new_meth_pooch",
            weight = 0.75,
            isUnique = false,
            consumption = "pipe",
            effect = "none",
            minNetworkLevel = 11,
            basePrice = 12500,
            minAmount = 1,
            maxAmount = 5,
            xpPerUnit = 132
        }
    }
end

Furnitures = {
    uv_lamp = {
        label = i18n("uv_lamp"),
        type = FurnitureType.LIGHT,
        radius = 40.0,
        icon = "uv_lamp",
        description = i18n("drugs_item_uv_lamp_desc"),
        model = "xm_prop_base_tripod_lampa",
    },
    coca_packing_bag = {
        label = i18n("packing_bag"),
        type = FurnitureType.COCA_PACKING_BAG,
        icon = "coca_packing_bag",
        description = i18n("drugs_item_packing_bag_desc"),
        model = "bzzz_plants_coca_basket_empty",
        secondaryModel = "bzzz_plants_coca_basket",
        isUnique = true,
    }
}

AdditionalItems = {
    { name = 'solvent', label = i18n('solvent'), weight = 0.3, icon = 'solvent', isUnique = false, description = i18n("drugs_item_solvent_desc") },

    { name = 'coca_leaf', label = i18n('drugs_item_coca_leaf'), weight = CHECK_SERVER_ID("hurricane") and 0.03 or 0.01, icon = 'coca_leaf', isUnique = false, description = i18n("drugs_item_coca_leaf_desc") },
    { name = 'coca_paste', label = i18n('drugs_item_coca_paste'), weight = 0.5, icon = 'coca_paste', isUnique = false, description = i18n("drugs_item_coca_paste_desc") },
    { name = 'sulfuric_acid', label = i18n('drugs_sulfuric_acid'), weight = 0.3, icon = 'sulfuric_acid', isUnique = false, description = i18n("drugs_item_sulfuric_acid_desc") },
    { name = 'ether', label = i18n('ether'), weight = 0.3, icon = 'ether', isUnique = false, description = i18n("drugs_item_ether_desc") },

    { name = 'methylamine', label = i18n('methylamine'), weight = 0.2, icon = 'methylamine', isUnique = false, description = i18n("drugs_item_methylamine_desc") },
    { name = 'red_phosphorus', label = i18n('drugs_red_phosphorus'), weight = 0.2, icon = 'red_phosphorus', isUnique = false, description = i18n("drugs_item_red_phosphorus_desc") }
}

RefreshFragmentsCooldown = 7 * 60 * 60 * 24

PlantGrowthCartelBonus = 10
PlantRenderDistance = 2.0

WateringCooldown = 60

WateringAnimationDuration = 6000
HarvestingAnimationDuration = 5000


DrugFxDuration = 30 * 1000

PlantAnimationDuration = 1000
FurnitureAnimationDuration = 3000

CocaLeafAdditionAnimDuration = DEV and 100 or 200
CocaLeafsTransformAnimDuration = DEV and 5000 or 30 * 1000

CocaLeafLimitPerBag = 50
CocaMaxPlantsPerLab = 5
InitCokeSpotDuration = 4000
AddCokeIngredientDuration = 5000
GetPouchesDuration = 4000
AcidPerBottle = 40
EtherPerBottle = 60
CokeTimeBeforeFinalState = DEV and 1 * 60 * 1000 or 30 * 60 * 1000
EtherDecreasePerInterval = 2
AcidDecreasePerInterval = 4
PouchesRewardPerSpot = CHECK_SERVER_ID("hurricane") and 8 or 5
HighIngredientBonus = 10
MinIngredientForBonus = 90
CokeModelsPerProgress = {
    [0] = `prop_coke_block_half_b`,
    [40] = `bkr_prop_coke_metalbowl_03`,
    [80] = `bkr_prop_coke_fullmetalbowl_02`
}

CokeLabSpots = {
    ['lab_coke'] = {
        { coords = vector3(1089.514, -3196.0, -39.197) },
        { coords = vector3(1089.514, -3195.5, -39.197) },
        { coords = vector3(1090.8, -3196.0, -39.197) },
        { coords = vector3(1090.8, -3195.5, -39.197) },

        { coords = vector3(1092.7, -3196.0, -39.197) },
        { coords = vector3(1092.7, -3195.5, -39.197) },
        { coords = vector3(1093.7, -3196.0, -39.197) },
        { coords = vector3(1093.7, -3195.5, -39.197) },

        { coords = vector3(1095.0, -3196.0, -39.197) },
        { coords = vector3(1095.0, -3195.5, -39.197) },
        { coords = vector3(1096.2, -3196.0, -39.197) },
        { coords = vector3(1096.2, -3195.5, -39.197) },
    }
}

MethLabSpots = {
    ['lab_meth'] = {
        ['large_tank'] = {
            coords = vector4(1005.787, -3200.912, -40.0, 174.573),
            animCoords = vector4(1005.759, -3200.274, -39.519, 180.372),
            particleCoords = vector3(1005.716, -3200.943, -38.210),
            machineCoords = vector4(1003.9, -3201.381, -40.0, 175.833)
        },
        ['fridge'] = {
            coords = vector4(1007.921, -3194.198, -40.0, 1.590),
            traySlots = {
                { coords = vec3(1007.525, -3194.188, -39.743) },
                { coords = vec3(1007.525, -3194.188, -39.603) },
                { coords = vec3(1007.525, -3194.188, -39.473) },
                { coords = vec3(1007.525, -3194.188, -39.343) },
                { coords = vec3(1007.525, -3194.188, -39.203) },
                { coords = vec3(1007.525, -3194.188, -39.073) },
                { coords = vec3(1007.525, -3194.188, -38.943) },
                { coords = vec3(1007.525, -3194.188, -38.803) },
                { coords = vec3(1007.525, -3194.188, -38.673) },
                { coords = vec3(1007.525, -3194.188, -38.543) },
                { coords = vec3(1007.525, -3194.188, -38.403) },
                { coords = vec3(1007.525, -3194.188, -38.273) },
                { coords = vec3(1007.525, -3194.188, -38.143) },

                { coords = vec3(1008.235, -3194.188, -39.743) },
                { coords = vec3(1008.235, -3194.188, -39.603) },
                { coords = vec3(1008.235, -3194.188, -39.473) },
                { coords = vec3(1008.235, -3194.188, -39.343) },
                { coords = vec3(1008.235, -3194.188, -39.203) },
                { coords = vec3(1008.235, -3194.188, -39.073) },
                { coords = vec3(1008.235, -3194.188, -38.943) },
                { coords = vec3(1008.235, -3194.188, -38.803) },
                { coords = vec3(1008.235, -3194.188, -38.673) },
                { coords = vec3(1008.235, -3194.188, -38.543) },
                { coords = vec3(1008.235, -3194.188, -38.403) },
                { coords = vec3(1008.235, -3194.188, -38.273) },
                { coords = vec3(1008.235, -3194.188, -38.143) }
            }
        },
        ['tables'] = {
            {
                coords = vector4(1009.857, -3194.052, -39.197, 180.0),
                trayCoords = vector4(1009.259, -3194.127, -39.197, 180.0),
                bagCoords = vector4(1010.518, -3194.1, -39.193, 70.0),
                bagAnimCoords = vector4(1009.549, -3194.874, -39.993, 358.731)
            },
            {
                coords = vector4(1012.1, -3194.052, -39.197, 180.0),
                trayCoords = vector4(1011.5, -3194.127, -39.197, 180.0),
                bagCoords = vector4(1012.8, -3194.1, -39.193, 70.0),
                bagAnimCoords = vector4(1011.9, -3194.874, -39.993, 358.731)
            },
            {
                coords = vector4(1014.3, -3194.052, -39.197, 180.0),
                trayCoords = vector4(1013.7, -3194.127, -39.197, 180.0),
                bagCoords = vector4(1015.0, -3194.1, -39.193, 70.0),
                bagAnimCoords = vector4(1014.1, -3194.874, -39.993, 358.731)
            },
            {
                coords = vector4(1016.5, -3194.052, -39.197, 180.0),
                trayCoords = vector4(1015.9, -3194.127, -39.197, 180.0),
                bagCoords = vector4(1017.2, -3194.1, -39.193, 70.0),
                bagAnimCoords = vector4(1016.3, -3194.874, -39.993, 358.731)
            }
        }
    }
}

MethNewRecipeInterval = 14 * 24 * 60 * 60

MethIngredientsCapacity = {
    [MethIngredients.METHYLAMINE] = 20,
    [MethIngredients.RED_PHOSPHORUS] = 20,
    [MethIngredients.SOLVENT] = 10
}

MethMinTimeToPickupMixture = DEV and 5000 or 4 * 60 * 1000
MethPerfectSimmeringTimeInterval = { MethMinTimeToPickupMixture, 8 * 60 * 1000 }

MethFridgeTraysLimit = 26
MethFridgeTempLimitInterval = { -10, 10 }
MethMinTimeToPickupTray = DEV and 5000 or 30 * 60 * 1000
MethPerfectFridgeTimeInterval = { MethMinTimeToPickupTray, 50 * 60 * 1000 }

MethNeededSmashesInterval = DEV and { 1, 1 } or { 10, 16 }
MethMinAllowedTimeToSmash = DEV and 1 or 4 * 1000

MethPerfectIngredientsQuantitiesIntervals = {
    [MethIngredients.METHYLAMINE] = { 10.00, 20.00 },
    [MethIngredients.RED_PHOSPHORUS] = { 4.00, 12.00 },
    [MethIngredients.SOLVENT] = { 2.00, 8.00 }
}

MethRecipeScoreWeights = {
    ['ingredients'] = 60.0,
    ['simmeringTime'] = 20.0,
    ['fridgeTime'] = 10.0,
    ['fridgeTemp'] = 10.0
}

MethRecipeScoreTolerances = {
    ['ingredients'] = 2.0,
    ['simmeringTime'] = 5000,
    ['fridgeTime'] = 10000,
    ['fridgeTemp'] = 0.5
}

MethMinPouchesReward = 1
MethMaxPouchesReward = 16
MethPoisoningHealthRemoval = 20

MethMaxSimmeringTimeBeforeExplosion = 12 * 60
MethTimeToReleasePressure = 20
