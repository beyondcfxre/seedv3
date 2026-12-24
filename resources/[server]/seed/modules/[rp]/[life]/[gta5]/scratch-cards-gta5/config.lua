--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Cards = {
    ["lucky_scratch_deluxe"] = {
        theme = "dark-1",
        jackpot = 500000,
        odds = 120,
    },
    ["lucky_scratch"] = {
        themes = { "desert-1", "green-1", "purple-1" },
        jackpot = 150000,
        odds = 80,
    },
}

Modules.Get("scratch-cards-gta5"):CFG(CFG)
