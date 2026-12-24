--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

m.RouletteTableStates = {
    IDLE = 1,
    NO_MORE_BETS = 2,
    SPINNING = 3,
    CLEAR_CHIPS = 4
}