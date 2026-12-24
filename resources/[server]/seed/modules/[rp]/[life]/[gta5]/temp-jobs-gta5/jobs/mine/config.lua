--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

if PROJECT == 'rp:ninja' then
    CFG.MineArea = {
        spawnCenterCoords = vector3(-2410.485, 801.035, 538.677),
        radius = 22.0,
        stonesCount = 50
    }

    CFG.StonesModel = {
        `rock1`,
        `rock2`,
        `rock3`,
    }
else
    CFG.MineArea = {
        spawnCenterCoords = vector3(2947.218, 2794.945, 39.680),
        radius = 22.0,
        stonesCount = 50
    }

    CFG.StonesModel = {
        `cs_x_rubsmla`,
        `csx_rvrbldr_smlb_`,
        `cs_x_rubsmle`,
        `csx_coastsmalrock_02_`,
        `csx_rvrbldr_medd_`,
        `csx_coastsmalrock_04_`,
        `cs_x_rubsmlc`,
        `csx_coastsmalrock_03_`
    }
end

CFG.StoneMarkerColor = { 232, 208, 32 }
CFG.MiningDuration = 15000

CFG.Stones = {
    ['gold'] = { label = i18nU('gold'), price = 2200, weight = 0.05 },
    ['copper'] = { label = i18n('copper'), price = 740, weight = 0.2 },
    ['iron'] = { label = i18n('iron'), price = 520, weight = 0.6 },
    ['coal'] = { label = i18n('coal'), price = 220, weight = 0.9 }
}

CFG.StoneMinedStateDuration = 4 * 60 * 1000

CFG.FakeWheelBarrowBlip = {
    sprite = 143,
    colour = 42,
    scale = 0.5,
    name = i18n('your_wheel_barrow')
}

CFG.GroundStoneBlip = {
    sprite = 143,
    colour = 56,
    scale = 0.4,
    name = i18n('your_stone')
}

CFG.WheelBarrowStonesLimit = 10