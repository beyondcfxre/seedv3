--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Errors = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("already_in_game"),
    [0x3] = i18n("player_already_in_game"),
    [0x4] = i18n("parties_player_already_invited"),
}

CFG.MaxDistanceMenu = 4.0

CFG.InviteAroundRadius = 5.0

Modules.Get("player-parties"):CFG(CFG)