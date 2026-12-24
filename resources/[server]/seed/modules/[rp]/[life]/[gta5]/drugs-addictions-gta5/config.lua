--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Enabled = false

CFG.DrugsAnims = {
    ['weed'] = { dict = 'timetable@gardener@smoking_joint', anim = 'smoke_idle', duration = 20 * 1000, object = { model = `p_amb_joint_01`, attachOptions = {
        offset = vec3(0.032, 0.027, 0.042),
        rotation = vec3(-9.089, -77.716, -106.645),
        boneTag = 0xFA40,
        rotOrder = rageE.EulerRotOrder.YXZ
    } } },
    ['meth'] = { dict = 'anim@safehouse@bong', anim = 'bong_stage1', startTime = 0.3, duration = 3 * 1000, object = { model = `prop_sh_bong_01`, attachOptions = {
        offset = vec3(0.064, -0.241, 0.092),
        rotation = vec3(-51.928, 109.129, 106.448),
        boneTag = 0x8CBD,
        rotOrder = rageE.EulerRotOrder.YXZ
    } } },
    ['coke'] = { dict = 'anim@mp_fm_event@intro', anim = 'beast_transform', duration = 2 * 1000, object = nil }
}

CFG.DrugsLevels = {
    ['weed'] = { [1] = 5, [2] = 10, [3] = 15, [4] = 20 },
    ['meth'] = { [1] = 3, [2] = 7, [3] = 11, [4] = 16 },
    ['coke'] = { [1] = 2, [2] = 6, [3] = 10, [4] = 14 }
}

CFG.DrugsLevelsNames = {
    [1] = 'Dépendance légère',
    [2] = 'Dépendance modérée',
    [3] = 'Dépendance sévère',
    [4] = 'Toxico'
}

CFG.DrugsTypesNames = {
    ['weed'] = 'Weed',
    ['meth'] = 'Méthamphétamine',
    ['coke'] = 'Coke'
}

CFG.DependencyStart = 30 * 60 * 1000

CFG.WeedHealthPercentageBonus = 20
CFG.MethArmourPercentageBonus = 15

Modules.Get('drugs-addictions-gta5'):CFG(CFG)