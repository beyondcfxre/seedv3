--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

m.MonopolyPhases = {
    ROLL = 1,
    BUY = 2,
    END_TURN = 3,
    DEBT = 4,
    OVER = 5,
}

m.MonopolyActions = {
    ROLL = 1,
    BUY = 2,
    DECLINE = 3,
    END_TURN = 4,
    BUILD = 5,
    SELL_HOUSE = 6,
    MORTGAGE = 7,
    UNMORTGAGE = 8,
    PAY_JAIL = 9,
    USE_JAIL_CARD = 10,
    PAY_DEBT = 11,
    BANKRUPT = 12,
}

m.MonopolyEvents = {
    DICE = 1,
    MOVE = 2,
    MONEY = 3,
    CARD = 4,
    JAIL = 5,
    BUY = 6,
    HOUSES = 7,
    MORTGAGE = 8,
    BANKRUPT = 9,
    WINNER = 10,
}

m.MonopolyDecks = {
    CHANCE = 1,
    CHEST = 2,
}

m.MonopolySquares = {
    GO = 1,
    PROPERTY = 2,
    STATION = 3,
    UTILITY = 4,
    CHANCE = 5,
    CHEST = 6,
    TAX = 7,
    JAIL = 8,
    PARKING = 9,
    GO_TO_JAIL = 10,
}

m.MonopolyCards = {
    MOVE_TO = 1,
    NEAREST_STATION = 2,
    NEAREST_UTILITY = 3,
    MONEY = 4,
    JAIL_CARD = 5,
    BACK = 6,
    JAIL = 7,
    REPAIRS = 8,
    PAY_EACH = 9,
    COLLECT_EACH = 10,
}

m.MonopolyErrors = {
    NOT_YOUR_TURN = 101,
    WRONG_PHASE = 102,
    NOT_ENOUGH_MONEY = 103,
    CANNOT_BUILD = 104,
    CANNOT_SELL = 105,
    CANNOT_MORTGAGE = 106,
    NO_JAIL_CARD = 107,
}
