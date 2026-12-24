--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("tattoos-gta5")

local eTattooZone = {
    FRONT = 0,
    BACK = 1,
    LEFT = 2,
    RIGHT = 3,
    FRONTLEFT = 4,
    BACKLEFT = 5,
    FRONTRIGHT = 6,
    BACKRIGHT = 7
}

m.eTattooZone = eTattooZone

m.TattooZoneLabels = {
    [eTattooZone.FRONT] = "front",
    [eTattooZone.BACK] = "back",
    [eTattooZone.LEFT] = "left",
    [eTattooZone.RIGHT] = "right",
    [eTattooZone.FRONTLEFT] = "tattoos_zone_head_left",
    [eTattooZone.BACKLEFT] = "tattoos_zone_head_left",
    [eTattooZone.FRONTRIGHT] = "tattoos_zone_head_right",
    [eTattooZone.BACKRIGHT] = "tattoos_zone_head_right"
}
