--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.MinCopsToStart = 9
CFG.NextLaunchDelayMinutes = 3 * 60
CFG.InfluencePoints = 300

local REWARD_MTP = 1

if CHECK_SERVER_ID("hurricane") then
    REWARD_MTP = 8
elseif CHECK_SERVER_ID("hurricane") then
    REWARD_MTP = 8
end

if MAP == 'gta5' then
    CFG.BankHeists = {
        {
            startPedCoords = vector4(317.245, -278.580, 53.165, 75.378),
            cardCoords = vector3(311.161, -284.368, 53.165),
            grabCoords = vector3(312.906, -288.363, 53.143),
            cashCoords = vector4(312.830, -287.575, 53.988, 340.0),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(312.055, -282.620, 53.345)
            },
            reward = { min = 200000, max = 240000 }
        },
        {
            startPedCoords = vector4(152.952, -1040.467, 28.368, 68.770),
            cardCoords = vector3(146.658, -1045.967, 28.368),
            grabCoords = vector3(148.446, -1050.108, 28.346),
            cashCoords = vector4(148.567, -1049.288, 29.191, 341.145),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(147.303, -1045.163, 28.368)
            },
            reward = { min = 240000, max = 280000 }
        },
        {
            startPedCoords = vector4(-2963.796, 485.733, 14.697, 180.272),
            cardCoords = vector3(-2956.538, 481.616, 14.697),
            grabCoords = vector3(-2953.442, 484.321, 14.675),
            cashCoords = vector4(-2954.036, 484.358, 15.523, 87.542),
            door = {
                model = `hei_prop_heist_sec_door`,
                coords = vector3(-2957.631, 481.949, 14.697)
            },
            reward = { min = 240000, max = 280000 }
        },
        {
            startPedCoords = vector4(-1210.951, -328.242, 36.781, 126.906),
            cardCoords = vector3(-1210.953, -336.689, 36.781),
            grabCoords = vector3(-1206.885, -338.060, 36.759),
            cashCoords = vector4(-1207.309, -337.551, 37.607, 26.864),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(-1211.134, -335.726, 36.781)
            },
            reward = { min = 200000, max = 240000 }
        },
        {
            startPedCoords = vector4(-348.044, -49.598, 48.037, 74.301),
            cardCoords = vector3(-354.127, -55.171, 48.037),
            grabCoords = vector3(-352.116, -59.131, 48.015),
            cashCoords = vector4(-352.035, -58.484, 48.863, 340.860),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(-353.293, -54.092, 48.037)
            },
            reward = { min = 200000, max = 240000 }
        },
        {
            startPedCoords = vector4(-473.052, 7438.307, 7.307, 5.481),
            cardCoords = vector3(-486.276, 7428.029, 4.273),
            grabCoords = vector3(-489.054, 7426.913, 4.273),
            cashCoords = vector4(-488.265, 7426.856, 5.243, 283.531),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(-487.55, 7427.54, 5.37)
            },
            reward = { min = 160000, max = 240000 }
        },
        {
            startPedCoords = vector4(1729.882, 3633.613, 34.454, 310.401),
            cardCoords = vector3(1728.227, 3631.652, 34.454),
            grabCoords = vector3(1725.330, 3626.177, 34.454),
            cashCoords = vector4(1725.932, 3626.300, 35.333, 301.164),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(1728.06, 3626.97, 35.78)
            },
            reward = { min = 200000, max = 240000 }
        }
    }

    if HAS_ASSET('kiiya_r68_bank_p') then
        table.insert(CFG.BankHeists, {
            startPedCoords = vector4(980.149, 2654.305, 38.719, 270.224),
            cardCoords = vector3(968.744, 2646.708, 38.719),
            grabCoords = vector3(964.314, 2649.555, 38.719),
            cashCoords = vector4(964.290, 2650.240, 39.563, 0.000),
            door = {
                model = `v_ilev_cbankvaulgate02`,
                coords = vector3(963.81, 2646.98, 40.04)
            },
            reward = { min = 210000, max = 290000 }
        })
    else
        table.insert(CFG.BankHeists, {
            startPedCoords = vector4(1172.386, 2705.595, 37.088, 278.357),
            cardCoords = vector3(1172.386, 2705.595, 37.088),
            grabCoords = vector3(1173.301, 2715.956, 37.066),
            cashCoords = vector4(1173.356, 2715.271, 37.914, 180.000),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(1175.895, 2711.451, 37.088)
            },
            reward = { min = 210000, max = 290000 }
        })
    end

    if HAS_ASSET('soloty-long-beach') then
        table.insert(CFG.BankHeists, {
            startPedCoords = vector4(-1255.956, -1129.523, 5.431, 111.838),
            cardCoords = vector3(-1257.194, -1127.234, 5.432),
            grabCoords = vector3(-1253.916, -1121.888, 5.411),
            cashCoords = vector4(-1253.159, -1121.720, 6.252, 288.604),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(-1254.91, -1125.19, 6.72)
            },
            reward = { min = 110000, max = 190000 }
        })
    end

    if HAS_ASSET('amb-roxwood-map2') then
        table.insert(CFG.BankHeists, {
            startPedCoords = vector4(-2825.542, 6219.869, 8.772, 26.277),
            cardCoords = vector3(-2841.171, 6226.729, 2.373),
            grabCoords = vector3(-2843.943, 6210.826, 2.180),
            cashCoords = vector4(-2843.628, 6209.951, 3.126, 227.065),
            door = {
                model = `v_ilev_bk_vauldoor`,
                coords = vector3(-2840.89, 6224.91, 3.89013)
            },
            reward = { min = 150000, max = 190000 }
        })
    end

elseif MAP == 'london' then
    CFG.BankHeists = {
        {
            startPedCoords = vector4(1057.97, 1110.16, 4.44, -135.13),
            cardCoords = vector3(1057.97, 1110.16, 4.44),
            grabCoords = vector3(1070.38, 1105.24, 5.42),
            cashCoords = vector4(1069.37, 1105.60, 5.265, 40.0),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(1065.03, 1107.36, 5.57)
            },
            reward = { min = 140000, max = 220000 }
        },
        {
            startPedCoords = vector4(-989.56, -26.42, 5.89, 92.12),
            cardCoords = vector3(-989.56, -26.42, 5.89),
            grabCoords = vector3(-1001.28, -32.58, 6.87),
            cashCoords = vector4(-1000.49, -32.09, 6.73, 110.0),
            door = {
                model = `v_ilev_gb_vauldr`,
                coords = vector3(-996.32, -29.92, 7.02)
            },
            reward = { min = 140000, max = 220000 }
        }
    }
end

CFG.VaultOpeningDelay = DEV and 10 or 8 * 60

for i = 1, #CFG.BankHeists do
    local heist = CFG.BankHeists[i]
    heist.reward.min = heist.reward.min * REWARD_MTP
    heist.reward.max = heist.reward.max * REWARD_MTP
end

Modules.Get('bank-heists-gta5'):CFG(CFG)