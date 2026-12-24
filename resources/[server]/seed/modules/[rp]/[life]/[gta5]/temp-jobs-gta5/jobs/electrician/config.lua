--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = Modules.Get('temp-jobs-gta5'):CFG()

CFG.ValidElectricBoxModels = {
    [`prop_elecbox_04a`] = true,
    [`prop_elecbox_01a`] = true,
    [`prop_elecbox_03a`] = true,
    [`prop_elecbox_05a`] = true,
    [`prop_elecbox_09`] = true,
    [`prop_elecbox_01b`] = true,
    [`prop_elecbox_02b`] = true,
    [`prop_elecbox_02a`] = true
}

CFG.BoxRepairReward = 210
CFG.BoxOccupiedDuration = 60 * 1000 * 15
CFG.BoxBlip = {
    sprite = 354,
    scale = 0.8,
    colour = 3,
    name = i18n('electric_box_to_repair')
}

CFG.RemovedBoxes = {
    vec3(640.92584, 90.02465, 89.70738),

    vec3(743.127, 142.100, 81.929),
    vec3(676.744, 184.921, 92.949),
    vec3(733.083, 123.703, 81.308),
    vec3(686.131, 80.406, 84.026),
    vec3(688.944, 40.381, 84.383)
}
