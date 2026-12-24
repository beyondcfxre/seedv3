--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Checkers = m.Checkers
local Grid = m.DraughtsGrid
local ClientDuel = m.ClientDuel
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK
local KING <const> = m.CheckersPieces.KING

local PIECE_MODELS <const> = { [WHITE] = "sd_bg_checkers_w", [BLACK] = "sd_bg_checkers_b" }
local PIECES_PER_SIDE <const> = 20
local STACK_HEIGHT <const> = 0.0065
local STEP_DURATION <const> = 380
local CAPTURE_DURATION <const> = 700
local SOUNDS <const> = { place = "checker_place", capture = "checker_capture" }

local game = m.Game(m.GameTypes.CHECKERS)

local function crownKey(square)
    return ClientDuel.SquareKey(square) .. ":crown"
end

local function desired(tbl, board)
    local pieces = {}
    local counts = { [WHITE] = 0, [BLACK] = 0 }

    for square = 0, Checkers.SIZE * Checkers.SIZE - 1 do
        local piece = board[square + 1]

        if piece ~= m.EMPTY then
            local color = m.PieceColor(piece)
            local model = PIECE_MODELS[color]
            local pos = Grid.Square(square)

            counts[color] += 1
            pieces[ClientDuel.SquareKey(square)] = { model = model, pos = pos, heading = 0.0 }

            if m.PieceKind(piece) == KING then
                pieces[crownKey(square)] = { model = model, pos = pos + vec3(0.0, 0.0, STACK_HEIGHT), heading = 0.0 }
            end
        end
    end

    for _, color in ipairs({ WHITE, BLACK }) do
        for index = 1, PIECES_PER_SIDE - counts[color] do
            pieces[("dead:%d:%d"):format(color, index)] = { model = PIECE_MODELS[color], pos = tbl.pieces:OnSurface(Grid.Graveyard(color, index)), heading = 0.0 }
        end
    end

    return pieces
end

local function animate(tbl, board, move)
    local set = tbl.pieces
    local wanted = desired(tbl, board)
    local fromKey, toKey = ClientDuel.SquareKey(move.from), ClientDuel.SquareKey(move.to)
    local path = move.path

    for _, square in ipairs(move.captured) do
        ClientDuel.MoveToFree(tbl, wanted, ClientDuel.SquareKey(square), CAPTURE_DURATION, 0.1, "^dead:")
        set:Remove(crownKey(square))
    end

    ClientDuel.Rekey(tbl, fromKey, toKey)

    if set:Get(crownKey(move.from)) then
        ClientDuel.Rekey(tbl, crownKey(move.from), crownKey(move.to))
    end

    local crown = move.promoted and wanted[crownKey(move.to)]

    if crown then
        wanted[crownKey(move.to)] = nil
    end

    CreateThread(function()
        for i = 2, #path do
            local pos = Grid.Square(path[i])

            set:Move(toKey, pos, 0.0, STEP_DURATION, 0.03)

            if set:Get(crownKey(move.to)) then
                set:Move(crownKey(move.to), pos + vec3(0.0, 0.0, STACK_HEIGHT), 0.0, STEP_DURATION, 0.03)
            end

            if i < #path then
                Wait(STEP_DURATION + 20)
                m.PlayTableSound(tbl, SOUNDS.capture)
            end
        end

        if crown then
            Wait(STEP_DURATION)

            if DoesEntityExist(tbl.entity) then
                set:Spawn(crownKey(move.to), crown.model, crown.pos, crown.heading)
            end
        end
    end)

    ClientDuel.MoveSound(tbl, move, (#path - 1) * (STEP_DURATION + 20), #move.captured > 0, SOUNDS)

    set:Hold(toKey)
    set:Hold(crownKey(move.to))

    return wanted
end

ClientDuel.Define(game, {
    Grid = Grid,
    PiecesPerSide = PIECES_PER_SIDE,
    BotMove = m.CheckersBotMove,
    BotDepthSetting = "CheckersBotDepth",
    Stacked = function(square)
        return { crownKey(square) }
    end,
    Targets = function(state, square)
        local targets, seen = {}, {}

        for _, move in ipairs(Checkers.LegalMoves(state, square)) do
            local to = move.path[#move.path]

            if not seen[to] then
                local routes = Checkers.Routes(state, square, to)

                seen[to] = true
                targets[#targets + 1] = { to = to, routes = #routes > 1 and routes or nil }
            end
        end

        return targets
    end,

    Render = function(tbl, state, event)
        local board = state and state.board or Checkers.New().board
        local wanted = event and event.move and state and animate(tbl, board, event.move) or desired(tbl, board)

        ClientDuel.Reconcile(tbl, wanted)
    end,
})
