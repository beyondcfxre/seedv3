--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Monopoly = {}

local PHASES <const> = m.MonopolyPhases
local ACTIONS <const> = m.MonopolyActions
local EVENTS <const> = m.MonopolyEvents
local DECKS <const> = m.MonopolyDecks
local ERRORS <const> = m.MonopolyErrors
local SQUARES <const> = m.MonopolySquares
local CARDS <const> = m.MonopolyCards

local JAIL_SQUARE <const> = 10
local HOTEL <const> = 5
local MAX_JAIL_TURNS <const> = 3

function Monopoly.LoadData(raw)
    local data = table.clone(raw)

    data.squares = {}
    data.groups = {}

    for i, square in ipairs(raw.squares) do
        local copy = table.clone(square)
        copy.type = SQUARES[square.type]
        data.squares[i] = copy

        if copy.group then
            data.groups[copy.group] = data.groups[copy.group] or {}
            table.insert(data.groups[copy.group], i - 1)
        end
    end

    for _, deck in ipairs({ "chance", "chest" }) do
        data[deck] = {}

        for i, card in ipairs(raw[deck]) do
            local copy = table.clone(card)
            copy.action = CARDS[card.action]
            data[deck][i] = copy
        end
    end

    return data
end

local function shuffled(count, rng)
    local order = {}

    for i = 1, count do
        order[i] = i
    end

    for i = count, 2, -1 do
        local j = rng(1, i)
        order[i], order[j] = order[j], order[i]
    end

    return order
end

function Monopoly.New(data, players, rng)
    local state = {
        players = {},
        current = 1,
        phase = PHASES.ROLL,
        dice = { 0, 0 },
        doubles = 0,
        owners = {},
        houses = {},
        mortgaged = {},
        bankHouses = data.maxHouses,
        bankHotels = data.maxHotels,
        decks = {
            [DECKS.CHANCE] = { order = shuffled(#data.chance, rng), next = 1, held = {} },
            [DECKS.CHEST] = { order = shuffled(#data.chest, rng), next = 1, held = {} },
        },
    }

    for i = 1, 40 do
        state.owners[i] = 0
        state.houses[i] = 0
        state.mortgaged[i] = false
    end

    for i, player in ipairs(players) do
        state.players[i] = {
            id = player.id,
            name = player.name,
            money = data.startMoney,
            pos = 0,
            jailTurns = 0,
            inJail = false,
            jailCards = {},
            bankrupt = false,
        }
    end

    return state
end

local function owner(state, square)
    return state.owners[square + 1]
end

function Monopoly.OwnsGroup(state, data, playerIndex, group)
    for _, square in ipairs(data.groups[group]) do
        if owner(state, square) ~= playerIndex then
            return false
        end
    end

    return true
end

local function countOwned(state, data, playerIndex, squareType)
    local count = 0

    for i, square in ipairs(data.squares) do
        if square.type == squareType and state.owners[i] == playerIndex then
            count += 1
        end
    end

    return count
end

function Monopoly.Rent(state, data, square, diceTotal, multiplier)
    local def = data.squares[square + 1]
    local holder = owner(state, square)

    if holder == 0 or state.mortgaged[square + 1] then
        return 0
    end

    if def.type == SQUARES.PROPERTY then
        local houses = state.houses[square + 1]

        if houses > 0 then
            return def.rent[houses + 1]
        end

        return def.rent[1] * (Monopoly.OwnsGroup(state, data, holder, def.group) and 2 or 1)
    end

    if def.type == SQUARES.STATION then
        return data.stationRent[countOwned(state, data, holder, SQUARES.STATION)] * (multiplier or 1)
    end

    if def.type == SQUARES.UTILITY then
        local factor = multiplier or data.utilityMultiplier[countOwned(state, data, holder, SQUARES.UTILITY)]
        return diceTotal * factor
    end

    return 0
end

local function activePlayers(state)
    local list = {}

    for i, player in ipairs(state.players) do
        if not player.bankrupt then
            list[#list + 1] = i
        end
    end

    return list
end

local function addMoney(state, events, playerIndex, delta)
    state.players[playerIndex].money += delta
    events[#events + 1] = { type = EVENTS.MONEY, player = playerIndex, delta = delta }
end

local function charge(state, events, playerIndex, amount, creditor)
    local player = state.players[playerIndex]

    if amount <= 0 then
        return true
    end

    if player.money >= amount then
        addMoney(state, events, playerIndex, -amount)

        if creditor and creditor > 0 then
            addMoney(state, events, creditor, amount)
        end

        return true
    end

    state.debt = { amount = amount, creditor = creditor or 0, resume = state.phase }
    state.phase = PHASES.DEBT

    return false
end

local function sendToJail(state, events, playerIndex)
    local player = state.players[playerIndex]

    events[#events + 1] = { type = EVENTS.JAIL, player = playerIndex, from = player.pos }
    player.pos = JAIL_SQUARE
    player.inJail = true
    player.jailTurns = 0
    state.doubles = 0
    state.phase = PHASES.END_TURN
end

local land

local function moveTo(state, data, events, playerIndex, target, collectGo, rentMultiplier)
    local player = state.players[playerIndex]
    local from = player.pos

    if collectGo and target < from then
        addMoney(state, events, playerIndex, data.goSalary)
    end

    player.pos = target
    events[#events + 1] = { type = EVENTS.MOVE, player = playerIndex, from = from, to = target }

    land(state, data, events, playerIndex, rentMultiplier)
end

local function nearest(data, from, squareType)
    for step = 1, 40 do
        local square = (from + step) % 40

        if data.squares[square + 1].type == squareType then
            return square
        end
    end
end

local function drawCard(state, data, events, playerIndex, deckId)
    local deck = state.decks[deckId]
    local cards = deckId == DECKS.CHANCE and data.chance or data.chest
    local index

    repeat
        index = deck.order[deck.next]
        deck.next = deck.next % #deck.order + 1
    until not deck.held[index]

    local card = cards[index]
    local player = state.players[playerIndex]

    events[#events + 1] = { type = EVENTS.CARD, player = playerIndex, deck = deckId, card = index }

    if card.action == CARDS.MOVE_TO then
        moveTo(state, data, events, playerIndex, card.to, true)
    elseif card.action == CARDS.NEAREST_STATION then
        moveTo(state, data, events, playerIndex, nearest(data, player.pos, SQUARES.STATION), true, 2)
    elseif card.action == CARDS.NEAREST_UTILITY then
        moveTo(state, data, events, playerIndex, nearest(data, player.pos, SQUARES.UTILITY), true, 10)
    elseif card.action == CARDS.MONEY then
        if card.amount >= 0 then
            addMoney(state, events, playerIndex, card.amount)
        else
            charge(state, events, playerIndex, -card.amount)
        end
    elseif card.action == CARDS.JAIL_CARD then
        deck.held[index] = true
        table.insert(player.jailCards, { deck = deckId, card = index })
    elseif card.action == CARDS.BACK then
        moveTo(state, data, events, playerIndex, (player.pos - card.amount) % 40, false)
    elseif card.action == CARDS.JAIL then
        sendToJail(state, events, playerIndex)
    elseif card.action == CARDS.REPAIRS then
        local total = 0

        for i = 1, 40 do
            if state.owners[i] == playerIndex then
                local houses = state.houses[i]
                total += houses == HOTEL and card.hotel or houses * card.house
            end
        end

        charge(state, events, playerIndex, total)
    elseif card.action == CARDS.PAY_EACH then
        local others = #activePlayers(state) - 1

        if charge(state, events, playerIndex, card.amount * others) then
            for _, other in ipairs(activePlayers(state)) do
                if other ~= playerIndex then
                    addMoney(state, events, other, card.amount)
                end
            end
        else
            state.debt.each = card.amount
        end
    elseif card.action == CARDS.COLLECT_EACH then
        for _, other in ipairs(activePlayers(state)) do
            if other ~= playerIndex then
                local paid = math.min(card.amount, math.max(state.players[other].money, 0))

                addMoney(state, events, other, -paid)
                addMoney(state, events, playerIndex, paid)
            end
        end
    end
end

land = function(state, data, events, playerIndex, rentMultiplier)
    local player = state.players[playerIndex]
    local square = player.pos
    local def = data.squares[square + 1]
    local t = def.type

    if t == SQUARES.PROPERTY or t == SQUARES.STATION or t == SQUARES.UTILITY then
        local holder = owner(state, square)

        if holder == 0 then
            state.phase = PHASES.BUY
            return
        end

        if holder ~= playerIndex then
            local rent = Monopoly.Rent(state, data, square, state.dice[1] + state.dice[2], rentMultiplier)
            charge(state, events, playerIndex, rent, holder)
        end
    elseif t == SQUARES.TAX then
        charge(state, events, playerIndex, def.amount)
    elseif t == SQUARES.CHANCE then
        drawCard(state, data, events, playerIndex, DECKS.CHANCE)
    elseif t == SQUARES.CHEST then
        drawCard(state, data, events, playerIndex, DECKS.CHEST)
    elseif t == SQUARES.GO_TO_JAIL then
        sendToJail(state, events, playerIndex)
    end
end

local function afterLanding(state)
    if state.phase == PHASES.BUY or state.phase == PHASES.DEBT or state.phase == PHASES.OVER then
        return
    end

    local player = state.players[state.current]

    if state.phase ~= PHASES.END_TURN and state.doubles > 0 and not player.inJail then
        state.phase = PHASES.ROLL
    else
        state.phase = PHASES.END_TURN
    end
end

local function nextTurn(state)
    local count = #state.players
    local index = state.current

    repeat
        index = index % count + 1
    until not state.players[index].bankrupt

    state.current = index
    state.doubles = 0
    state.phase = PHASES.ROLL
end

local function roll(state, data, events, playerIndex, rng)
    local d1, d2 = rng(1, 6), rng(1, 6)
    local player = state.players[playerIndex]
    local double = d1 == d2

    state.dice = { d1, d2 }
    events[#events + 1] = { type = EVENTS.DICE, player = playerIndex, dice = { d1, d2 } }
    state.phase = PHASES.ROLL

    if player.inJail then
        player.jailTurns += 1

        if double then
            player.inJail = false
            player.jailTurns = 0
        elseif player.jailTurns >= MAX_JAIL_TURNS then
            player.inJail = false
            player.jailTurns = 0

            if not charge(state, events, playerIndex, data.jailFine) then
                state.debt.pendingMove = d1 + d2
                return
            end
        else
            state.phase = PHASES.END_TURN
            return
        end

        state.doubles = 0
        moveTo(state, data, events, playerIndex, (player.pos + d1 + d2) % 40, true)
        state.phase = state.phase == PHASES.ROLL and PHASES.END_TURN or state.phase
        return
    end

    state.doubles = double and state.doubles + 1 or 0

    if state.doubles >= 3 then
        sendToJail(state, events, playerIndex)
        return
    end

    moveTo(state, data, events, playerIndex, (player.pos + d1 + d2) % 40, true)
    afterLanding(state)
end

function Monopoly.CanBuild(state, data, playerIndex, square)
    local def = data.squares[square + 1]
    if not def or def.type ~= SQUARES.PROPERTY or owner(state, square) ~= playerIndex then
        return false
    end

    if not Monopoly.OwnsGroup(state, data, playerIndex, def.group) then
        return false
    end

    local houses = state.houses[square + 1]
    if houses >= HOTEL then
        return false
    end

    for _, other in ipairs(data.groups[def.group]) do
        if state.mortgaged[other + 1] or state.houses[other + 1] < houses then
            return false
        end
    end

    if houses == 4 then
        return state.bankHotels > 0
    end

    return state.bankHouses > 0
end

function Monopoly.CanSell(state, data, playerIndex, square)
    local def = data.squares[square + 1]
    if not def or def.type ~= SQUARES.PROPERTY or owner(state, square) ~= playerIndex then
        return false
    end

    local houses = state.houses[square + 1]
    if houses == 0 then
        return false
    end

    if houses == HOTEL and state.bankHouses < 4 then
        return false
    end

    for _, other in ipairs(data.groups[def.group]) do
        if state.houses[other + 1] > houses then
            return false
        end
    end

    return true
end

function Monopoly.CanMortgage(state, data, playerIndex, square)
    local def = data.squares[square + 1]
    if not def or not def.price or owner(state, square) ~= playerIndex or state.mortgaged[square + 1] then
        return false
    end

    if def.group then
        for _, other in ipairs(data.groups[def.group]) do
            if state.houses[other + 1] > 0 then
                return false
            end
        end
    end

    return true
end

function Monopoly.UnmortgageCost(data, square)
    return math.ceil(data.squares[square + 1].price / 2 * 1.1)
end

local function bankrupt(state, events, playerIndex, creditor)
    local player = state.players[playerIndex]

    player.bankrupt = true

    if creditor > 0 then
        addMoney(state, events, creditor, math.max(player.money, 0))
    end

    player.money = 0

    for i = 1, 40 do
        if state.owners[i] == playerIndex then
            local houses = state.houses[i]

            if houses == HOTEL then
                state.bankHotels += 1
            else
                state.bankHouses += houses
            end

            state.houses[i] = 0
            state.owners[i] = creditor

            if creditor == 0 then
                state.mortgaged[i] = false
            end
        end
    end

    for _, held in ipairs(player.jailCards) do
        state.decks[held.deck].held[held.card] = nil
    end

    player.jailCards = {}
    events[#events + 1] = { type = EVENTS.BANKRUPT, player = playerIndex, creditor = creditor }

    local alive = activePlayers(state)

    if #alive <= 1 then
        state.phase = PHASES.OVER
        state.winner = alive[1]
        events[#events + 1] = { type = EVENTS.WINNER, player = alive[1] }
        return
    end

    if state.current == playerIndex then
        state.debt = nil
        nextTurn(state)
    end
end

function Monopoly.Leave(state, playerIndex)
    local events = {}

    if state.phase == PHASES.OVER or state.players[playerIndex].bankrupt then
        return events
    end

    if state.debt and state.debt.creditor == playerIndex then
        state.debt.creditor = 0
    end

    bankrupt(state, events, playerIndex, 0)

    return events
end

function Monopoly.Act(state, data, playerIndex, action, arg, rng)
    local events = {}
    local player = state.players[playerIndex]
    local phase = state.phase

    if not player or player.bankrupt or phase == PHASES.OVER then
        return false, ERRORS.WRONG_PHASE
    end

    local isTurn = state.current == playerIndex

    if action == ACTIONS.ROLL then
        if not isTurn then return false, ERRORS.NOT_YOUR_TURN end
        if phase ~= PHASES.ROLL then return false, ERRORS.WRONG_PHASE end

        roll(state, data, events, playerIndex, rng)
    elseif action == ACTIONS.BUY then
        if not isTurn or phase ~= PHASES.BUY then return false, ERRORS.WRONG_PHASE end

        local square = player.pos
        local price = data.squares[square + 1].price
        if player.money < price then return false, ERRORS.NOT_ENOUGH_MONEY end

        addMoney(state, events, playerIndex, -price)
        state.owners[square + 1] = playerIndex
        events[#events + 1] = { type = EVENTS.BUY, player = playerIndex, square = square }
        state.phase = PHASES.ROLL
        afterLanding(state)
    elseif action == ACTIONS.DECLINE then
        if not isTurn or phase ~= PHASES.BUY then return false, ERRORS.WRONG_PHASE end

        state.phase = PHASES.ROLL
        afterLanding(state)
    elseif action == ACTIONS.END_TURN then
        if not isTurn then return false, ERRORS.NOT_YOUR_TURN end
        if phase ~= PHASES.END_TURN then return false, ERRORS.WRONG_PHASE end

        nextTurn(state)
    elseif action == ACTIONS.BUILD then
        if not isTurn or phase == PHASES.BUY or phase == PHASES.DEBT then return false, ERRORS.WRONG_PHASE end
        if not Monopoly.CanBuild(state, data, playerIndex, arg) then return false, ERRORS.CANNOT_BUILD end

        local cost = data.squares[arg + 1].house
        if player.money < cost then return false, ERRORS.NOT_ENOUGH_MONEY end

        addMoney(state, events, playerIndex, -cost)

        if state.houses[arg + 1] == 4 then
            state.bankHouses += 4
            state.bankHotels -= 1
        else
            state.bankHouses -= 1
        end

        state.houses[arg + 1] += 1
        events[#events + 1] = { type = EVENTS.HOUSES, square = arg, houses = state.houses[arg + 1] }
    elseif action == ACTIONS.SELL_HOUSE then
        if not isTurn and phase ~= PHASES.DEBT then return false, ERRORS.NOT_YOUR_TURN end
        if not Monopoly.CanSell(state, data, playerIndex, arg) then return false, ERRORS.CANNOT_SELL end

        if state.houses[arg + 1] == HOTEL then
            state.bankHotels += 1
            state.bankHouses -= 4
        else
            state.bankHouses += 1
        end

        state.houses[arg + 1] -= 1
        addMoney(state, events, playerIndex, data.squares[arg + 1].house // 2)
        events[#events + 1] = { type = EVENTS.HOUSES, square = arg, houses = state.houses[arg + 1] }
    elseif action == ACTIONS.MORTGAGE then
        if not Monopoly.CanMortgage(state, data, playerIndex, arg) then return false, ERRORS.CANNOT_MORTGAGE end

        state.mortgaged[arg + 1] = true
        addMoney(state, events, playerIndex, data.squares[arg + 1].price // 2)
        events[#events + 1] = { type = EVENTS.MORTGAGE, square = arg, mortgaged = true }
    elseif action == ACTIONS.UNMORTGAGE then
        if phase == PHASES.DEBT or owner(state, arg) ~= playerIndex or not state.mortgaged[arg + 1] then
            return false, ERRORS.CANNOT_MORTGAGE
        end

        local cost = Monopoly.UnmortgageCost(data, arg)
        if player.money < cost then return false, ERRORS.NOT_ENOUGH_MONEY end

        state.mortgaged[arg + 1] = false
        addMoney(state, events, playerIndex, -cost)
        events[#events + 1] = { type = EVENTS.MORTGAGE, square = arg, mortgaged = false }
    elseif action == ACTIONS.PAY_JAIL or action == ACTIONS.USE_JAIL_CARD then
        if not isTurn or phase ~= PHASES.ROLL or not player.inJail then return false, ERRORS.WRONG_PHASE end

        if action == ACTIONS.PAY_JAIL then
            if player.money < data.jailFine then return false, ERRORS.NOT_ENOUGH_MONEY end

            addMoney(state, events, playerIndex, -data.jailFine)
        else
            local held = table.remove(player.jailCards)
            if not held then return false, ERRORS.NO_JAIL_CARD end

            state.decks[held.deck].held[held.card] = nil
        end

        player.inJail = false
        player.jailTurns = 0
    elseif action == ACTIONS.PAY_DEBT then
        local debt = state.debt
        if phase ~= PHASES.DEBT or not isTurn then return false, ERRORS.WRONG_PHASE end
        if player.money < debt.amount then return false, ERRORS.NOT_ENOUGH_MONEY end

        state.debt = nil
        state.phase = debt.resume
        addMoney(state, events, playerIndex, -debt.amount)

        if debt.creditor > 0 then
            addMoney(state, events, debt.creditor, debt.amount)
        end

        for _, other in ipairs(debt.each and activePlayers(state) or {}) do
            if other ~= playerIndex then
                addMoney(state, events, other, debt.each)
            end
        end

        if debt.pendingMove then
            moveTo(state, data, events, playerIndex, (player.pos + debt.pendingMove) % 40, true)
            state.phase = state.phase == PHASES.ROLL and PHASES.END_TURN or state.phase
        else
            afterLanding(state)
        end
    elseif action == ACTIONS.BANKRUPT then
        if phase ~= PHASES.DEBT or not isTurn then return false, ERRORS.WRONG_PHASE end

        bankrupt(state, events, playerIndex, state.debt.creditor)
    else
        return false, ERRORS.WRONG_PHASE
    end

    return true, events
end

m.Monopoly = Monopoly
