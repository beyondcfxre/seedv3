--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("audio")

local WorldSync = Modules.Get('world-sync')

m.SoundsSync = WorldSync.RegisterChannel('sounds', {
    priority = WorldSync.Priority.P0,
    idType = 'str',
    bucketed = true,
    codec = {
        { 'url', 'intern_str' },
        { 'soundType', 'u8' },
        { 'volume', 'u16_s', 10000 },
        { 'distance', 'u16_s', 10 },
        { 'rate', 'u16_s', 1000 },
        { 'coords', 'vec3_q' },
        { 'initiatorId', 'u16' },
        { 'startTimestamp', 'u32' },
        { 'maxDuration', 'f32' },
        { 'playSeq', 'u16' },
        { 'flags', 'bitmask', { 'loop', 'persistent', 'spatial', 'playing', 'paused', 'hasCoords', 'isResume' } },
    },
})

m.SyncTypes = {
	EVENT = 1,
	STATEBAG = 2,
	ZONE = 3,
	SPECIAL = 4
}