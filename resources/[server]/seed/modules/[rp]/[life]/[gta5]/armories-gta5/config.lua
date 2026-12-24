--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ShopBrands <const> = ShopBrands

local CFG <const> = {}

CFG.PlayerRankFor = {
    parachute = { buy = "mvp", custom = "elite" },
}

CFG.WeaponLicenseRequiredFor = {
    customization = false,
    repair = false
}

CFG.Repair = {
    priceMultiplier = 0.25,
    minPrice = 100
}

CFG.RepairOptions = {
    enabled = true,
    soldWeaponsOnly = true,
    unlistedFullPrice = 2500
}

CFG.Parachute = {
    item = { name = "gadget_parachute", price = 150000 },
    default = {
        bagTint = 0,
        sailTint = 14,
        smokeRgb = nil
    }
}

CFG.TintGroupsPrices = {
    ["default"] = { multiplier = 20.0, minPrice = 100000 },
    ["mk2_camo"] = { multiplier = 20.0, minPrice = 1000000 },
    ["firework"] = { multiplier = 20.0, minPrice = 400000 },
    ["raycarbine"] = { multiplier = 20.0, minPrice = 400000 },
    ["raypistol"] = { multiplier = 20.0, minPrice = 400000 },
    ["parachute_sail"] = { multiplier = 40.0, minPrice = 400000 },
    ["parachute_bag"] = { multiplier = 20.0, minPrice = 400000 },
}

CFG.ShopBrandsInfo = {
    [ShopBrands.AMMUNATION] = {
        blip = { sprite = 110, name = i18n('gun_shop') },
        sellerNpcModels = { `s_m_m_ammucountry` }
    },
    [ShopBrands.POLICE] = {
        sellerNpcModels = { `s_m_y_cop_01` }
    },
    [ShopBrands.BLACKMARKET] = {
        sellerNpcModels = { `s_m_m_ammucountry` }
    },
    [ShopBrands.AMMO_BLACKMARKET] = {
        sellerNpcModels = { `csb_mweather` }
    },
    [ShopBrands.CAYO_PERICO] = {
        blip = { sprite = 110, name = i18n('gun_shop') },
        sellerNpcModels = { `s_m_m_ammucountry` }
    },
    [ShopBrands.CAYO_PERICO_POLICE] = {
        sellerNpcModels = { `s_m_m_ammucountry` }
    },
}

if CHECK_SERVER_ID("unity_london_wl") then
    CFG.Categories = {
        {
            label = i18n("armories_cat_melee"),
            isWeaponCategory = true,
            licenseRequired = false,
            items = {
                { name = "weapon_nightstick", price = 2500, fov = 10.0, brands = { ShopBrands.POLICE }  },
            }
        },
        {
            label = i18n("pistols"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_combatpistol", price = 2000, fov = 10.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_stungun_mp", price = 500, fov = 10.0, brands = { ShopBrands.POLICE }  },
                { name = "weapon_pistolxm3", price = 4000, fov = 10.0, brands = { ShopBrands.POLICE } },
            }
        },
        {
            label = i18n("shotguns"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_pumpshotgun", price = 10000, fov = 15.0, brands = { ShopBrands.POLICE } },
            }
        },
        {
            label = i18n("armories_cat_smgs"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_assaultsmg", price = 5000, fov = 15.0, brands = { ShopBrands.POLICE } },
            }
        },
        {
            label = i18n("assault_rifles"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_tacticalrifle", price = 10000, fov = 15.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_specialcarbine", price = 20000, fov = 15.0, brands = { ShopBrands.POLICE } },
            }
        },
        {
            label = i18n("others"),
            isWeaponCategory = true,
            licenseRequired = false,
            items = {
                { name = "weapon_flashlight", price = 200, fov = 10.0 },
                { name = "weapon_bzgas", price = 1000, fov = 10.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_smokegrenade", price = 1000, fov = 10.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_flaregun", price = 500, fov = 10.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_flare", price = 200, fov = 10.0, brands = { ShopBrands.POLICE } },
            }
        },
    }
else
    CFG.Categories = {
        {
            label = i18n("armories_cat_melee"),
            isWeaponCategory = true,
            licenseRequired = false,
            items = {
                { name = "weapon_knife", price = 15000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_dagger", price = 20000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_knuckle", price = 5000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_bat", price = 5000, fov = 10.0, brands = { ShopBrands.AMMUNATION } },
                { name = "weapon_switchblade", price = 20000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_stone_hatchet", price = 20000, fov = 15.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_battleaxe", price = 25000, fov = 15.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_hatchet", price = 15000, fov = 15.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_dagger", price = 25000, fov = 10.0, brands = { ShopBrands.CAYO_PERICO } },
                { name = "weapon_machete", price = 30000, fov = 15.0, brands = { ShopBrands.CAYO_PERICO } },

                { name = "weapon_nightstick", price = 10000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE }  },
            }
        },
        {
            label = i18n("pistols"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_pistol", price = 350000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_pistol50", price = 500000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_revolver", price = 700000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_snspistol", price = 250000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_heavypistol", price = 650000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_vintagepistol", price = 375000, fov = 10.0, brands = { ShopBrands.AMMUNATION, ShopBrands.CAYO_PERICO } },
                { name = "weapon_pistol", price = 280000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_vintagepistol", price = 300000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_snspistol", price = 200000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_pistol50", price = 400000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_heavypistol", price = 520000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_revolver", price = 560000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_snspistol_mk2", price = 500000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_pistol_mk2", price = 700000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_gadgetpistol", price = 1000000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_marksmanpistol", price = 500000, fov = 10.0, brands = { ShopBrands.BLACKMARKET } },

                { name = "weapon_pistolxm3", price = 140000, fov = 10.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_stungun_mp", price = 20000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "weapon_combatpistol", price = 140000, fov = 10.0, brands = { ShopBrands.CAYO_PERICO_POLICE } },
            }
        },
        {
            label = i18n("shotguns"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_sawnoffshotgun", price = 1600000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_dbshotgun", price = 20000000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },

                { name = "weapon_pumpshotgun", price = 270000, fov = 15.0, brands = { ShopBrands.POLICE } },
            }
        },
        {
            label = i18n("armories_cat_hunting_rifles"),
            isWeaponCategory = true,
            licenseRequired = false,
            items = {
                { name = "weapon_musket", price = 400000, fov = 15.0, brands = { ShopBrands.AMMUNATION } },
            }
        },
        {
            label = i18n("armories_cat_smgs"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_machinepistol", price = 1295000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_minismg", price = 1850000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_microsmg", price = 2100000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_smg", price = 3200000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },

                { name = "weapon_combatpdw", price = 250000, fov = 15.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_assaultsmg", price = 250000, fov = 15.0, brands = { ShopBrands.CAYO_PERICO_POLICE } },
            }
        },
        {
            label = i18n("assault_rifles"),
            isWeaponCategory = true,
            licenseRequired = true,
            items = {
                { name = "weapon_gusenberg", price = 3350000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_compactrifle", price = 5000000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_militaryrifle", price = 8000000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },
                { name = "weapon_assaultrifle", price = 50000000, fov = 15.0, brands = { ShopBrands.BLACKMARKET } },

                { name = "weapon_heavyrifle", price = 600000, fov = 15.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_tacticalrifle", price = 300000, fov = 15.0, brands = { ShopBrands.POLICE } },
                { name = "weapon_bullpuprifle", price = 600000, fov = 15.0, brands = { ShopBrands.CAYO_PERICO_POLICE } },
            }
        },
        {
            label = i18n("layouts.words.objects"),
            isWeaponCategory = false,
            licenseRequired = false,
            items = {
                { name = "harrow", label = i18n("spike_strip"), price = 15000, brands = { ShopBrands.POLICE } },
                { name = "police_radar", label = i18n("mobile_radar"), price = 120000, brands = { ShopBrands.POLICE } },
                { name = "signal_jammer", label = i18nU("jammer"), price = 150000, brands = { ShopBrands.POLICE } },
                { name = "binoculars", label = i18n("binoculars"), price = 16000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "police_megaphone", label = i18n("megaphone"), price = 20000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "police_cuffs", label = i18n("handcuffs"), price = 10000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "police_cuffs_key", label = i18n("handcuff_keys"), price = 5000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "gps_tracker", label = i18n("gps_tracker"), price = 45000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "armor_plate", label = i18n("armor_plate"), price = 8000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "police_ram", label = i18n("ram"), price = 25000, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
            }
        },
        {
            label = i18n("others"),
            isWeaponCategory = true,
            licenseRequired = false,
            items = {
                { name = "weapon_flashlight", price = 1000, fov = 10.0, brands = {
                    ShopBrands.AMMUNATION,
                    ShopBrands.CAYO_PERICO,
                    ShopBrands.CAYO_PERICO_POLICE,
                    ShopBrands.POLICE,
                    ShopBrands.BLACKMARKET
                } },
                { name = "weapon_bzgas", price = 15000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "weapon_smokegrenade", price = 15000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "weapon_flaregun", price = 30000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
                { name = "weapon_flare", price = 10000, fov = 10.0, brands = { ShopBrands.POLICE, ShopBrands.CAYO_PERICO_POLICE } },
            }
        },
    }

    if CHECK_SERVER_ID("unity_legacy") then
        table.insert(CFG.Categories, {
            label = i18n("ammunition"),
            isWeaponCategory = false,
            isAmmoCategory = true,
            licenseRequired = false,
            items = {
                { name = "pistol_clip", price = 6400, fov = 10.0, brands = { ShopBrands.AMMO_BLACKMARKET }  },
                { name = "smg_clip", price = 16000, fov = 10.0, brands = { ShopBrands.AMMO_BLACKMARKET }  },
                { name = "shotgun_clip", price = 8000, fov = 10.0, brands = { ShopBrands.AMMO_BLACKMARKET }  },
                { name = "mg_clip", price = 12000, fov = 10.0, brands = { ShopBrands.AMMO_BLACKMARKET }  },
                { name = "rifle_clip", price = 18000, fov = 10.0, brands = { ShopBrands.AMMO_BLACKMARKET }  }
            }
        })
    end
end

CFG.ClipsSelling = {
    ['pistol_clip'] = { price = 2400 },
    ['smg_clip'] = { price = 3200 },
    ['rifle_clip'] = { price = 4100 },
    ['mg_clip'] = { price = 4900 },
    ['shotgun_clip'] = { price = 3600 },
    ['sniper_clip'] = { price = 6800 },
    ['flaregun_clip'] = { price = 800 }
}

CFG.ComponentsTypesPrices = {
    ['clip'] = 80000,
    ['suppressor'] = 140000,
    ['grip'] = 60000,
    ['scope'] = 30000,
    ['flash'] = 110000,
    ['flashlight'] = 110000,
    ['barrel'] = 30000,
    ['engraved'] = 130000,
    ['camo'] = 25000
}

CFG.ComponentsPrices = {
    ['component_assaultrifle_varmod_luxe'] = 1000000
}

CFG.BlockedComponentsByBrand = {
    [ShopBrands.POLICE] = {
        ["component_heavyrifle_camo1"] = true
    },
    [ShopBrands.CAYO_PERICO_POLICE] = {
        ["component_heavyrifle_camo1"] = true
    }
}

if MAP == 'gta5' then
    CFG.ShopSpots = {}

    local disabledShopSpots = CHECK_SERVER_ID("hurricane") or CHECK_SERVER_ID("hurricane")

    if not disabledShopSpots then
        if HAS_ASSET('cfx-gabz-ammunation') then
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-663.386, -940.708, 20.829),
                npcCoords = vec4(-659.186, -939.212, 20.829, 94.086),
                gunPreviewCoords = vec3(-658.158, -937.423, 20.829),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(813.149, -2151.435, 28.619),
                npcCoords = vec4(814.283, -2155.391, 28.619, 0.594),
                gunPreviewCoords = vec3(815.220, -2156.253, 28.619),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(1697.137, 3754.094, 33.705),
                npcCoords = vec4(1697.683, 3757.698, 33.705, 139.702),
                gunPreviewCoords = vec3(1696.918, 3759.652, 33.705),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-327.239, 6078.076, 30.455),
                npcCoords = vec4(-326.325, 6081.460, 30.455, 139.695),
                gunPreviewCoords = vec3(-326.901, 6083.261, 30.455),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(247.063, -46.141, 68.941),
                npcCoords = vec4(247.287, -51.464, 68.941, 341.541),
                gunPreviewCoords = vec3(248.519, -52.997, 68.941),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(17.892, -1110.596, 28.797),
                npcCoords = vec4(17.723, -1107.485, 28.797, 160.227),
                gunPreviewCoords = vec3(16.407, -1107.963, 29.056),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(2569.781, 300.754, 107.735),
                npcCoords = vec4(2564.781, 298.447, 107.735, 273.183),
                gunPreviewCoords = vec3(2563.635, 296.564, 107.735),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-1114.668, 2692.616, 17.554),
                npcCoords = vec4(-1112.795, 2697.575, 17.554, 133.196),
                gunPreviewCoords = vec3(-1113.269, 2699.764, 17.779),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(844.155, -1027.482, 27.195),
                npcCoords = vec4(841.017, -1029.245, 27.195, 274.119),
                gunPreviewCoords = vec3(840.364, -1030.852, 27.195),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-1310.625, -391.217, 35.696),
                npcCoords = vec4(-1310.419, -394.462, 35.696, 349.411),
                gunPreviewCoords = vec3(-1309.005, -395.471, 35.696),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
        else
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-663.386, -940.708, 20.829),
                npcCoords = vec4(-659.842, -936.518, 20.829, 149.642),
                gunPreviewCoords = vec3(-662.849, -933.163, 20.829),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(1697.137, 3754.094, 33.705),
                npcCoords = vec4(1695.982, 3760.674, 33.705, 200.396),
                gunPreviewCoords = vec3(1691.563, 3760.730, 33.705),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-327.239, 6078.076, 30.455),
                npcCoords = vec4(-327.786, 6084.554, 30.455, 175.371),
                gunPreviewCoords = vec3(-332.101, 6085.208, 30.455),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(247.063, -46.141, 68.941),
                npcCoords = vec4(250.330, -51.694, 68.941, 49.553),
                gunPreviewCoords = vec3(254.756, -49.711, 68.941),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(17.892, -1110.596, 28.797),
                npcCoords = vec4(23.975, -1107.785, 28.794, 91.009),
                gunPreviewCoords = vec3(22.678, -1105.006, 28.794),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(2569.781, 300.754, 107.735),
                npcCoords = vec4(2565.460, 295.642, 107.735, 328.408),
                gunPreviewCoords = vec3(2568.886, 292.128, 107.735),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-1114.668, 2692.616, 17.554),
                npcCoords = vec4(-1115.314, 2699.021, 17.554, 178.772),
                gunPreviewCoords = vec3(-1119.373, 2700.198, 17.554),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(844.155, -1027.482, 27.195),
                npcCoords = vec4(840.192, -1032.141, 27.195, 328.009),
                gunPreviewCoords = vec3(842.288, -1035.887, 27.195),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-1310.625, -391.217, 35.696),
                npcCoords = vec4(-1307.674, -396.087, 35.696, 34.266),
                gunPreviewCoords = vec3(-1303.386, -394.123, 35.696),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
        end

        if HAS_ASSET('amb-roxwood-map') then
            table.insert(CFG.ShopSpots, {
                brand = ShopBrands.AMMUNATION,
                coords = vec3(-1801.04, 8374.53, 35.2),
                npcCoords = vec4(-1801.31, 8376.25, 35.2, -9.58),
                gunPreviewCoords = vec3(-1797.89, 8374.53, 35.2),
                canSellParachutes = true,
                exclusiveParachutes = false
            })
        end
    end

    CFG.TrainingRanges = {
        {
            instructorCoords = vec4(18.319, -1100.762, 28.797, 64.167),
            targetsHeading = 156.888,
            possibleTargets = {
                vec3(19.741, -1093.126, 28.797),
                vec3(15.571, -1091.478, 28.797),
                vec3(11.835, -1089.963, 28.797),
                vec3(20.619, -1089.243, 28.796),
                vec3(16.954, -1087.548, 28.797),
                vec3(13.147, -1086.453, 28.797),
                vec3(22.150, -1085.213, 28.797),
                vec3(18.501, -1083.666, 28.797),
                vec3(15.082, -1081.822, 28.797),
                vec3(23.806, -1080.505, 28.797),
                vec3(20.413, -1078.732, 28.797),
                vec3(16.442, -1077.306, 28.797),
                vec3(25.219, -1076.525, 28.797),
                vec3(21.608, -1075.060, 28.797),
                vec3(17.801, -1073.782, 28.797)
            }
        },
        {
            instructorCoords = vec4(815.917, -2162.028, 28.619, 268.072),
            targetsHeading = 354.647,
            possibleTargets = {
                vec3(817.524, -2169.009, 28.619),
                vec3(821.603, -2169.521, 28.619),
                vec3(825.746, -2168.951, 28.619),
                vec3(817.695, -2173.736, 28.618),
                vec3(821.631, -2174.081, 28.619),
                vec3(825.677, -2173.104, 28.619),
                vec3(817.674, -2177.919, 28.619),
                vec3(821.592, -2178.134, 28.619),
                vec3(825.664, -2178.214, 28.619),
                vec3(817.673, -2182.786, 28.619),
                vec3(821.440, -2183.249, 28.619),
                vec3(825.469, -2182.884, 28.619),
                vec3(817.685, -2187.165, 28.619),
                vec3(821.472, -2187.030, 28.619),
                vec3(825.620, -2187.033, 28.619)
            }
        }
    }
elseif MAP == 'london' then
    CFG.ShopSpots = {}
    CFG.TrainingRanges = {}
end

Modules.Get("armories-gta5"):CFG(CFG)
