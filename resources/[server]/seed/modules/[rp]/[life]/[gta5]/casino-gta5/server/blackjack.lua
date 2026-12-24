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
local CARD_DEAL_MS <const> = 2600
local REVEAL_MS <const> = 5000
local DEALER_CARD_MS <const> = 3200
local SPLIT_MS <const> = 7000
local RETRIEVE_MS <const> = 9000
local A <const> = m.BlackjackActionsIds

local tables = {}

local function lobbyIdOf(casinoId, index)
    return ('blackjack:%s:%d'):format(casinoId, index)
end

local function handValue(cards)
    return m.GetBlackjackHandValue(cards)
end

local function cardValue(card)
    return m.BlackjackCardsValues[card]
end

local function send(t, eventName, ...)
    local event = t.event

    if event then
        event:SendEvent(eventName, t.casinoId, t.index, ...)
    end
end

local function draw(t)
    if #t.deck == 0 then
        t.deck = m.ShuffledDeck(#m.CardsModels, 4)
    end

    return table.remove(t.deck)
end

local function setState(t, state, data)
    t.state = state
    m.SetTableState(t.id, state, data)
end

local function playHand(t, seatData, handIndex, skipIntro)
    local hand = seatData.hands[handIndex]

    while true do
        if handValue(hand.cards) >= 21 then
            return
        end

        t.turn = { seat = seatData.seat, hand = handIndex, action = nil }
        send(t, 'blackjack:focusPlayer', seatData.seat, handIndex == 2, skipIntro)

        local deadline = GetGameTimer() + (CFG.BlackjackTimeToPlay or 45000) + 1500

        while not t.turn.action and GetGameTimer() < deadline and GetPlayerName(seatData.playerId) and m.PlayerSeats[seatData.playerId] do
            Wait(100)
        end

        local action = t.turn.action
        t.turn = nil

        if action == A.REQUEST_CARD then
            local card = draw(t)
            hand.cards[#hand.cards + 1] = card
            send(t, 'blackjack:addPlayerCard', seatData.seat, #hand.cards, card, false, handIndex == 2)
            Wait(CARD_DEAL_MS)
            skipIntro = true
        elseif action == A.DOUBLE then
            local card = draw(t)
            hand.cards[#hand.cards + 1] = card
            send(t, 'blackjack:addPlayerCard', seatData.seat, #hand.cards, card, true, handIndex == 2)
            Wait(CARD_DEAL_MS)
            return
        elseif action == A.SPLIT then
            local first, second = draw(t), draw(t)
            local splitCard = hand.cards[2]

            hand.cards = { hand.cards[1], first }
            seatData.hands[2] = { cards = { splitCard, second }, bet = hand.bet, doubled = false }

            send(t, 'blackjack:startPlayerSplit', seatData.seat, { first, second })
            Wait(SPLIT_MS)
            skipIntro = true
        else
            return
        end
    end
end

local function results(t, dealerValue, dealerBlackjack)
    for _, seatData in pairs(t.seats) do
        local gain, stake, won, lost = 0, 0, 0, 0

        for _, hand in ipairs(seatData.hands) do
            local value = handValue(hand.cards)
            local natural = value == 21 and #hand.cards == 2 and not seatData.hands[2]

            stake = stake + hand.bet

            if value > 21 then
                lost = lost + 1
            elseif natural and not dealerBlackjack then
                gain = gain + math.floor(hand.bet * 2.5)
                won = won + 1
            elseif dealerBlackjack and not natural then
                lost = lost + 1
            elseif dealerValue > 21 or value > dealerValue then
                gain = gain + hand.bet * 2
                won = won + 1
            elseif value == dealerValue then
                gain = gain + hand.bet
            else
                lost = lost + 1
            end
        end

        local result

        if won > 0 and lost > 0 then
            result = m.BlackjackResults.SINGLE_HAND_WIN
        elseif won > 0 then
            result = m.BlackjackResults.WIN
        elseif lost > 0 then
            result = m.BlackjackResults.LOSS
        else
            result = m.BlackjackResults.EQUALITY
        end

        local player = SEED.GetPlayer(seatData.playerId)

        if player and player:GetCharacterId() == seatData.characterId then
            m.GiveChips(player, gain, 'casino_blackjack')

            if m.PlayerSeats[seatData.playerId] then
                m:EmitClient('playerResult', seatData.playerId, result)
            end
        else
            m.GiveChipsToCharacter(seatData.characterId, gain, 'casino_blackjack')
        end
    end
end

local function playRound(t)
    t.deck = m.ShuffledDeck(#m.CardsModels, 4)

    local toGive, order = {}, {}

    for seat, seatData in pairs(t.seats) do
        local c1, c2 = draw(t), draw(t)

        seatData.hands = { { cards = { c1, c2 }, bet = seatData.bet, doubled = false } }
        toGive[seat] = { c1, c2 }
        order[#order + 1] = seat
    end

    table.sort(order, function(a, b) return a > b end)

    local dealer = { draw(t), draw(t) }

    setState(t, m.BlackjackTableStates.START, { playersToGiveCards = toGive, secondDealerCard = dealer[2] })
    Wait(2000 + (#order + 1) * 2 * CARD_DEAL_MS)

    local dealerBlackjack = handValue(dealer) == 21

    if not dealerBlackjack then
        for _, seat in ipairs(order) do
            local seatData = t.seats[seat]

            playHand(t, seatData, 1, false)

            if seatData.hands[2] then
                playHand(t, seatData, 2, true)
            end
        end
    end

    setState(t, m.BlackjackTableStates.REVEAL, { firstDealerCard = dealer[1] })
    Wait(REVEAL_MS)

    local standing = false

    for _, seatData in pairs(t.seats) do
        for _, hand in ipairs(seatData.hands) do
            if handValue(hand.cards) <= 21 then
                standing = true
            end
        end
    end

    while standing and not dealerBlackjack and handValue(dealer) < 17 do
        local card = draw(t)
        dealer[#dealer + 1] = card
        send(t, 'blackjack:addDealerCard', #dealer, card)
        Wait(DEALER_CARD_MS)
    end

    results(t, handValue(dealer), dealerBlackjack)

    setState(t, m.BlackjackTableStates.RETRIEVE_CARDS, {})
    Wait(RETRIEVE_MS)
end

local function runTable(t)
    m:Thread(function()
        while tables[t.id] == t do
            t.seats = {}
            t.startedAt = GetGameTimer()
            t.state = m.BlackjackTableStates.IDLE
            send(t, 'blackjack:resetLobby')
            setState(t, m.BlackjackTableStates.IDLE, {})

            Wait(CFG.BlackjackTimeBeforeStart or 40000)

            if next(t.seats) then
                local ok, err = pcall(playRound, t)

                if not ok then
                    IO.Warn(('casino: blackjack %s: %s'):format(t.id, tostring(err)))

                    for _, seatData in pairs(t.seats) do
                        local stake = 0

                        for _, hand in ipairs(seatData.hands or { { bet = seatData.bet } }) do
                            stake = stake + hand.bet
                        end

                        m.GiveChipsToCharacter(seatData.characterId, stake, 'casino_blackjack_refund')
                    end
                end
            end
        end
    end)
end

local function tableOf(casinoId, index)
    local id = ('casino_%s:blackjack_%d'):format(casinoId, index)
    local t = tables[id]

    if t then
        return t
    end

    local _, coords = m.GetCasinoTable(casinoId, 'blackjackTables', index)
    local event = coords and m.GetTableEvent(id, coords, m.BlackjackTableStates.IDLE)

    if not event then
        return nil
    end

    t = { id = id, casinoId = tostring(casinoId), index = index, coords = coords, event = event, seats = {}, deck = {}, startedAt = GetGameTimer(), state = m.BlackjackTableStates.IDLE }
    tables[id] = t
    runTable(t)

    return t
end

local function seatOf(playerId)
    local seat = m.PlayerSeats[playerId]
    local casinoId, index = seat and seat.lobbyId:match('^blackjack:(.+):(%d+)$')

    if not casinoId then
        return nil
    end

    return tables[('casino_%s:blackjack_%s'):format(casinoId, index)], seat.seat
end

m:OnNetCb('blackjack:joinTable', function(playerId, reply, casinoId, tableIndex)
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

m:OnNetCb('blackjack:placeBet', function(playerId, reply, amount)
    local player = SEED.GetPlayer(playerId)
    local t, seat = seatOf(playerId)

    amount = math.tointeger(tonumber(amount))

    if not player or not t or not amount then
        return reply(m.ERR.GENERIC)
    end

    if t.state ~= m.BlackjackTableStates.IDLE then
        return reply(m.ERR.INVALID_ACTION)
    end

    if t.seats[seat] then
        return reply(m.ERR.ALREADY_BET)
    end

    if amount < 1 then
        return reply(m.ERR.BET_TOO_LOW)
    end

    if amount > m.MAX_TABLE_BET then
        return reply(m.ERR.BET_TOO_HIGH)
    end

    if not m.TakeChips(player, amount, 'casino_blackjack_bet') then
        return reply(m.ERR.CHIPS)
    end

    t.seats[seat] = { seat = seat, playerId = playerId, characterId = player:GetCharacterId(), bet = amount }
    send(t, 'blackjack:createChip', seat, amount, m.BlackjackBetTypes.DEFAULT, false)

    reply(nil)
end)

m:OnNetCb('blackjack:action', function(playerId, reply, actionId)
    local player = SEED.GetPlayer(playerId)
    local t, seat = seatOf(playerId)

    actionId = tonumber(actionId)

    if not player or not t or not t.turn or t.turn.action then
        return reply(m.ERR.NOT_YOUR_TURN)
    end

    if t.turn.seat ~= seat then
        return reply(m.ERR.NOT_YOUR_TURN)
    end

    local seatData = t.seats[seat]
    local hand = seatData and seatData.hands[t.turn.hand]

    if not hand then
        return reply(m.ERR.INVALID_ACTION)
    end

    if actionId == A.DOUBLE then
        if #hand.cards ~= 2 then
            return reply(m.ERR.INVALID_ACTION)
        end

        if not m.TakeChips(player, hand.bet, 'casino_blackjack_double') then
            return reply(m.ERR.CHIPS)
        end

        send(t, 'blackjack:createChip', seat, hand.bet, m.BlackjackBetTypes.DOUBLE_DOWN, t.turn.hand == 2)
        hand.bet = hand.bet * 2
        hand.doubled = true
    elseif actionId == A.SPLIT then
        if seatData.hands[2] or #hand.cards ~= 2 or cardValue(hand.cards[1]) ~= cardValue(hand.cards[2]) then
            return reply(m.ERR.INVALID_ACTION)
        end

        if not m.TakeChips(player, hand.bet, 'casino_blackjack_split') then
            return reply(m.ERR.CHIPS)
        end

        send(t, 'blackjack:createChip', seat, hand.bet, m.BlackjackBetTypes.SPLIT, true)
    elseif actionId ~= A.STAY and actionId ~= A.REQUEST_CARD then
        return reply(m.ERR.INVALID_ACTION)
    end

    t.turn.action = actionId
    reply(nil)
end)

m:OnLobbyLeft('blackjack:', function(playerId)
    for _, t in pairs(tables) do
        if t.turn and t.seats[t.turn.seat] and t.seats[t.turn.seat].playerId == playerId and not t.turn.action then
            t.turn.action = A.STAY
        end
    end
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(5000)

        for casinoId, casino in pairs(m.GetEditorRecords('casinos')) do
            for i = 1, #(type(casino.blackjackTables) == 'table' and casino.blackjackTables or {}) do
                tableOf(casinoId, i)
            end
        end
    end)
end)
