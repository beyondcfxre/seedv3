--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.sleigh = {
    model = `hydra`,
    spawnPosition = vector4(-549.760, 1266.913, 935.509, 48.2),
}

CFG.cam = {
    offset = vector3(0.0, 0.1, 0.2),
}

CFG.lookAtSleighDuration = 5000
CFG.flyTimeBeforeCrash = 24000


Modules.Get("failed-xmas-event-gta5"):CFG(CFG)