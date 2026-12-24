--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Monopoly = m.Monopoly
local Geometry = m.MonopolyGeometry
local PHASES <const> = m.MonopolyPhases
local ACTIONS <const> = m.MonopolyActions
local EVENTS <const> = m.MonopolyEvents
local SQUARES <const> = m.MonopolySquares

local STEP_DURATION <const> = 230
local DICE_ZOOM <const> = 0.8
local TOKEN_ZOOM <const> = 0.7
local FOCUS_PULL <const> = 0.6
local DICE_DURATION <const> = 900
local DICE_HALF <const> = 0.008
local LOG_SIZE <const> = 6
local SEAT_SIDES <const> = { 0.0, 90.0, 180.0, -90.0, 45.0, -135.0 }
local DIE_FACES <const> = m.DIE_FACES
local HOVER_COLOR <const> = { 255, 255, 255, 45 }
local SQUARE_TYPES <const> = {
    [SQUARES.GO] = "go",
    [SQUARES.PROPERTY] = "property",
    [SQUARES.STATION] = "station",
    [SQUARES.UTILITY] = "utility",
    [SQUARES.CHANCE] = "chance",
    [SQUARES.CHEST] = "chest",
    [SQUARES.TAX] = "tax",
    [SQUARES.JAIL] = "jail",
    [SQUARES.PARKING] = "parking",
    [SQUARES.GO_TO_JAIL] = "goToJail",
}
local HUD_ACTIONS <const> = {
    roll = ACTIONS.ROLL,
    buy = ACTIONS.BUY,
    decline = ACTIONS.DECLINE,
    endTurn = ACTIONS.END_TURN,
    payJail = ACTIONS.PAY_JAIL,
    useCard = ACTIONS.USE_JAIL_CARD,
    payDebt = ACTIONS.PAY_DEBT,
    bankrupt = ACTIONS.BANKRUPT,
    build = ACTIONS.BUILD,
    sell = ACTIONS.SELL_HOUSE,
    mortgage = ACTIONS.MORTGAGE,
    unmortgage = ACTIONS.UNMORTGAGE,
}

local TOKEN_MODELS <const> = { "sd_bg_token_red", "sd_bg_token_blue", "sd_bg_token_green", "sd_bg_token_yellow", "sd_bg_token_purple", "sd_bg_token_orange" }
local HOUSE_MODEL <const> = "sd_bg_house"
local HOTEL_MODEL <const> = "sd_bg_hotel"
local DICE_MODEL <const> = "sd_bg_dice"

local game = m.Game(m.GameTypes.MONOPOLY)

local ERROR_KEYS <const> = {
    [m.MonopolyErrors.NOT_YOUR_TURN] = "boardgames_err_not_your_turn",
    [m.MonopolyErrors.WRONG_PHASE] = "boardgames_mono_err_wrong_phase",
    [m.MonopolyErrors.NOT_ENOUGH_MONEY] = "boardgames_mono_err_money",
    [m.MonopolyErrors.CANNOT_BUILD] = "boardgames_mono_err_build",
    [m.MonopolyErrors.CANNOT_SELL] = "boardgames_mono_err_sell",
    [m.MonopolyErrors.CANNOT_MORTGAGE] = "boardgames_mono_err_mortgage",
    [m.MonopolyErrors.NO_JAIL_CARD] = "boardgames_mono_err_jail_card",
}

local data = m.GetMonopolyData

local function playerName(tbl, index)
    local player = tbl.shown.players[index]

    return player and tbl:SeatName(player.id) or "?"
end

local function tokenSpots(state)
    local spots = {}
    local bySquare = {}
    local jailed = 0

    for index, player in ipairs(state.players) do
        if not player.bankrupt then
            if player.inJail then
                jailed += 1
                spots[index] = { pos = Geometry.JailSpot(jailed), heading = -90.0 }
            else
                bySquare[player.pos] = bySquare[player.pos] or {}
                table.insert(bySquare[player.pos], index)
            end
        end
    end

    for square, indexes in pairs(bySquare) do
        for slot, index in ipairs(indexes) do
            local pos, heading = Geometry.TokenSpot(square, slot, #indexes)
            spots[index] = { pos = pos, heading = heading }
        end
    end

    return spots
end

local function tokenKey(index)
    return "token:" .. index
end

local function diceKey(index)
    return "dice:" .. index
end

local function renderState(tbl, state)
    local set = tbl.pieces
    local wanted = {}

    if state then
        for index, spot in pairs(tokenSpots(state)) do
            wanted[tokenKey(index)] = { model = TOKEN_MODELS[state.players[index].id], pos = spot.pos, heading = spot.heading }
        end

        for i = 1, 40 do
            local houses = state.houses[i]

            if houses == 5 then
                local pos, heading = Geometry.HouseSpot(i - 1, 2.5)
                wanted["hotel:" .. i] = { model = HOTEL_MODEL, pos = pos, heading = heading }
            else
                for h = 1, houses do
                    local pos, heading = Geometry.HouseSpot(i - 1, h)
                    wanted[("house:%d:%d"):format(i, h)] = { model = HOUSE_MODEL, pos = pos, heading = heading }
                end
            end
        end
    end

    for key, piece in pairs(wanted) do
        local current = set:Get(key)

        if not (current and current.moving and current.model == piece.model) then
            set:Spawn(key, piece.model, piece.pos, piece.heading)
        end
    end

    for _, key in ipairs(set:Keys()) do
        if not wanted[key] and not key:find("^dice:") then
            set:Remove(key)
        end
    end

    for i = 1, 2 do
        if not set:Get(diceKey(i)) then
            local face = state and state.dice[i] > 0 and state.dice[i] or i

            set:Spawn(diceKey(i), DICE_MODEL, Geometry.DiceSpot(i) + vec3(0.0, 0.0, DICE_HALF), 0.0, DIE_FACES[face])
        end
    end
end

local function focus(tbl, pos, zoom, heading)
    if m.activeTable == tbl then
        m.View.Focus(pos.x * FOCUS_PULL, pos.y * FOCUS_PULL, zoom, heading and -heading)
    end
end

local function rollDice(tbl, dice)
    local set = tbl.pieces

    for i = 1, 2 do
        local rest = Geometry.DiceSpot(i) + vec3(0.0, 0.0, DICE_HALF)

        set:Roll(diceKey(i), rest, DIE_FACES[dice[i]], DICE_DURATION, rest + vec3(-0.12 + i * 0.03, -0.12, 0.08))
    end

    focus(tbl, vec2(0.0, 0.0), DICE_ZOOM)
    m.PlayTableSound(tbl, "dice_roll")
    Wait(DICE_DURATION + 100)
end

local function walkToken(tbl, index, from, to)
    local set = tbl.pieces
    local key = tokenKey(index)

    if not set:Get(key) then
        return
    end

    local steps = (to - from) % 40

    if steps == 0 or steps > 12 then
        local pos, heading = Geometry.TokenSpot(to, 1, 1)

        focus(tbl, pos, TOKEN_ZOOM, heading)
        set:Move(key, pos, heading, 700, 0.06)
        Wait(720)
        m.PlayTableSound(tbl, "token_step")
        return
    end

    for step = 1, steps do
        local pos, heading = Geometry.TokenSpot((from + step) % 40, 1, 1)

        focus(tbl, pos, TOKEN_ZOOM, heading)
        set:Move(key, pos, heading, STEP_DURATION, 0.02)
        Wait(STEP_DURATION + 15)
        m.PlayTableSound(tbl, "token_step", 0.35)
    end
end

local function addLog(tbl, kind, playerIndex, text, detail)
    local player = tbl.shown.players[playerIndex]

    tbl.log = tbl.log or {}
    table.insert(tbl.log, 1, {
        kind = kind,
        token = player and player.id,
        text = (text:gsub("~%a~(.-)~s~", "**%1**"):gsub("~%a~", "")),
        detail = detail,
    })
    tbl.log[LOG_SIZE + 1] = nil

    if m.activeTable == tbl then
        m.PushHud(tbl)
    else
        GAME.Notification(detail and ("%s~n~%s"):format(text, detail) or text)
    end
end

local function deckName(deck)
    local squareType = deck == m.MonopolyDecks.CHANCE and SQUARES.CHANCE or SQUARES.CHEST

    for _, square in ipairs(data().squares) do
        if square.type == squareType then
            return square.name
        end
    end
end

local function isPayment(event, other)
    return other and event.type == EVENTS.MONEY and other.type == EVENTS.MONEY and event.player ~= other.player and event.delta == -other.delta
end

local function playEvent(tbl, event)
    local t = event.type

    if t == EVENTS.DICE then
        rollDice(tbl, event.dice)
    elseif t == EVENTS.MOVE then
        walkToken(tbl, event.player, event.from, event.to)
    elseif t == EVENTS.JAIL then
        focus(tbl, Geometry.JailSpot(1), TOKEN_ZOOM, -90.0)
        tbl.pieces:Move(tokenKey(event.player), Geometry.JailSpot(1), -90.0, 700, 0.08)
        addLog(tbl, "jail", event.player, i18n("boardgames_mono_jail", playerName(tbl, event.player)))
        Wait(720)
    elseif t == EVENTS.CARD then
        local card = (event.deck == m.MonopolyDecks.CHANCE and data().chance or data().chest)[event.card]

        addLog(tbl, "card", event.player, i18n("boardgames_mono_card", playerName(tbl, event.player), deckName(event.deck)), card.text)
        Wait(1200)
    elseif t == EVENTS.BUY then
        addLog(tbl, "buy", event.player, i18n("boardgames_mono_bought", playerName(tbl, event.player), data().squares[event.square + 1].name))
    elseif t == EVENTS.BANKRUPT then
        addLog(tbl, "bankrupt", event.player, i18n("boardgames_mono_bankrupt", playerName(tbl, event.player)))
    end
end

local function runQueue(tbl)
    if tbl.playing then
        return
    end

    tbl.playing = true

    CreateThread(function()
        while #tbl.queue > 0 do
            local item = table.remove(tbl.queue, 1)

            local events = item.events or {}
            local i = 1

            while i <= #events do
                local event, other = events[i], events[i + 1]

                if isPayment(event, other) then
                    local payer, payee = event, other

                    if payer.delta > 0 then
                        payer, payee = other, event
                    end

                    addLog(tbl, "pay", payer.player, i18n("boardgames_mono_paid", playerName(tbl, payer.player), -payer.delta, playerName(tbl, payee.player)))
                    i += 2
                else
                    playEvent(tbl, event)
                    i += 1
                end
            end

            if not DoesEntityExist(tbl.entity) then
                break
            end

            tbl.shown = item.state or tbl.shown
            renderState(tbl, item.state)
        end

        tbl.playing = false
        m.PushHud(tbl)
    end)
end

local function hoveredSquare(point)
    if not point then
        return nil
    end

    local best, bestDistance

    for square = 0, 39 do
        local center = Geometry.Square(square)
        local distance = #(vec2(center.x, center.y) - vec2(point.x, point.y))

        if not bestDistance or distance < bestDistance then
            best, bestDistance = square, distance
        end
    end

    return bestDistance < 0.035 and best or nil
end

local function squareHud(tbl, state, square)
    local def = data().squares[square + 1]
    local owner = state.owners[square + 1]
    local info = {
        index = square,
        name = def.name,
        type = SQUARE_TYPES[def.type],
        groupColor = def.group and data().colors[def.group],
        price = def.price,
        houses = state.houses[square + 1],
        mortgaged = state.mortgaged[square + 1],
        houseCost = def.house,
        tax = def.type == SQUARES.TAX and def.amount or nil,
    }

    if owner > 0 then
        info.owner = playerName(tbl, owner)
        info.rent = def.type == SQUARES.PROPERTY and Monopoly.Rent(state, data(), square, 7) or nil
    elseif def.type == SQUARES.PROPERTY then
        info.rent = def.rent[1]
    end

    return info
end

local function offerHud(tbl, state, index)
    local square = state.players[index].pos
    local info = squareHud(tbl, state, square)
    local group = data().squares[square + 1].group

    if group then
        info.groupSize, info.groupOwned = 0, 0

        for i, def in ipairs(data().squares) do
            if def.group == group then
                info.groupSize += 1
                info.groupOwned += state.owners[i] == index and 1 or 0
            end
        end
    end

    return info
end

local function turnActions(state, index)
    local player = state.players[index]
    local phase = state.phase

    if state.current ~= index or player.bankrupt then
        return {}
    end

    if phase == PHASES.ROLL then
        local actions = { { id = "roll" } }

        if player.inJail then
            actions[#actions + 1] = { id = "payJail", amount = data().jailFine }

            if #player.jailCards > 0 then
                actions[#actions + 1] = { id = "useCard" }
            end
        end

        return actions
    end

    if phase == PHASES.BUY then
        return { { id = "buy", amount = data().squares[player.pos + 1].price }, { id = "decline" } }
    end

    if phase == PHASES.END_TURN then
        return { { id = "endTurn" } }
    end

    if phase == PHASES.DEBT then
        return { { id = "payDebt", amount = state.debt.amount }, { id = "bankrupt" } }
    end

    return {}
end

local function propertiesHud(state, index, running)
    local properties = {}
    local player = state.players[index]
    local isTurn = running and state.current == index
    local inDebt = state.phase == PHASES.DEBT
    local canBuildNow = isTurn and state.phase ~= PHASES.BUY and not inDebt

    for i = 1, 40 do
        if state.owners[i] == index then
            local square = i - 1
            local def = data().squares[i]

            properties[#properties + 1] = {
                square = square,
                name = def.name,
                groupColor = def.group and data().colors[def.group],
                houses = state.houses[i],
                mortgaged = state.mortgaged[i],
                houseCost = def.house,
                canBuild = canBuildNow and Monopoly.CanBuild(state, data(), index, square) and player.money >= def.house,
                canSell = running and (isTurn or inDebt) and Monopoly.CanSell(state, data(), index, square),
                canMortgage = running and Monopoly.CanMortgage(state, data(), index, square),
                canUnmortgage = running and state.mortgaged[i] and not inDebt and player.money >= Monopoly.UnmortgageCost(data(), square),
            }
        end
    end

    return properties
end

local function myIndex(state, seat)
    for index, player in ipairs(state.players) do
        if player.id == seat then
            return index
        end
    end
end

game:Define("ErrorKey", function(code)
    return ERROR_KEYS[code]
end)

game:Define("ViewSide", function(_, seat)
    return SEAT_SIDES[seat] or 0.0, 1.0
end)

game:Define("Load", function(tbl)
    tbl.queue = {}
end)

game:Define("Unload", function(tbl)
    tbl.queue = {}
end)

game:Define("Update", function(tbl, snapshot, event)
    local state = snapshot.running and snapshot.state or (event and event.finished and tbl.latest) or nil

    tbl.latest = state

    if not snapshot.running and not (event and event.finished) then
        tbl.queue = {}
        tbl.shown = nil
        tbl.log = nil
        renderState(tbl, nil)
        return
    end

    if not tbl.shown and not tbl.playing then
        tbl.shown = state
        renderState(tbl, state)
        return
    end

    table.insert(tbl.queue, { state = state, events = event and event.events })
    runQueue(tbl)
end)

game:Define("LeaveView", function(tbl)
    tbl.hovered = nil
end)

game:Define("Stats", function(tbl, seat)
    local state = tbl.latest
    local index = state and myIndex(state, seat)
    if not index then
        return nil
    end

    local properties = 0

    for i = 1, 40 do
        if state.owners[i] == index then
            properties += 1
        end
    end

    return {
        { key = "money", value = state.players[index].money, kind = "money" },
        { key = "properties", value = properties },
    }
end)

game:Define("BotSeat", function(tbl)
    local state = tbl.data.state
    local player = state and state.players[state.current]

    return player and player.id
end)

game:Define("BotThink", function(tbl)
    local state = tbl.data.state

    return m.MonopolyBotAction(state, data(), state.current)
end)

game:Define("Hud", function(tbl, seat)
    local state = tbl.shown
    if not state then
        return "monopoly", { players = {}, running = false, dice = { 0, 0 }, actions = {}, properties = {}, log = {} }
    end

    local index = myIndex(state, seat)
    local players = {}

    for i, player in ipairs(state.players) do
        local occupant = tbl.data.seats[player.id]

        players[i] = {
            name = playerName(tbl, i),
            token = player.id,
            money = player.money,
            me = i == index,
            current = state.current == i,
            jail = player.inJail,
            bankrupt = player.bankrupt,
            bot = occupant and occupant.bot or false,
        }
    end

    return "monopoly", {
        players = players,
        running = tbl.data.running,
        dice = state.dice,
        actions = index and tbl.data.running and not tbl.playing and turnActions(state, index) or {},
        hovered = tbl.hovered and squareHud(tbl, state, tbl.hovered) or nil,
        offer = index and tbl.data.running and not tbl.playing and state.current == index and state.phase == PHASES.BUY and offerHud(tbl, state, index) or nil,
        properties = index and propertiesHud(state, index, tbl.data.running) or {},
        log = tbl.log or {},
    }
end)

game:Define("HudAction", function(tbl, _, payload)
    if tbl.playing then
        return
    end

    tbl:Action(HUD_ACTIONS[payload.action], payload.square)
end)

game:Define("Frame", function(tbl)
    if not tbl.shown then
        return
    end

    local point = not m.hudHovered and m.View.CursorOnBoard(Geometry.Top)
    local hover = hoveredSquare(point)

    if hover then
        m.View.DrawCell(tbl.entity, Geometry.Square(hover), 0.035, 0.035, HOVER_COLOR)
    end

    if hover ~= tbl.hovered then
        tbl.hovered = hover
        m.PushHud(tbl)
    end
end)
