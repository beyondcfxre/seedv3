--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

m.HoldemTableStates = {
    IDLE = 1,
    PLAYING = 2
}

m.HoldemStreets = {
    PREFLOP = 1,
    FLOP = 2,
    TURN = 3,
    RIVER = 4
}

m.HoldemActions = {
    FOLD = 1,
    CHECK = 2,
    CALL = 3,
    RAISE = 4,
    ALL_IN = 5
}

m.HoldemEvents = {
    SEATS = 1,
    HAND_START = 2,
    DEAL = 3,
    TURN = 4,
    ACTION = 5,
    STREET = 6,
    SHOWDOWN = 7,
    AWARD = 8,
    HAND_END = 9
}

m.HoldemCardGestures = {
    PICKUP = 1,
    PUT_DOWN = 2
}
