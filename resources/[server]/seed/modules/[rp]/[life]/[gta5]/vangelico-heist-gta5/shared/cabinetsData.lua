--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')

m.cabinetsData = {
    ['necklace'] = {
        firstPhase = 0.2,
        secondPhase = 0.4,
        thirdPhase = 0.71,
        animName = 'smash_case_necklace',
        objectModel = `prop_jewel_04a`,
        camAnim = 'cam_smash_case_necklace',
        strikes = 3,
        rewardItem = { name = 'robbed_ring', amount = 4 }
    },
    ['case_e'] = {
        firstPhase = 0.143,
        secondPhase = 0.625,
        thirdPhase = 0.786,
        animName = 'smash_case_e',
        objectModel = `prop_jewel_04b`,
        camAnim = 'cam_smash_case_e',
        strikes = 3,
        rewardItem = { name = 'robbed_ring', amount = 4 }
    },
    ['tray_a'] = {
        firstPhase = 0.168,
        secondPhase = 0.483,
        thirdPhase = 0.753,
        animName = 'smash_case_tray_a',
        objectModel = `prop_jewel_02a`,
        camAnim = 'cam_smash_case_tray_a',
        strikes = 4,
        rewardItem = { name = 'robbed_watch', amount = 1 }
    },
    ['tray_b'] = {
        firstPhase = 0.041,
        secondPhase = 0.415,
        thirdPhase = 0.738,
        animName = 'smash_case_tray_b',
        objectModel = `prop_j_neck_disp_02`,
        camAnim = 'cam_smash_case_tray_b',
        strikes = 5,
        rewardItem = { name = 'robbed_gold_necklace', amount = 1 }
    },
}

m.glassBreaks = {
    ['fm_jewelry_glass_base_01a'] = 'fm_jewelry_glass_break_01a',
    ['fm_jewelry_glass_base_03a'] = 'fm_jewelry_glass_break_01a',
    ['fm_jewelry_glass_base_02a'] = 'fm_jewelry_glass_break_02a',
}