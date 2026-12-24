--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = Modules.Get('temp-jobs-gta5'):CFG()

CFG.BinBagObject = {
    model = `prop_cs_rub_binbag_01`,
    offset = vec3(-0.019, -0.044, 0.019),
    rotation = vec3(-80.133, 5.092, -177.680),
    boneTag = 64113
}

CFG.GarbageCooldown = 60 * 1000 * 12
CFG.GarbageReward = 150

CFG.BinModels = {
    [`prop_cs_bin_03`] = true,
    [`prop_cs_bin_02`] = true,
    [`prop_cs_bin_01`] = true,
    [`prop_bin_08a`] = true,
    [`prop_bin_13a`] = true,
    [`prop_bin_08open`] = true,
    [`prop_bin_14b`] = true,
    [`prop_cs_dumpster_01a`] = true,
    [`prop_dumpster_3a`] = true,
    [`prop_dumpster_4b`] = true,
    [`prop_dumpster_4a`] = true,
    [`prop_dumpster_01a`] = true,
    [`prop_dumpster_02b`] = true,
    [`prop_dumpster_02a`] = true,
}