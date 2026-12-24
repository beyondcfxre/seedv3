--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local SEATS <const> = 4
local NO_MORE_BETS_MS <const> = 3000
local SPIN_MS <const> = 17000
local CLEAR_MS <const> = 7000

local tables = {}

local function lobbyIdOf(casinoId, index)
    return ('roulette:%s:%d'):format(casinoId, index)
end

local function multiplierOf(betIndex)
    local S = m.RouletteSpecialBetIndexes

    if betIndex >= 1 and betIndex <= 36 or betIndex == S.ZERO or betIndex == S.DOUBLE_ZERO then
        return 36
    elseif betIndex >= S.RED and betIndex <= S.NINETEEN_TO_36 then
        return 2
    elseif betIndex >= S.FIRST_12 and betIndex <= S.THIRD_TWO_TO_1 then
        return 3
    end

    return 0
end

local function isValidBetIndex(betIndex)
    return betIndex >= 1 and betIndex <= m.RouletteSpecialBetIndexes.THIRD_TWO_TO_1
end

local function wins(betIndex, exitNumber)
    local S = m.RouletteSpecialBetIndexes
    local list

    if betIndex == S.ZERO then
        return exitNumber == 1
    elseif betIndex == S.DOUBLE_ZERO then
        return exitNumber == 38
    elseif betIndex >= 1 and betIndex <= 36 then
        return exitNumber - 1 == betIndex
    end

    if betIndex == S.FIRST_12 then
        list = m.RouletteAdditionalNumbers.FIRST_12
    elseif betIndex == S.SECOND_12 then
        list = m.RouletteAdditionalNumbers.SECOND_12
    elseif betIndex == S.THIRD_12 then
        list = m.RouletteAdditionalNumbers.THIRD_12
    elseif betIndex == S.FIRST_TWO_TO_1 then
        list = m.RouletteAdditionalNumbers.FIRST_TWO_TO_1
    elseif betIndex == S.SECOND_TWO_TO_1 then
        list = m.RouletteAdditionalNumbers.SECOND_TWO_TO_1
    elseif betIndex == S.THIRD_TWO_TO_1 then
        list = m.RouletteAdditionalNumbers.THIRD_TWO_TO_1
    end

    if list then
        local number = exitNumber - 1

        for i = 1, #list do
            if list[i] == number then
                return true
            end
        end

        return false
    end

    return m.IsBetValidForExitNumber(betIndex, exitNumber)
end

local function setState(t, state, data)
    t.state = state
    m.SetTableState(t.id, state, data)
end

local function hasBets(t)
    for _, bets in pairs(t.bets) do
        if next(bets) then
            return true
        end
    end

    return false
end

local function payBets(t, exitNumber)
    for playerId, bets in pairs(t.bets) do
        local gain = 0

        for betIndex, amount in pairs(bets) do
            if wins(betIndex, exitNumber) then
                gain = gain + amount * multiplierOf(betIndex)
            end
        end

        if gain > 0 then
            local player = SEED.GetPlayer(playerId)

            if player and player:GetCharacterId() == t.characters[playerId] then
                m.GiveChips(player, gain, 'casino_roulette')
                player:Notify(('Roulette : vous gagnez %d jetons.'):format(gain))
            else
                m.GiveChipsToCharacter(t.characters[playerId], gain, 'casino_roulette')
            end
        end
    end

    t.bets = {}
    t.characters = {}
end

local function runTable(t)
    m:Thread(function()
        while tables[t.id] == t do
            t.startedAt = GetGameTimer()
            setState(t, m.RouletteTableStates.IDLE, {})

            Wait(CFG.RouletteTimeBeforeSpin or 40000)

            if hasBets(t) then
                setState(t, m.RouletteTableStates.NO_MORE_BETS, {})
                Wait(NO_MORE_BETS_MS)

                local exitNumber = math.random(1, 38)

                setState(t, m.RouletteTableStates.SPINNING, { exitNumber = exitNumber })
                Wait(SPIN_MS)

                payBets(t, exitNumber)

                setState(t, m.RouletteTableStates.CLEAR_CHIPS, {})
                Wait(CLEAR_MS)
            end
        end
    end)
end

local function tableOf(casinoId, index)
    local id = ('casino_%s:roulette_%d'):format(casinoId, index)
    local t = tables[id]

    if t then
        return t
    end

    local _, coords = m.GetCasinoTable(casinoId, 'rouletteTables', index)

    if not coords then
        return nil
    end

    if not m.GetTableEvent(id, coords, m.RouletteTableStates.IDLE) then
        return nil
    end

    t = { id = id, casinoId = tostring(casinoId), index = index, coords = coords, state = m.RouletteTableStates.IDLE, bets = {}, characters = {}, startedAt = GetGameTimer() }
    tables[id] = t
    runTable(t)

    return t
end

m:OnNetCb('joinRouletteTable', function(playerId, reply, casinoId, tableIndex)
    local player = SEED.GetPlayer(playerId)
    tableIndex = math.tointeger(tonumber(tableIndex))

    local t = player and tableIndex and tableOf(casinoId, tableIndex)

    if not t then
        return reply(m.ERR.UNAVAILABLE)
    end

    if not m.IsNear(player, t.coords) then
        return reply(m.ERR.GENERIC)
    end

    local seat = m.TakeSeat(lobbyIdOf(t.casinoId, t.index), playerId, SEATS)

    if not seat then
        return reply(m.ERR.SEAT_TAKEN)
    end

    reply(nil, seat, GetGameTimer() - t.startedAt)
end)

local function seatedTable(playerId)
    local seat = m.PlayerSeats[playerId]

    if not seat then
        return nil
    end

    local casinoId, index = seat.lobbyId:match('^roulette:(.+):(%d+)$')

    return casinoId and tables[('casino_%s:roulette_%s'):format(casinoId, index)] or nil
end

m:OnNetCb('placeRouletteBet', function(playerId, reply, betIndex, amount)
    local player = SEED.GetPlayer(playerId)
    local t = seatedTable(playerId)

    betIndex = math.tointeger(tonumber(betIndex))
    amount = math.tointeger(tonumber(amount))

    if not player or not t or not betIndex or not amount or not isValidBetIndex(betIndex) then
        return reply(m.ERR.GENERIC)
    end

    if t.state ~= m.RouletteTableStates.IDLE then
        return reply(m.ERR.INVALID_ACTION)
    end

    if amount < 1 then
        return reply(m.ERR.BET_TOO_LOW)
    end

    local bets = t.bets[playerId] or {}
    local total = amount

    for _, a in pairs(bets) do
        total = total + a
    end

    if total > m.MAX_TABLE_BET then
        return reply(m.ERR.BET_TOO_HIGH)
    end

    if not m.TakeChips(player, amount, 'casino_roulette_bet') then
        return reply(m.ERR.CHIPS)
    end

    bets[betIndex] = (bets[betIndex] or 0) + amount
    t.bets[playerId] = bets
    t.characters[playerId] = player:GetCharacterId()

    reply(nil)
end)

m:OnLobbyLeft('roulette:', function() end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(5000)

        for casinoId, casino in pairs(m.GetEditorRecords('casinos')) do
            for i = 1, #(type(casino.rouletteTables) == 'table' and casino.rouletteTables or {}) do
                tableOf(casinoId, i)
            end
        end
    end)
end)
