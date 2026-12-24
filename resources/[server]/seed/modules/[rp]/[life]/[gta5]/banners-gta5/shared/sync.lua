--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banners-gta5')

local WorldSync = Modules.Get('world-sync')

m.BannersSync = WorldSync.RegisterChannel('banners', {
    priority = WorldSync.Priority.P1,
    idType = 'u32',
    spatial = true,
    posField = 'pos',
    codec = {
        { 'pos', 'vec3_q' },
        { 'normal', 'normal3' },
        { 'size', 'u16_s', 10000 },
        { 'url', 'intern_str' },
        { 'characterId', 'intern_str' },
    },
})
