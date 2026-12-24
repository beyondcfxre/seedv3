--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("airdrop-gta5")

local Phase <const> = {
    FLIGHT = 1,
    DESCENT = 2,
    LANDED = 3,
    EMPTIED = 4,
}

m.Phase = Phase