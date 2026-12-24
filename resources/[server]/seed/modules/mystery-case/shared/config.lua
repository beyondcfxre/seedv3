--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DisableAnimation = false

CFG.AnimationNPCs = {
    { model = `ig_agatha`, animDict = 'anim@amb@nightclub@mini@dance@dance_solo@female@var_b@', animName = 'high_center' },
    { model = `ig_money`, animDict = 'anim@amb@nightclub@mini@dance@dance_solo@male@var_a@', animName = 'low_center' },
    { model = `csb_fos_rep`, animDict = 'anim@amb@nightclub@mini@dance@dance_solo@male@var_b@', animName = 'low_center' },
    { model = `cs_movpremf_01`, animDict = 'anim@amb@nightclub@mini@dance@dance_solo@female@var_a@', animName = 'med_center_up' },
    { model = `a_m_y_jetski_01`, animDict = 'misschinese2_crystalmazemcs1_cs', animName = 'dance_loop_tao' },
    { model = `a_m_m_polynesian_01`, animDict = 'misschinese2_crystalmazemcs1_ig', animName = 'dance_loop_tao' },
    { model = `a_m_m_business_01`, animDict = 'missfbi3_sniping', animName = 'dance_m_default' },
    { model = `a_f_y_tourist_01`, animDict = 'anim@amb@nightclub@mini@dance@dance_solo@male@var_b@', animName = 'high_center_down' },
    { model = `a_f_y_clubcust_03`, animDict = 'misschinese2_crystalmazemcs1_ig', animName = 'dance_loop_tao' },
    { model = `a_f_m_fatbla_01`, animDict = 'divined@tdances@new', animName = 'dtdance21' },
}

CFG.PreviewCamCoords = vector3(927.696, 33.209, 74.258)
CFG.PreviewCoords = vector3(935.272, 42.344, 71.625)

CFG.ScanCaseCoords = vector3(4667.1, -4646.0, 4.0)
CFG.ScanCaseCamCoords = CFG.ScanCaseCoords + vec3(0.0, 10.0, 3.5)

CFG.ConsolationPrize = {
    amount = 425
}

CFG.MysteryCases = {}

Modules.Get('mystery-case'):CFG(CFG)