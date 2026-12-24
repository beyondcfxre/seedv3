--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('billboards-gta5')

local WorldSync = Modules.Get('world-sync')

m.BillboardsSync = WorldSync.RegisterChannel('billboards', {
    priority = WorldSync.Priority.P1,
    idType = 'u32',
    codec = {
        { 'pos', 'vec3_q' },
        { 'heading', 'u16_s', 100 },
        { 'model', 'intern_str' },
        { 'url', 'intern_str' },
        { 'billboardId', 'str' },
        { 'ttl', 'u32' },
    },
})
