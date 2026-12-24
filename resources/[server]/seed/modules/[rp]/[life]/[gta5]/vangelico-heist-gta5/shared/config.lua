--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.MinCopsToStart = 12
CFG.NextLaunchDelayMinutes = 6 * 60
CFG.InfluencePoints = 600
CFG.GasDuration = DEV and 5 * 1000 or 10 * 60 * 1000

if CHECK_SERVER_ID("hurricane") then
    CFG.Buyer = {
        coords = {},
        model = `a_m_y_salton_01`
    }
else
    CFG.Buyer = {
        coords = {
            vector4(2695.622, 1664.552, 23.564, 95.0)
        },
        model = `a_m_y_salton_01`
    }
end

CFG.RobbedJewelsPrices = {
    ['robbed_ring'] = 12000,
    ['robbed_watch'] = 54000,
    ['robbed_gold_necklace'] = 90000,
}
CFG.StartPedCoords = vector4(-618.981, -228.508, 37.057, 120.470)

CFG.CabinetsList = {
    {
        coords = vector3(-623.104, -229.935, 37.957),
        smashType = 'case_e',
        scene = {
            coords = vector3(-622.505, -230.760, 37.0946),
            rotation = vector3(0.0, 0.0, 36.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_02a',
            coords = vector3(-623.104, -229.935, 38.207),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_small_cab_base_02',
            coords = vector3(-623.104, -229.993, 37.934),
            heading = 36.0
        }
    },
    {
        coords = vector3(-621.613, -231.988, 37.957),
        smashType = 'case_e',
        scene = {
            coords = vector3(-622.212, -231.163, 37.0946),
            rotation = vector3(0.0, 0.0, -144.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_02a',
            coords = vector3(-621.613, -231.988, 38.207),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_small_cab_base_01',
            coords = vector3(-621.670, -231.972, 37.934),
            heading = 36.0
        }
    },
    {
        coords = vector3(-625.149, -234.557, 37.957),
        smashType = 'case_e',
        scene = {
            coords = vector3(-625.749, -233.732, 37.0946),
            rotation = vector3(0.0, 0.0, -144.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_02a',
            coords = vector3(-625.149, -234.557, 38.207),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_small_cab_base_01',
            coords = vector3(-625.199, -234.537, 37.934),
            heading = 36.0
        }
    },
    {
        coords = vector3(-626.641, -232.505, 37.957),
        smashType = 'case_e',
        scene = {
            coords = vector3(-626.041, -233.330, 37.0946),
            rotation = vector3(0.0, 0.0, 36.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_02a',
            coords = vector3(-626.641, -232.505, 38.207),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_small_cab_base_02',
            coords = vector3(-626.636, -232.559, 37.934),
            heading = 36.0
        }
    },
    {
        coords = vector3(-625.122, -228.194, 38.001),
        smashType = 'tray_a',
        scene = {
            coords = vector3(-624.522, -229.019, 37.0946),
            rotation = vector3(0.0, 0.0, 36.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-625.122, -228.194, 38.251),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_03',
            coords = vector3(-625.083, -228.232, 37.981),
            heading = 36.0
        }
    },
    {
        coords = vector3(-627.620, -230.009, 38.001),
        smashType = 'necklace',
        scene = {
            coords = vector3(-627.020, -230.834, 37.0946),
            rotation = vector3(0.0, 0.0, 36.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-627.620, -230.009, 38.251),
            heading = 36.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_01',
            coords = vector3(-627.529, -230.016, 37.981),
            heading = 36.0
        }
    },
    {
        coords = vector3(-629.889, -229.573, 38.001),
        smashType = 'tray_b',
        scene = {
            coords = vector3(-629.064, -228.974, 37.0946),
            rotation = vector3(0.0, 0.0, 126.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-629.889, -229.573, 38.251),
            heading = 126.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_02',
            coords = vector3(-629.954, -229.601, 37.990),
            heading = 36.0
        }
    },
    {
        coords = vector3(-624.794, -225.871, 38.001),
        smashType = 'tray_b',
        scene = {
            coords = vector3(-625.620, -226.471, 37.0946),
            rotation = vector3(0.0, 0.0, -54.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-624.794, -225.871, 38.251),
            heading = 126.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_04',
            coords = vector3(-624.758, -225.825, 37.990),
            heading = 36.0
        }
    },
    {
        coords = vector3(-623.069, -236.272, 38.001),
        smashType = 'tray_a',
        scene = {
            coords = vector3(-623.669, -235.446, 37.0946),
            rotation = vector3(0.0, 0.0, -144.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-623.069, -236.272, 38.251),
            heading = -144.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_03',
            coords = vector3(-623.107, -236.215, 37.981),
            heading = -144.0
        }
    },
    {
        coords = vector3(-620.571, -234.457, 38.001),
        smashType = 'necklace',
        scene = {
            coords = vector3(-621.171, -233.632, 37.0946),
            rotation = vector3(0.0, 0.0, -144.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-620.571, -234.457, 38.251),
            heading = -144.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_01',
            coords = vector3(-620.644, -234.418, 37.981),
            heading = -144.0
        }
    },
    {
        coords = vector3(-618.299, -234.891, 38.001),
        smashType = 'tray_b',
        scene = {
            coords = vector3(-619.125, -235.490, 37.0946),
            rotation = vector3(0.0, 0.0, -54.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-618.299, -234.891, 38.251),
            heading = -54.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_02',
            coords = vector3(-618.221, -234.856, 37.990),
            heading = -144.0
        }
    },
    {
        coords = vector3(-623.396, -238.594, 38.001),
        smashType = 'tray_b',
        scene = {
            coords = vector3(-622.571, -237.994, 37.0946),
            rotation = vector3(0.0, 0.0, 126.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_01a',
            coords = vector3(-623.396, -238.594, 38.251),
            heading = -54.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_04',
            coords = vector3(-623.417, -238.632, 37.990),
            heading = -144.0
        }
    },
    {
        coords = vector3(-620.543, -227.846, 37.953),
        smashType = 'necklace',
        scene = {
            coords = vector3(-621.368, -228.446, 37.0946),
            rotation = vector3(0.0, 0.0, -54.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_03a',
            coords = vector3(-620.543, -227.846, 38.203),
            heading = 126.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_01',
            coords = vector3(-620.642, -227.932, 37.950),
            heading = -54.0
        }
    },
    {
        coords = vector3(-618.801, -230.243, 37.953),
        smashType = 'tray_a',
        scene = {
            coords = vector3(-619.627, -230.843, 37.0946),
            rotation = vector3(0.0, 0.0, -54.0)
        },
        glass = {
            model = 'fm_jewelry_glass_base_03a',
            coords = vector3(-618.801, -230.243, 38.203),
            heading = 126.0
        },
        jewels = {
            model = 'fm_jewelry_cab_base_03',
            coords = vector3(-618.921, -230.296, 37.950),
            heading = -54.0
        }
    }
}

Modules.Get('vangelico-heist-gta5'):CFG(CFG)
