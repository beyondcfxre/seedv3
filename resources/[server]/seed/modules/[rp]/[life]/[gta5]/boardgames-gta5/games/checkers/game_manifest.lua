--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

m.Game(m.GameTypes.CHECKERS)
    :Label("boardgames_checkers")
    :Item("checkers_set")
    :Board("sd_bg_draughts_board")
    :Seats({ "boardgames_seat_white", "boardgames_seat_black" })
    :AutoStart()
    :Bots()
