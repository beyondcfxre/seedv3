--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Chess = m.Chess
local Grid = m.Grid
local ClientDuel = m.ClientDuel
local PIECES <const> = m.ChessPieces
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK

local MOVE_DURATION <const> = 550
local CAPTURE_DURATION <const> = 750
local START_COUNTS <const> = { [PIECES.QUEEN] = 1, [PIECES.ROOK] = 2, [PIECES.BISHOP] = 2, [PIECES.KNIGHT] = 2, [PIECES.PAWN] = 8 }
local GRAVEYARD_ORDER <const> = { PIECES.QUEEN, PIECES.ROOK, PIECES.BISHOP, PIECES.KNIGHT, PIECES.PAWN }

local PIECE_MODELS <const> = {
    [WHITE] = { "sd_bg_chess_w_pawn", "sd_bg_chess_w_knight", "sd_bg_chess_w_bishop", "sd_bg_chess_w_rook", "sd_bg_chess_w_queen", "sd_bg_chess_w_king" },
    [BLACK] = { "sd_bg_chess_b_pawn", "sd_bg_chess_b_knight", "sd_bg_chess_b_bishop", "sd_bg_chess_b_rook", "sd_bg_chess_b_queen", "sd_bg_chess_b_king" },
}

local game = m.Game(m.GameTypes.CHESS)

local function model(piece)
    return PIECE_MODELS[m.PieceColor(piece)][m.PieceKind(piece)]
end

local function desired(tbl, state)
    local board = state.board
    local pieces = {}
    local counts = { [WHITE] = {}, [BLACK] = {} }

    for square = 0, 63 do
        local piece = board[square + 1]

        if piece ~= m.EMPTY then
            local color, kind = m.PieceColor(piece), m.PieceKind(piece)

            counts[color][kind] = (counts[color][kind] or 0) + 1
            pieces[ClientDuel.SquareKey(square)] = { model = model(piece), pos = Grid.Square(square), heading = ClientDuel.Heading(color) }
        end
    end

    for _, color in ipairs({ WHITE, BLACK }) do
        local index = 0
        local made, fromPawns = {}, 0

        for _, kind in ipairs(GRAVEYARD_ORDER) do
            made[kind] = state.promoted[m.MakePiece(color, kind)] or 0
            fromPawns += made[kind]
        end

        for _, kind in ipairs(GRAVEYARD_ORDER) do
            local had = START_COUNTS[kind] + made[kind] - (kind == PIECES.PAWN and fromPawns or 0)

            for n = 1, math.max(had - (counts[color][kind] or 0), 0) do
                index += 1
                pieces[("dead:%d:%d:%d"):format(color, kind, n)] = { model = PIECE_MODELS[color][kind], pos = tbl.pieces:OnSurface(Grid.Graveyard(color, index)), heading = ClientDuel.Heading(color) }
            end
        end
    end

    return pieces
end

local function animate(tbl, state, move)
    local set = tbl.pieces
    local board = state.board
    local wanted = desired(tbl, state)

    if move.captured then
        ClientDuel.MoveToFree(tbl, wanted, ClientDuel.SquareKey(move.capturedSquare), CAPTURE_DURATION, 0.08, "^dead:")
    end

    for key, piece in pairs(wanted) do
        local object = key:find("^dead:") and set:Get(key)

        if object and not object.moving and #(object.pos - piece.pos) > 0.001 then
            set:Move(key, piece.pos, piece.heading, CAPTURE_DURATION, 0.0)
        end
    end

    local toKey = ClientDuel.SquareKey(move.to)
    local hop = m.PieceKind(board[move.to + 1]) == PIECES.KNIGHT and 0.07 or 0.035

    ClientDuel.Rekey(tbl, ClientDuel.SquareKey(move.from), toKey)
    set:Move(toKey, Grid.Square(move.to), wanted[toKey].heading, MOVE_DURATION, hop)

    if move.rook then
        local rookKey = ClientDuel.SquareKey(move.rook.to)

        ClientDuel.Rekey(tbl, ClientDuel.SquareKey(move.rook.from), rookKey)
        set:Move(rookKey, Grid.Square(move.rook.to), wanted[rookKey].heading, MOVE_DURATION, 0.05)
    end

    ClientDuel.MoveSound(tbl, move, MOVE_DURATION, move.captured ~= nil)

    return wanted
end

ClientDuel.Define(game, {
    Promotions = { queen = PIECES.QUEEN, rook = PIECES.ROOK, bishop = PIECES.BISHOP, knight = PIECES.KNIGHT },
    PiecesPerSide = 16,
    BotMove = m.ChessBotMove,
    BotDepthSetting = "ChessBotDepth",

    Targets = function(state, square)
        local targets, seen = {}, {}

        for _, move in ipairs(Chess.LegalMoves(state, square)) do
            if not seen[move.to] then
                seen[move.to] = true
                targets[#targets + 1] = { to = move.to, promo = move.promo ~= nil }
            end
        end

        return targets
    end,

    Danger = function(state)
        if Chess.InCheck(state, state.turn) then
            return { Chess.KingSquare(state, state.turn) }
        end
    end,

    Render = function(tbl, state, event)
        local wanted = event and event.move and state and animate(tbl, state, event.move) or desired(tbl, state or Chess.New())

        ClientDuel.Reconcile(tbl, wanted)
    end,
})
