--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

m.Game(m.GameTypes.MONOPOLY)
    :Label("boardgames_monopoly")
    :Item("monopoly_box")
    :Board("sd_bg_mono_board")
    :Seats({ "boardgames_token_red", "boardgames_token_blue", "boardgames_token_green", "boardgames_token_yellow", "boardgames_token_purple", "boardgames_token_orange" }, 2)
    :Bots("MonopolyBotDelay")
