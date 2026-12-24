--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.TimeOfAnimation = 10 * 1000

CFG.Bills = {
    ['small_heal'] = 1200,
    ['big_heal'] = 2500
}

CFG.Alarm = {
    duration = 20 * 1000,
    stations = {}
}

SetSchemaCFG('firefighter', CFG)
