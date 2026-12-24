--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local PHASES <const> = m.MonopolyPhases
local ACTIONS <const> = m.MonopolyActions

local BUY_RESERVE <const> = 150
local BUILD_RESERVE <const> = 300
local UNMORTGAGE_RESERVE <const> = 500
local JAIL_PAY_MONEY <const> = 500

local function ownedSquares(state, index)
    local squares = {}

    for i = 1, 40 do
        if state.owners[i] == index then
            squares[#squares + 1] = i - 1
        end
    end

    return squares
end

function m.MonopolyBotAction(state, data, index)
    local Monopoly = m.Monopoly
    local player = state.players[index]
    local phase = state.phase

    if phase == PHASES.ROLL then
        if player.inJail and #player.jailCards > 0 then
            return ACTIONS.USE_JAIL_CARD
        end

        if player.inJail and player.money >= math.max(JAIL_PAY_MONEY, data.jailFine) then
            return ACTIONS.PAY_JAIL
        end

        return ACTIONS.ROLL
    end

    if phase == PHASES.BUY then
        local price = data.squares[player.pos + 1].price

        return player.money - price >= BUY_RESERVE and ACTIONS.BUY or ACTIONS.DECLINE
    end

    if phase == PHASES.DEBT then
        if player.money >= state.debt.amount then
            return ACTIONS.PAY_DEBT
        end

        local owned = ownedSquares(state, index)

        for _, square in ipairs(owned) do
            if Monopoly.CanSell(state, data, index, square) then
                return ACTIONS.SELL_HOUSE, square
            end
        end

        for _, square in ipairs(owned) do
            if Monopoly.CanMortgage(state, data, index, square) then
                return ACTIONS.MORTGAGE, square
            end
        end

        return ACTIONS.BANKRUPT
    end

    if phase == PHASES.END_TURN then
        for _, square in ipairs(ownedSquares(state, index)) do
            local def = data.squares[square + 1]

            if Monopoly.CanBuild(state, data, index, square) and player.money - def.house >= BUILD_RESERVE then
                return ACTIONS.BUILD, square
            end

            if state.mortgaged[square + 1] and player.money - Monopoly.UnmortgageCost(data, square) >= UNMORTGAGE_RESERVE then
                return ACTIONS.UNMORTGAGE, square
            end
        end

        return ACTIONS.END_TURN
    end
end
