--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local EV <const> = m.HoldemEvents
local ACT <const> = m.HoldemActions
local STREET <const> = m.HoldemStreets
local MAX_MISSED_TURNS <const> = 2

local WAIT <const> = {
    HAND_START = 4500,
    DEAL_SEAT = 1700,
    ACTION = 1300,
    STREET = 4500,
    SHOWDOWN_SEAT = 1800,
    AWARD = 4500,
    HAND_END = 4000
}

local tables = {}

local function lobbyIdOf(casinoId, index)
    return ('holdem:%s:%d'):format(casinoId, index)
end

local function snapshotOf(t)
    local hand = t.hand
    local seats = {}

    for seat, s in pairs(t.seats) do
        seats[seat] = { player = s.name, left = s.left or nil, stack = 0 }
    end

    local snap = {
        smallBlind = t.stakes.smallBlind,
        bigBlind = t.stakes.bigBlind,
        minBuyIn = t.stakes.minBuyIn,
        inHand = hand ~= nil,
        nextHandIn = (not hand and t.nextHandAt) and math.max(0, t.nextHandAt - GetGameTimer()) or nil,
        seats = seats
    }

    for seat, s in pairs(t.seats) do
        local player = SEED.GetPlayer(s.playerId)
        seats[seat].stack = (not s.left and player) and math.min(m.GetChips(player), t.stakes.maxBuyIn) or 0
    end

    if hand then
        snap.handId = hand.id
        snap.dealt = hand.dealt
        snap.street = hand.street
        snap.button = hand.button
        snap.sbSeat = hand.sbSeat
        snap.bbSeat = hand.bbSeat
        snap.actor = hand.actor
        snap.actorRemaining = hand.actor and hand.turnEndsAt and math.max(0, hand.turnEndsAt - GetGameTimer()) or nil
        snap.community = hand.community
        snap.reveals = hand.reveals
        snap.pot = hand.pot

        for seat, p in pairs(hand.players) do
            local entry = seats[seat] or { player = p.name, left = true }

            entry.stack = p.stack
            entry.bet = p.bet
            entry.total = p.total
            entry.inHand = true
            entry.folded = p.folded or nil
            entry.allIn = p.allIn or nil
            entry.lastAction = p.lastAction

            seats[seat] = entry
        end
    end

    return snap
end

local function emit(t, eventType, payload)
    local snap = snapshotOf(t)

    t.event.data = snap
    t.event.state = t.hand and m.HoldemTableStates.PLAYING or m.HoldemTableStates.IDLE
    t.event:SendEvent('holdem:event', t.casinoId, t.index, eventType, payload or {}, snap)
end

local function removeSeat(t, seat, reason)
    local s = t.seats[seat]

    if not s then
        return
    end

    t.seats[seat] = nil

    if reason and GetPlayerName(s.playerId) then
        m:EmitClient('holdemRemoved', s.playerId, reason)
    end

    local current = m.PlayerSeats[s.playerId]

    if current and current.lobbyId == lobbyIdOf(t.casinoId, t.index) then
        m.LeaveSeat(s.playerId)
    end
end

local function eligibleSeats(t)
    local list = {}

    for seat, s in pairs(t.seats) do
        local player = not s.left and SEED.GetPlayer(s.playerId)

        if player and player:GetCharacterId() == s.characterId and m.GetChips(player) >= t.stakes.bigBlind then
            list[#list + 1] = seat
        end
    end

    table.sort(list)

    return list
end

local function nextSeat(t, from, filter)
    for i = 1, t.seatsCount do
        local seat = (from + i - 1) % t.seatsCount + 1

        if filter(seat) then
            return seat
        end
    end

    return nil
end

local function draw(hand)
    return table.remove(hand.deck)
end

local function pay(p, amount)
    amount = math.max(0, math.min(amount, p.stack))
    p.stack = p.stack - amount
    p.bet = p.bet + amount
    p.total = p.total + amount

    if p.stack == 0 then
        p.allIn = true
    end

    return amount
end

local function activePlayers(hand)
    local list = {}

    for seat, p in pairs(hand.players) do
        if not p.folded then
            list[#list + 1] = seat
        end
    end

    return list
end

local function canActCount(hand)
    local n = 0

    for _, p in pairs(hand.players) do
        if not p.folded and not p.allIn then
            n = n + 1
        end
    end

    return n
end

local function legalOf(hand, p)
    local toCall = math.min(hand.currentBet - p.bet, p.stack)
    local maxRaiseTo = p.bet + p.stack
    local minRaiseTo = math.min(math.max(hand.currentBet + hand.minRaise, hand.bigBlind), maxRaiseTo)

    return {
        toCall = toCall,
        canCheck = toCall <= 0,
        canCall = toCall > 0,
        canRaise = p.stack > toCall and not p.acted or (p.stack > toCall and p.bet < hand.currentBet),
        isBet = hand.currentBet == 0,
        minRaiseTo = minRaiseTo,
        maxRaiseTo = maxRaiseTo
    }
end

local function apply(t, hand, seat, action, amount, auto, timedOut)
    local p = hand.players[seat]
    local legal = legalOf(hand, p)
    local committed = 0

    if action == ACT.FOLD then
        p.folded = true
    elseif action == ACT.CHECK then
        if not legal.canCheck then
            return false
        end
    elseif action == ACT.CALL then
        if not legal.canCall then
            return false
        end

        committed = pay(p, legal.toCall)
    elseif action == ACT.RAISE or action == ACT.ALL_IN then
        local raiseTo = action == ACT.ALL_IN and legal.maxRaiseTo or math.tointeger(tonumber(amount)) or 0

        if action == ACT.RAISE and (not legal.canRaise or raiseTo < legal.minRaiseTo or raiseTo > legal.maxRaiseTo) then
            return false, m.ERR.INVALID_RAISE
        end

        if action == ACT.ALL_IN and p.stack <= 0 then
            return false
        end

        committed = pay(p, raiseTo - p.bet)

        if p.bet > hand.currentBet then
            local raiseSize = p.bet - hand.currentBet

            if raiseSize >= hand.minRaise then
                hand.minRaise = raiseSize
            end

            hand.currentBet = p.bet

            for otherSeat, other in pairs(hand.players) do
                if otherSeat ~= seat then
                    other.acted = false
                end
            end
        end

        if p.allIn then
            action = ACT.ALL_IN
        end
    else
        return false
    end

    p.acted = true
    p.lastAction = action

    emit(t, EV.ACTION, { seat = seat, action = action, committed = committed, streetBet = p.bet, auto = auto or nil, timedOut = timedOut or nil })

    return true
end

local function bettingRound(t, hand, firstSeat)
    hand.actor = nil

    while true do
        if #activePlayers(hand) <= 1 then
            return
        end

        local seat = nextSeat(t, firstSeat - 1, function(s)
            local p = hand.players[s]
            return p and not p.folded and not p.allIn and (not p.acted or p.bet < hand.currentBet)
        end)

        if not seat then
            return
        end

        local p = hand.players[seat]

        if canActCount(hand) == 1 and p.bet >= hand.currentBet then
            return
        end

        local s = t.seats[seat]
        local timeMs = CFG.HoldemTimeToPlay or 30000

        hand.actor = seat
        hand.pending = nil
        hand.turnEndsAt = GetGameTimer() + timeMs

        if not s or s.left or s.characterId ~= p.characterId then
            local legal = legalOf(hand, p)
            apply(t, hand, seat, legal.canCheck and ACT.CHECK or ACT.FOLD, nil, true)
        else
            emit(t, EV.TURN, { seat = seat, legal = legalOf(hand, p), timeMs = timeMs })

            while not hand.pending and GetGameTimer() < hand.turnEndsAt + 1000 and t.seats[seat] == s and not s.left do
                Wait(100)
            end

            if hand.pending then
                s.missed = 0
            else
                local legal = legalOf(hand, p)

                if t.seats[seat] == s and not s.left then
                    s.missed = (s.missed or 0) + 1
                end

                apply(t, hand, seat, legal.canCheck and ACT.CHECK or ACT.FOLD, nil, true, t.seats[seat] == s and not s.left)
            end
        end

        hand.actor = nil
        hand.pending = nil
        firstSeat = seat % t.seatsCount + 1

        Wait(WAIT.ACTION)
    end
end

local function collectBets(hand)
    for _, p in pairs(hand.players) do
        hand.pot = hand.pot + p.bet
        p.bet = 0
        p.acted = false
    end

    hand.currentBet = 0
    hand.minRaise = hand.bigBlind
end

local function buildPots(hand)
    local levels, seen = {}, {}

    for _, p in pairs(hand.players) do
        if p.total > 0 and not seen[p.total] then
            seen[p.total] = true
            levels[#levels + 1] = p.total
        end
    end

    table.sort(levels)

    local pots, refunds, previous = {}, {}, 0

    for _, level in ipairs(levels) do
        local amount, eligible, contributors, lastContributor = 0, {}, 0, nil

        for seat, p in pairs(hand.players) do
            local part = math.min(p.total, level) - math.min(p.total, previous)

            if part > 0 then
                amount = amount + part
                contributors = contributors + 1
                lastContributor = seat
            end

            if not p.folded and p.total >= level then
                eligible[#eligible + 1] = seat
            end
        end

        if contributors == 1 then
            refunds[lastContributor] = (refunds[lastContributor] or 0) + amount
        elseif amount > 0 then
            if #eligible == 0 then
                eligible = activePlayers(hand)
            end

            table.sort(eligible)
            pots[#pots + 1] = { amount = amount, eligible = eligible }
        end

        previous = level
    end

    return pots, refunds
end

local function award(t, hand, showdown)
    local pots, refunds = buildPots(hand)
    local payouts, potsPayload = {}, {}

    for _, pot in ipairs(pots) do
        local winners, best = {}, -1

        for _, seat in ipairs(pot.eligible) do
            local score = 0

            if showdown then
                local cards = { hand.players[seat].cards[1], hand.players[seat].cards[2] }

                for _, card in ipairs(hand.community) do
                    cards[#cards + 1] = card
                end

                local bestScore = -1

                for a = 1, #cards - 4 do
                    for b = a + 1, #cards - 3 do
                        for c = b + 1, #cards - 2 do
                            for d = c + 1, #cards - 1 do
                                for e = d + 1, #cards do
                                    local s5 = m.EvaluateHoldemHand({ cards[a], cards[b], cards[c], cards[d], cards[e] })

                                    if s5 > bestScore then
                                        bestScore = s5
                                    end
                                end
                            end
                        end
                    end
                end

                score = bestScore
            end

            if score > best then
                best, winners = score, { seat }
            elseif score == best then
                winners[#winners + 1] = seat
            end
        end

        table.sort(winners, function(a, b)
            return (a - hand.button - 1) % t.seatsCount < (b - hand.button - 1) % t.seatsCount
        end)

        local share = pot.amount // #winners
        local rest = pot.amount - share * #winners

        for i, seat in ipairs(winners) do
            payouts[seat] = (payouts[seat] or 0) + share + (i <= rest and 1 or 0)
        end

        potsPayload[#potsPayload + 1] = { amount = pot.amount, winners = winners }
    end

    hand.pot = 0

    for _, p in pairs(hand.players) do
        p.bet = 0
    end

    emit(t, EV.AWARD, { payouts = payouts, refunds = refunds, pots = potsPayload, showdown = showdown or nil, rake = 0 })

    return payouts, refunds
end

local function settle(hand, payouts, refunds)
    for seat, p in pairs(hand.players) do
        local amount = p.stack + (payouts and payouts[seat] or 0) + (refunds and refunds[seat] or 0)
        p.stack = 0

        if amount > 0 then
            local player = SEED.GetPlayer(p.playerId)

            if player and player:GetCharacterId() == p.characterId then
                m.GiveChips(player, amount, 'casino_holdem')
            else
                m.GiveChipsToCharacter(p.characterId, amount, 'casino_holdem')
            end
        end
    end

    hand.settled = true
end

local function dealStreet(t, hand, street, count, runout)
    draw(hand)

    local cards = {}

    for _ = 1, count do
        local card = draw(hand)
        cards[#cards + 1] = card
        hand.community[#hand.community + 1] = card
    end

    hand.street = street
    emit(t, EV.STREET, { street = street, cards = cards, runout = runout or nil })
    Wait(WAIT.STREET)
end

local function playHand(t, seats)
    t.handCount = (t.handCount or 0) + 1

    local hand = {
        id = ('%s:%d'):format(t.id, t.handCount),
        deck = m.ShuffledDeck(52),
        players = {},
        community = {},
        pot = 0,
        currentBet = 0,
        bigBlind = t.stakes.bigBlind,
        minRaise = t.stakes.bigBlind,
        street = STREET.PREFLOP,
        dealt = false
    }

    for _, seat in ipairs(seats) do
        local s = t.seats[seat]
        local player = s and SEED.GetPlayer(s.playerId)

        if player then
            local stack = math.min(m.GetChips(player), t.stakes.maxBuyIn)

            if stack >= t.stakes.bigBlind and m.TakeChips(player, stack, 'casino_holdem_stack') then
                hand.players[seat] = { playerId = s.playerId, characterId = s.characterId, name = s.name, stack = stack, bet = 0, total = 0 }
            end
        end
    end

    local count = 0

    for _ in pairs(hand.players) do
        count = count + 1
    end

    if count < 2 then
        settle(hand)
        return
    end

    t.hand = hand

    local ok, err = pcall(function()
        local inHand = function(s) return hand.players[s] ~= nil end

        hand.button = nextSeat(t, t.button or 0, inHand)
        t.button = hand.button

        if count == 2 then
            hand.sbSeat = hand.button
        else
            hand.sbSeat = nextSeat(t, hand.button, inHand)
        end

        hand.bbSeat = nextSeat(t, hand.sbSeat, inHand)

        local posted = {}
        posted[hand.sbSeat] = pay(hand.players[hand.sbSeat], t.stakes.smallBlind)
        posted[hand.bbSeat] = pay(hand.players[hand.bbSeat], t.stakes.bigBlind)
        hand.currentBet = t.stakes.bigBlind

        emit(t, EV.HAND_START, { button = hand.button, posted = posted })
        Wait(WAIT.HAND_START)

        local order, seat = {}, hand.button

        for _ = 1, count do
            seat = nextSeat(t, seat, inHand)
            order[#order + 1] = seat
        end

        for _, s in ipairs(order) do
            local p = hand.players[s]
            p.cards = { draw(hand), draw(hand) }

            if GetPlayerName(p.playerId) then
                m:EmitClient('holdemHoleCards', p.playerId, t.casinoId, t.index, hand.id, p.cards)
            end
        end

        hand.dealt = true
        emit(t, EV.DEAL, { seats = order })
        Wait(WAIT.DEAL_SEAT * count + 1000)

        bettingRound(t, hand, hand.bbSeat % t.seatsCount + 1)

        local streets = { { STREET.FLOP, 3 }, { STREET.TURN, 1 }, { STREET.RIVER, 1 } }

        for _, st in ipairs(streets) do
            if #activePlayers(hand) <= 1 then
                break
            end

            collectBets(hand)

            local runout = canActCount(hand) <= 1
            dealStreet(t, hand, st[1], st[2], runout)

            if not runout then
                bettingRound(t, hand, hand.button % t.seatsCount + 1)
            end
        end

        collectBets(hand)

        local active = activePlayers(hand)
        local showdown = #active > 1

        if showdown then
            hand.reveals = {}

            local revealOrder = {}

            for _, s in ipairs(order) do
                if hand.players[s] and not hand.players[s].folded then
                    hand.reveals[s] = hand.players[s].cards
                    revealOrder[#revealOrder + 1] = s
                end
            end

            emit(t, EV.SHOWDOWN, { order = revealOrder })
            Wait(1000 + WAIT.SHOWDOWN_SEAT * #revealOrder)
        end

        local payouts, refunds = award(t, hand, showdown)
        settle(hand, payouts, refunds)
        Wait(WAIT.AWARD)
    end)

    if not ok then
        IO.Warn(('casino: holdem %s: %s'):format(t.id, tostring(err)))

        if not hand.settled then
            for _, p in pairs(hand.players) do
                p.stack = p.stack + p.total
            end

            settle(hand)
        end
    end

    t.hand = nil
    emit(t, EV.HAND_END, {})
    Wait(WAIT.HAND_END)

    for seat, s in pairs(t.seats) do
        local player = SEED.GetPlayer(s.playerId)

        if s.left or not player then
            removeSeat(t, seat)
        elseif (s.missed or 0) >= MAX_MISSED_TURNS then
            removeSeat(t, seat, 'afk')
        elseif m.GetChips(player) < t.stakes.bigBlind then
            removeSeat(t, seat, 'chips')
        end
    end

    emit(t, EV.SEATS, {})
end

local function runTable(t)
    m:Thread(function()
        while tables[t.id] == t do
            local seats = eligibleSeats(t)

            if #seats >= 2 then
                if not t.nextHandAt then
                    t.nextHandAt = GetGameTimer() + (CFG.HoldemTimeBeforeStart or 10000)
                    emit(t, EV.SEATS, {})
                elseif GetGameTimer() >= t.nextHandAt then
                    t.nextHandAt = nil
                    playHand(t, seats)
                end
            elseif t.nextHandAt then
                t.nextHandAt = nil
                emit(t, EV.SEATS, {})
            end

            Wait(500)
        end
    end)
end

local function tableOf(casinoId, index)
    local id = ('casino_%s:holdem_%d'):format(casinoId, index)
    local t = tables[id]

    if t then
        return t
    end

    local def, coords = m.GetCasinoTable(casinoId, 'holdemTables', index)
    local event = coords and m.GetTableEvent(id, coords, m.HoldemTableStates.IDLE)

    if not event then
        return nil
    end

    t = {
        id = id,
        casinoId = tostring(casinoId),
        index = index,
        coords = coords,
        event = event,
        stakes = m.GetHoldemStakes(def),
        seatsCount = m.GetHoldemSeatsCount(def),
        seats = {}
    }

    tables[id] = t
    event.data = snapshotOf(t)
    runTable(t)

    return t
end

local function seatOf(playerId)
    local current = m.PlayerSeats[playerId]
    local casinoId, index = current and current.lobbyId:match('^holdem:(.+):(%d+)$')

    if not casinoId then
        return nil
    end

    return tables[('casino_%s:holdem_%s'):format(casinoId, index)], current.seat
end

m:OnNetCb('holdem:joinTable', function(playerId, reply, casinoId, tableIndex)
    local player = SEED.GetPlayer(playerId)
    tableIndex = math.tointeger(tonumber(tableIndex))

    local t = player and tableIndex and tableOf(casinoId, tableIndex)

    if not t then
        return reply(m.ERR.UNAVAILABLE)
    end

    if not m.IsNear(player, t.coords, 8.0) then
        return reply(m.ERR.GENERIC)
    end

    if m.GetChips(player) < t.stakes.minBuyIn then
        return reply(m.ERR.TABLE_CHIPS)
    end

    local seat
    local lobbySeats = m.GetLobbyPlayers(lobbyIdOf(t.casinoId, t.index))

    for i = 1, t.seatsCount do
        if not t.seats[i] and not lobbySeats[i] and not (t.hand and t.hand.players[i]) then
            seat = m.TakeSeat(lobbyIdOf(t.casinoId, t.index), playerId, t.seatsCount, i)

            if seat then
                break
            end
        end
    end

    if not seat then
        return reply(m.ERR.SEAT_TAKEN)
    end

    t.seats[seat] = { playerId = playerId, characterId = player:GetCharacterId(), name = player:GetName(), missed = 0 }

    reply(nil, seat)
    emit(t, EV.SEATS, {})
end)

m:OnNetCb('holdem:action', function(playerId, reply, action, amount)
    local t, seat = seatOf(playerId)
    local hand = t and t.hand

    action = tonumber(action)

    if not hand or hand.actor ~= seat or hand.pending then
        return reply(m.ERR.NOT_YOUR_TURN)
    end

    local p = hand.players[seat]

    if not p or p.playerId ~= playerId then
        return reply(m.ERR.NOT_YOUR_TURN)
    end

    local ok, err = apply(t, hand, seat, action, amount)

    if not ok then
        return reply(err or m.ERR.INVALID_ACTION)
    end

    hand.pending = true
    reply(nil)
end)

m:OnNet('holdemCardsGesture', function(playerId, gesture)
    local t, seat = seatOf(playerId)
    gesture = tonumber(gesture)

    if not t or not t.hand or not t.hand.players[seat] or (gesture ~= m.HoldemCardGestures.PICKUP and gesture ~= m.HoldemCardGestures.PUT_DOWN) then
        return
    end

    t.event:SendEvent('holdem:gesture', t.casinoId, t.index, t.hand.id, seat, gesture)
end)

m:OnLobbyLeft('holdem:', function(playerId, seat, lobbyId)
    local casinoId, index = lobbyId:match('^holdem:(.+):(%d+)$')
    local t = casinoId and tables[('casino_%s:holdem_%s'):format(casinoId, index)]
    local s = t and t.seats[seat]

    if not s or s.playerId ~= playerId then
        return
    end

    if t.hand and t.hand.players[seat] and not t.hand.settled then
        s.left = true
    else
        t.seats[seat] = nil
    end

    emit(t, EV.SEATS, {})
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(5000)

        for casinoId, casino in pairs(m.GetEditorRecords('casinos')) do
            for i = 1, #(type(casino.holdemTables) == 'table' and casino.holdemTables or {}) do
                tableOf(casinoId, i)
            end
        end
    end)
end)
