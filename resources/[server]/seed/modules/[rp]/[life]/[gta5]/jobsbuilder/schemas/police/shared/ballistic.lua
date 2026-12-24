--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local WorldSync = Modules.Get('world-sync')

s.CasingsSync = WorldSync.RegisterChannel('casings', {
    priority = WorldSync.Priority.P2,
    idType = 'u32',
    bucketed = true,
    codec = {
        { 'coords', 'vec3_q' },
        { 'ammo', 'intern_str' },
    },
})
