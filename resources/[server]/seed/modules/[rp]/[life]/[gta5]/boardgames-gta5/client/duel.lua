--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local CFG = m:CFG()
local ACTIONS <const> = m.DuelActions
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK

local COLOR_LAST_MOVE <const> = { 255, 210, 60, 90 }
local COLOR_SELECTED <const> = { 20, 20, 20, 120 }
local COLOR_TARGET <const> = { 15, 15, 15, 150 }
local COLOR_TARGET_ON_DARK <const> = { 245, 240, 230, 140 }
local COLOR_TARGET_HOVER <const> = { 255, 255, 255, 110 }
local COLOR_HOVER <const> = { 255, 255, 255, 50 }
local COLOR_DANGER <const> = { 230, 50, 50, 110 }
local COLOR_NAMES <const> = { [WHITE] = "white", [BLACK] = "black" }
local DRAG_LIFT <const> = 0.03
local VIEW_PITCH <const> = 52.0
local CHESS_SOUNDS <const> = { place = "piece_place", capture = "piece_capture" }

local ClientDuel = {}

function ClientDuel.Define(game, adapter)
    local Grid = adapter.Grid or m.Grid
    local selection
    local drag

    local function clearSelection(tbl)
        selection = nil

        if tbl then
            m.PushHud(tbl)
        end
    end

    local function endDrag(tbl)
        for _, key in ipairs(drag and drag.keys or {}) do
            local object = tbl.pieces:Get(key)

            if object then
                object.moving = nil
                tbl.pieces:Place(object.entity, object.pos, object.heading)
            end
        end

        drag = nil
    end

    local function startDrag(tbl, square)
        local keys = { ClientDuel.SquareKey(square) }

        for _, key in ipairs(adapter.Stacked and adapter.Stacked(square) or {}) do
            keys[#keys + 1] = key
        end

        for _, key in ipairs(keys) do
            tbl.pieces:Hold(key)
        end

        drag = { keys = keys }
        m.PlayTableSound(tbl, "piece_pickup", 0.4)
    end

    local function playTo(tbl, square)
        for _, target in ipairs(selection and selection.targets or {}) do
            if target.to == square then
                if target.promo then
                    selection.promotionTo = square
                    m.PushHud(tbl)
                elseif target.routes then
                    selection.routeTo = square
                    selection.routes = {}

                    for index, route in ipairs(target.routes) do
                        selection.routes[index] = { index = index, captured = route.captured }
                    end
                else
                    tbl:Action(ACTIONS.MOVE, selection.from, square)
                    clearSelection(tbl)
                end

                return true
            end
        end

        return false
    end

    local function updateDrag(tbl, point, hover)
        local base = tbl.pieces:Get(drag.keys[1])

        if not m.View.BoardHeld() then
            if hover and base and playTo(tbl, hover) then
                local offset = Grid.Square(hover) - base.pos

                for _, key in ipairs(drag.keys) do
                    local object = tbl.pieces:Get(key)

                    if object then
                        object.pos = object.pos + offset
                    end
                end

                tbl.droppedOn = hover
            else
                clearSelection(tbl)
            end

            endDrag(tbl)
            return
        end

        if not point or not base then
            return
        end

        for _, key in ipairs(drag.keys) do
            local object = tbl.pieces:Get(key)

            if object then
                local at = vec3(point.x, point.y, base.pos.z + DRAG_LIFT) + (object.pos - base.pos)

                tbl.pieces:Place(object.entity, at, object.heading)
            end
        end
    end

    local function drawCell(tbl, square, color)
        local sx, sy = Grid.SquareSize()

        m.View.DrawCell(tbl.entity, Grid.Square(square), sx, sy, color)
    end

    local function drawTargetDot(tbl, square)
        local sx, sy = Grid.SquareSize()
        local dark = (square % Grid.Size + square // Grid.Size) % 2 == 0

        m.View.DrawDot(tbl.entity, Grid.Square(square), math.min(sx, sy) * 0.17, dark and COLOR_TARGET_ON_DARK or COLOR_TARGET)
    end

    local function pickRoute(tbl, state, hover)
        local counts = {}

        for _, route in ipairs(selection.routes) do
            for _, square in ipairs(route.captured) do
                counts[square] = (counts[square] or 0) + 1
            end
        end

        for square, count in pairs(counts) do
            if count < #selection.routes then
                drawCell(tbl, square, square == hover and COLOR_TARGET_HOVER or COLOR_DANGER)
            end
        end

        if not m.View.BoardClicked() then
            return
        end

        if not hover or not counts[hover] or counts[hover] == #selection.routes then
            clearSelection(tbl)
            adapter.Render(tbl, state)
            return
        end

        local kept = {}

        for _, route in ipairs(selection.routes) do
            for _, square in ipairs(route.captured) do
                if square == hover then
                    kept[#kept + 1] = route
                end
            end
        end

        if #kept > 1 then
            selection.routes = kept
            return
        end

        tbl:Action(ACTIONS.MOVE, selection.from, selection.routeTo, kept[1].index)
        clearSelection(tbl)
    end

    local function piecesLeft(state, color)
        local count = 0

        for i = 1, #state.board do
            if m.PieceColor(state.board[i]) == color then
                count += 1
            end
        end

        return count
    end

    game:Define("Stats", function(tbl, seat)
        local state = tbl.lastState
        if not state then
            return nil
        end

        local stats = { { key = "moves", value = math.ceil(state.moves / 2) } }

        if adapter.PiecesPerSide then
            stats[2] = { key = "captured", value = adapter.PiecesPerSide - piecesLeft(state, m.OtherColor(seat)) }
            stats[3] = { key = "lost", value = adapter.PiecesPerSide - piecesLeft(state, seat) }
        end

        return stats
    end)

    game:Define("BotSeat", function(tbl)
        return tbl.data.state and tbl.data.state.turn
    end)

    game:Define("BotThink", function(tbl)
        return adapter.BotMove(tbl.data.state, CFG[adapter.BotDepthSetting])
    end)

    game:Define("ViewSide", function(_, seat)
        return seat == WHITE and 90.0 or -90.0, 0.85, VIEW_PITCH
    end)

    game:Define("Update", function(tbl, data, event)
        if event and (event.move or event.started or event.finished) then
            endDrag(tbl)
            clearSelection()
        end

        if data.running then
            tbl.lastState = data.state
        end

        adapter.Render(tbl, data.running and data.state or tbl.lastState, event)
    end)

    game:Define("LeaveView", function(tbl)
        endDrag(tbl)
        clearSelection()
    end)

    game:Define("Hud", function(tbl, seat)
        local data = tbl.data
        local state = data.running and data.state or nil
        local players = {}

        for _, color in ipairs({ WHITE, BLACK }) do
            local occupant = data.seats[color]

            players[#players + 1] = {
                name = tbl:SeatName(color) or i18n(game.seats[color]),
                color = (adapter.ColorNames or COLOR_NAMES)[color],
                me = seat == color,
                bot = occupant and occupant.bot or false,
                turn = state and state.turn == color or false,
            }
        end

        local opponent = seat and data.seats[m.OtherColor(seat)]
        local danger = state and adapter.Danger and adapter.Danger(state)
        local drawOffer = seat and state and state.drawOffer

        return "duel", {
            players = players,
            running = state ~= nil,
            check = danger ~= nil and #danger > 0,
            drawOffer = drawOffer and (drawOffer == seat and "mine" or "theirs") or nil,
            promotion = selection ~= nil and selection.promotionTo ~= nil,
            captured = adapter.PiecesPerSide and {
                white = state and adapter.PiecesPerSide - piecesLeft(state, WHITE) or 0,
                black = state and adapter.PiecesPerSide - piecesLeft(state, BLACK) or 0,
            } or nil,
            canOfferDraw = opponent ~= nil and not opponent.bot,
        }
    end)

    game:Define("HudAction", function(tbl, _, data)
        if data.action == "resign" then
            tbl:Action(ACTIONS.RESIGN)
        elseif data.action == "offerDraw" then
            tbl:Action(ACTIONS.OFFER_DRAW)
        elseif data.action == "acceptDraw" then
            tbl:Action(ACTIONS.ACCEPT_DRAW)
        elseif data.action == "promote" and selection and selection.promotionTo then
            tbl:Action(ACTIONS.MOVE, selection.from, selection.promotionTo, adapter.Promotions[data.kind])
            clearSelection(tbl)
        end
    end)

    game:Define("Frame", function(tbl, seat)
        local data = tbl.data
        if not data.running then
            return
        end

        local state = data.state

        if state.lastMove then
            drawCell(tbl, state.lastMove.from, COLOR_LAST_MOVE)
            drawCell(tbl, state.lastMove.to, COLOR_LAST_MOVE)
        end

        for _, square in ipairs(adapter.Danger and adapter.Danger(state) or {}) do
            drawCell(tbl, square, COLOR_DANGER)
        end

        if not seat then
            return
        end

        local myTurn = state.turn == seat
        local point = m.View.CursorOnBoard(Grid.Top)
        local hover = point and not m.hudHovered and Grid.SquareAt(point.x, point.y)

        local hoverPlayable = false

        if selection then
            drawCell(tbl, selection.from, COLOR_SELECTED)

            for _, target in ipairs(selection.targets) do
                if target.to == hover then
                    hoverPlayable = true
                    drawCell(tbl, hover, COLOR_TARGET_HOVER)
                else
                    drawTargetDot(tbl, target.to)
                end
            end
        end

        if hover and not hoverPlayable then
            drawCell(tbl, hover, COLOR_HOVER)
        end

        if drag then
            updateDrag(tbl, point, hover)
            return
        end

        if selection and selection.routeTo then
            pickRoute(tbl, state, hover)
            return
        end

        if not m.View.BoardClicked() or (selection and selection.promotionTo) then
            return
        end

        if myTurn and selection and hover and playTo(tbl, hover) then
            return
        end

        local targets = myTurn and hover and adapter.Targets and adapter.Targets(state, hover) or {}

        if #targets > 0 then
            selection = { from = hover, targets = targets }
            startDrag(tbl, hover)
        else
            selection = nil
        end
    end)
end

function ClientDuel.Reconcile(tbl, desired)
    local set = tbl.pieces

    for _, key in ipairs(set:Keys()) do
        if not desired[key] then
            set:Remove(key)
        end
    end

    for key, piece in pairs(desired) do
        local current = set:Get(key)

        if not (current and current.moving and current.model == piece.model) then
            set:Spawn(key, piece.model, piece.pos, piece.heading, piece.rotation)
        end
    end
end

function ClientDuel.Rekey(tbl, fromKey, toKey)
    local objects = tbl.pieces.objects

    if objects[toKey] and toKey ~= fromKey then
        tbl.pieces:Remove(toKey)
    end

    objects[toKey], objects[fromKey] = objects[fromKey], nil
end

function ClientDuel.MoveToFree(tbl, wanted, fromKey, duration, hop, prefix)
    local set = tbl.pieces
    local object = set:Get(fromKey)
    if not object then
        return
    end

    for key, piece in pairs(wanted) do
        if piece.model == object.model and not set:Get(key) and (not prefix or key:find(prefix)) then
            ClientDuel.Rekey(tbl, fromKey, key)
            set:Move(key, piece.pos, piece.heading, duration, hop)
            return
        end
    end
end

function ClientDuel.MoveSound(tbl, move, duration, captured, sounds)
    local delay = tbl.droppedOn == move.to and 0 or duration

    sounds = sounds or CHESS_SOUNDS
    tbl.droppedOn = nil

    SetTimeout(delay, function()
        m.PlayTableSound(tbl, captured and sounds.capture or sounds.place)

        if move.check then
            m.PlayTableSound(tbl, "check")
        end
    end)
end

function ClientDuel.SquareKey(square)
    return "sq:" .. square
end

function ClientDuel.Heading(color)
    return color == WHITE and 90.0 or -90.0
end

m.ClientDuel = ClientDuel
