--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DefaultHairPrice = not MATCH_PROJECT('rp:ninja') and 1000 or 1800

CFG.HairOverlayPrice = 300
CFG.BeardTypePrice = 150
CFG.BeardSizePrice = 75
CFG.EyebrowsTypePrice = not MATCH_PROJECT('rp:ninja') and 80 or 300
CFG.EyebrowsSizePrice = 50
CFG.ColourPrice = 100

CFG.Shops = {}

local function addShop(shop)
    table.insert(CFG.Shops, shop)
end

if MAP == 'gta5' then
    if CHECK_SERVER_ID("hurricane") then
        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1699.392, 2575.152, 45.908), noBlip = true })
        end
    elseif CHECK_SERVER_ID("hurricane") then
        addShop({ coords = vec3(-814.308, -183.823, 37.468) })
        addShop({ coords = vec3(-1282.604, -1116.757, 6.890) })
        addShop({ coords = vec3(1212.840, -472.921, 66.108) })
        addShop({ coords = vec3(-32.885, -152.319, 56.976) })
        addShop({ coords = vec3(-278.077, 6228.463, 31.595) })

        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1699.392, 2575.152, 45.908), noBlip = true })
        end

        if HAS_ASSET('hc_agea59_cayo_perico_village_1') then
            addShop({ coords = vec3(5149.675, -5133.802, 2.427) })
        end

        if HAS_ASSET('FavelasGM') then
            addShop({ coords = vec3(2575.088, 3910.027, 66.302) })
        end
    elseif CHECK_SERVER_ID("unity_legacy") then
        addShop({ coords = vec3(1931.513, 3729.671, 32.744) })
        addShop({ coords = vec3(1212.840, -472.921, 66.108) })
        addShop({ coords = vec3(-32.885, -152.319, 56.976) })
        addShop({ coords = vec3(-278.077, 6228.463, 31.595) })

        if not HAS_ASSET('hc_soloty-crenshaw-v2') then
            addShop({ coords = vec3(136.826, -1708.373, 29.191) })
        end

        if HAS_ASSET('agea59_archippelles') then
            addShop({ coords = vec3(-12946.814, 2967.805, 3.178) })
        end

        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1699.392, 2575.152, 45.908), noBlip = true })
        end

        if HAS_ASSET('FavelasGM') then
            addShop({ coords = vec3(2575.088, 3910.027, 66.302) })
        end
    elseif CHECK_SERVER_ID("unity") then
        addShop({ coords = vec3(-814.308, -183.823, 37.468) })
        addShop({ coords = vec3(1212.840, -472.921, 66.108) })
        addShop({ coords = vec3(-32.885, -152.319, 56.976) })
        addShop({ coords = vec3(-278.077, 6228.463, 31.595) })

        if not HAS_ASSET('hc_soloty-crenshaw-v2') then
            addShop({ coords = vec3(136.826, -1708.373, 29.191) })
        end

        if HAS_ASSET('FavelasGM') then
            addShop({ coords = vec3(2575.088, 3910.027, 66.302) })
        end

        if HAS_ASSET('soloty-long-beach') then
            addShop({ coords = vec3(-1162.119, -1262.962, 6.640) })
        end
    end
elseif MAP == 'london' then
    addShop({ coords = vec3(1084.19, 374.05, 5.30) })
    addShop({ coords = vec3(-1469.58, 2072.73, 8.07) })
elseif MAP == 'ninja' then
    addShop({ coords = vec3(2358.347, 674.293, 516.412) })
    addShop({ coords = vec3(-930.070, 1720.196, 504.282) })
end

if MATCH_PROJECT('rp:ninja') then
    CFG.LockedHaircutsRarity = {
        [119] = 1,
        [123] = 1,
        [127] = 1,
        [133] = 1,
        [134] = 1,
        [138] = 1,
        [139] = 1,
        [140] = 1,
        [144] = 1,
        [145] = 1,
        [146] = 1,
        [150] = 1,
        [159] = 1,
        [162] = 1,
        [164] = 1,
        [165] = 1,
        [167] = 1,
        [172] = 1,
        [173] = 1,
        [174] = 1,
        [175] = 1,
        [176] = 1,
        [177] = 1,
        [179] = 1,
        [181] = 1,
        [186] = 1,
        [187] = 1,
        [189] = 1,
        [191] = 1,
        [192] = 1,
        [194] = 1,
        [195] = 1,
        [196] = 1,
        [199] = 1,
        [200] = 1,
        [207] = 1,
        [209] = 1,

        [120] = 2,
        [122] = 2,
        [124] = 2,
        [128] = 2,
        [130] = 2,
        [132] = 2,
        [136] = 2,
        [141] = 2,
        [143] = 2,
        [147] = 2,
        [149] = 2,
        [151] = 2,
        [152] = 2,
        [156] = 2,
        [157] = 2,
        [158] = 2,
        [163] = 2,
        [166] = 2,
        [168] = 2,
        [169] = 2,
        [171] = 2,
        [178] = 2,
        [180] = 2,
        [183] = 2,
        [185] = 2,
        [188] = 2,
        [193] = 2,
        [198] = 2,
        [201] = 2,
        [204] = 2,
        [205] = 2,
        [206] = 2,

        [121] = 3,
        [125] = 3,
        [129] = 3,
        [137] = 3,
        [148] = 3,
        [153] = 3,
        [154] = 3,
        [155] = 3,
        [160] = 3,
        [161] = 3,
        [170] = 3,
        [182] = 3,
        [184] = 3,
        [197] = 3,
        [202] = 3,
        [203] = 3,

        [126] = 4,
        [131] = 4,
        [135] = 4,
        [142] = 4,
        [190] = 4,
        [208] = 4,
    }

    CFG.HaircutTokenPricePerRarity = {
        [1] = 400,
        [2] = 800,
        [3] = 1200,
        [4] = 1600
    }
else
    CFG.LockedHaircutsRarity = {}
    CFG.HaircutTokenPricePerRarity = {}
end

Modules.Get("barbers-gta5"):CFG(CFG)