--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Chess = {}

local EMPTY <const> = m.EMPTY
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK
local PAWN <const> = m.ChessPieces.PAWN
local KNIGHT <const> = m.ChessPieces.KNIGHT
local BISHOP <const> = m.ChessPieces.BISHOP
local ROOK <const> = m.ChessPieces.ROOK
local QUEEN <const> = m.ChessPieces.QUEEN
local KING <const> = m.ChessPieces.KING
local KING_SIDE <const> = m.CastleSides.KING_SIDE
local QUEEN_SIDE <const> = m.CastleSides.QUEEN_SIDE

local BACK_RANK <const> = { ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK }
local PROMOTIONS <const> = { QUEEN, ROOK, BISHOP, KNIGHT }
local KNIGHT_STEPS <const> = { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }
local KING_STEPS <const> = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }
local ROOK_DIRS <const> = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local BISHOP_DIRS <const> = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local QUEEN_DIRS <const> = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }

local function at(board, file, rank)
    if file < 0 or file > 7 or rank < 0 or rank > 7 then
        return nil
    end

    return board[rank * 8 + file + 1]
end

function Chess.Square(file, rank)
    return rank * 8 + file
end

function Chess.FileRank(square)
    return square % 8, square // 8
end

function Chess.New()
    local board = {}

    for i = 1, 64 do
        board[i] = EMPTY
    end

    for file = 0, 7 do
        board[file + 1] = m.MakePiece(WHITE, BACK_RANK[file + 1])
        board[8 + file + 1] = m.MakePiece(WHITE, PAWN)
        board[48 + file + 1] = m.MakePiece(BLACK, PAWN)
        board[56 + file + 1] = m.MakePiece(BLACK, BACK_RANK[file + 1])
    end

    return {
        board = board,
        turn = WHITE,
        castling = { [WHITE] = { [KING_SIDE] = true, [QUEEN_SIDE] = true }, [BLACK] = { [KING_SIDE] = true, [QUEEN_SIDE] = true } },
        ep = -1,
        halfmove = 0,
        moves = 0,
        promoted = {},
    }
end

local function copy(state)
    return {
        board = table.clone(state.board),
        turn = state.turn,
        castling = { [WHITE] = table.clone(state.castling[WHITE]), [BLACK] = table.clone(state.castling[BLACK]) },
        ep = state.ep,
        halfmove = state.halfmove,
        moves = state.moves,
        promoted = table.clone(state.promoted),
    }
end

Chess.Copy = copy

local function isAttacked(board, file, rank, byColor)
    local pawnDir = byColor == WHITE and -1 or 1
    local pawn = m.MakePiece(byColor, PAWN)
    local knight = m.MakePiece(byColor, KNIGHT)
    local king = m.MakePiece(byColor, KING)

    for _, df in ipairs({ -1, 1 }) do
        if at(board, file + df, rank + pawnDir) == pawn then
            return true
        end
    end

    for _, s in ipairs(KNIGHT_STEPS) do
        if at(board, file + s[1], rank + s[2]) == knight then
            return true
        end
    end

    for _, s in ipairs(KING_STEPS) do
        if at(board, file + s[1], rank + s[2]) == king then
            return true
        end
    end

    local function slides(dirs, kindA, kindB)
        for _, d in ipairs(dirs) do
            local f, r = file + d[1], rank + d[2]

            while true do
                local piece = at(board, f, r)
                if not piece then
                    break
                end

                if piece ~= EMPTY then
                    local kind = m.PieceKind(piece)

                    if m.PieceColor(piece) == byColor and (kind == kindA or kind == kindB) then
                        return true
                    end

                    break
                end

                f, r = f + d[1], r + d[2]
            end
        end

        return false
    end

    return slides(ROOK_DIRS, ROOK, QUEEN) or slides(BISHOP_DIRS, BISHOP, QUEEN)
end

function Chess.KingSquare(state, color)
    local king = m.MakePiece(color, KING)

    for i = 1, 64 do
        if state.board[i] == king then
            return i - 1
        end
    end
end

function Chess.InCheck(state, color)
    local square = Chess.KingSquare(state, color)
    if not square then
        return false
    end

    local file, rank = Chess.FileRank(square)

    return isAttacked(state.board, file, rank, m.OtherColor(color))
end

local function pseudoMoves(state, square)
    local board = state.board
    local piece = board[square + 1]
    local color = m.PieceColor(piece)
    if not color then
        return {}
    end

    local file, rank = Chess.FileRank(square)
    local kind = m.PieceKind(piece)
    local enemy = m.OtherColor(color)
    local moves = {}

    local function add(f, r, extra)
        local move = extra or {}
        move.from = square
        move.to = Chess.Square(f, r)
        moves[#moves + 1] = move
    end

    if kind == PAWN then
        local dir = color == WHITE and 1 or -1
        local startRank = color == WHITE and 1 or 6
        local lastRank = color == WHITE and 7 or 0

        local function addPawn(f, r)
            if r ~= lastRank then
                add(f, r)
                return
            end

            for _, promo in ipairs(PROMOTIONS) do
                add(f, r, { promo = promo })
            end
        end

        if at(board, file, rank + dir) == EMPTY then
            addPawn(file, rank + dir)

            if rank == startRank and at(board, file, rank + 2 * dir) == EMPTY then
                add(file, rank + 2 * dir, { double = true })
            end
        end

        for _, df in ipairs({ -1, 1 }) do
            local target = at(board, file + df, rank + dir)

            if target and m.PieceColor(target) == enemy then
                addPawn(file + df, rank + dir)
            elseif target == EMPTY and state.ep == Chess.Square(file + df, rank + dir) then
                add(file + df, rank + dir, { enPassant = true })
            end
        end
    elseif kind == KNIGHT or kind == KING then
        for _, s in ipairs(kind == KNIGHT and KNIGHT_STEPS or KING_STEPS) do
            local target = at(board, file + s[1], rank + s[2])

            if target and m.PieceColor(target) ~= color then
                add(file + s[1], rank + s[2])
            end
        end

        local homeRank = color == WHITE and 0 or 7
        local rook = m.MakePiece(color, ROOK)
        local rights = state.castling[color]

        if kind == KING and file == 4 and rank == homeRank and not isAttacked(board, 4, homeRank, enemy) then
            if rights[KING_SIDE] and at(board, 5, homeRank) == EMPTY and at(board, 6, homeRank) == EMPTY and at(board, 7, homeRank) == rook
                and not isAttacked(board, 5, homeRank, enemy) and not isAttacked(board, 6, homeRank, enemy) then
                add(6, homeRank, { castle = KING_SIDE })
            end

            if rights[QUEEN_SIDE] and at(board, 3, homeRank) == EMPTY and at(board, 2, homeRank) == EMPTY and at(board, 1, homeRank) == EMPTY
                and at(board, 0, homeRank) == rook and not isAttacked(board, 3, homeRank, enemy) and not isAttacked(board, 2, homeRank, enemy) then
                add(2, homeRank, { castle = QUEEN_SIDE })
            end
        end
    else
        local dirs = kind == ROOK and ROOK_DIRS or kind == BISHOP and BISHOP_DIRS or QUEEN_DIRS

        for _, d in ipairs(dirs) do
            local f, r = file + d[1], rank + d[2]

            while true do
                local target = at(board, f, r)
                if not target or m.PieceColor(target) == color then
                    break
                end

                add(f, r)

                if target ~= EMPTY then
                    break
                end

                f, r = f + d[1], r + d[2]
            end
        end
    end

    return moves
end

local function apply(state, move)
    local board = state.board
    local piece = board[move.from + 1]
    local color = m.PieceColor(piece)
    local kind = m.PieceKind(piece)
    local captured = board[move.to + 1] ~= EMPTY and board[move.to + 1] or nil
    local capturedSquare = captured and move.to or nil

    board[move.to + 1] = move.promo and m.MakePiece(color, move.promo) or piece
    board[move.from + 1] = EMPTY

    if move.promo then
        local made = m.MakePiece(color, move.promo)

        state.promoted[made] = (state.promoted[made] or 0) + 1
    end

    if move.enPassant then
        capturedSquare = move.to + (color == WHITE and -8 or 8)
        captured = board[capturedSquare + 1]
        board[capturedSquare + 1] = EMPTY
    end

    local rookMove

    if move.castle then
        local homeRank = color == WHITE and 0 or 7
        local fromFile, toFile = 7, 5

        if move.castle == QUEEN_SIDE then
            fromFile, toFile = 0, 3
        end

        rookMove = { from = Chess.Square(fromFile, homeRank), to = Chess.Square(toFile, homeRank) }
        board[rookMove.to + 1] = board[rookMove.from + 1]
        board[rookMove.from + 1] = EMPTY
    end

    if kind == KING then
        state.castling[color] = {}
    end

    local corners = {
        [0] = { WHITE, QUEEN_SIDE },
        [7] = { WHITE, KING_SIDE },
        [56] = { BLACK, QUEEN_SIDE },
        [63] = { BLACK, KING_SIDE },
    }

    for _, sq in ipairs({ move.from, move.to }) do
        local corner = corners[sq]

        if corner then
            state.castling[corner[1]][corner[2]] = nil
        end
    end

    state.ep = move.double and (move.from + move.to) // 2 or -1
    state.halfmove = (kind == PAWN or captured) and 0 or state.halfmove + 1
    state.moves += 1
    state.turn = m.OtherColor(color)

    return { captured = captured, capturedSquare = capturedSquare, rook = rookMove }
end

function Chess.LegalMoves(state, square)
    if m.PieceColor(state.board[square + 1] or m.EMPTY) ~= state.turn then
        return {}
    end

    local legal = {}

    for _, move in ipairs(pseudoMoves(state, square)) do
        local test = copy(state)
        apply(test, move)

        if not Chess.InCheck(test, state.turn) then
            legal[#legal + 1] = move
        end
    end

    return legal
end

function Chess.AllMoves(state)
    local moves = {}

    for square = 0, 63 do
        for _, move in ipairs(Chess.LegalMoves(state, square)) do
            moves[#moves + 1] = move
        end
    end

    return moves
end

Chess.Apply = apply

function Chess.PseudoMoves(state)
    local captures, quiet = {}, {}

    for square = 0, 63 do
        if m.PieceColor(state.board[square + 1]) == state.turn then
            for _, move in ipairs(pseudoMoves(state, square)) do
                local list = state.board[move.to + 1] ~= EMPTY and captures or quiet
                list[#list + 1] = move
            end
        end
    end

    table.move(quiet, 1, #quiet, #captures + 1, captures)

    return captures
end

function Chess.HasAnyMove(state)
    for square = 0, 63 do
        if #Chess.LegalMoves(state, square) > 0 then
            return true
        end
    end

    return false
end

local function insufficientMaterial(board)
    local minors = 0

    for i = 1, 64 do
        local piece = board[i]

        if piece ~= EMPTY then
            local kind = m.PieceKind(piece)

            if kind == PAWN or kind == ROOK or kind == QUEEN then
                return false
            end

            if kind == BISHOP or kind == KNIGHT then
                minors += 1
            end
        end
    end

    return minors <= 1
end

function Chess.Play(state, from, to, promo)
    local chosen

    for _, move in ipairs(Chess.LegalMoves(state, from)) do
        if move.to == to and (not move.promo or move.promo == (promo or QUEEN)) then
            chosen = move
            break
        end
    end

    if not chosen then
        return nil
    end

    local info = apply(state, chosen)
    info.from, info.to, info.promo, info.castle = chosen.from, chosen.to, chosen.promo, chosen.castle
    info.check = Chess.InCheck(state, state.turn)

    if not Chess.HasAnyMove(state) then
        info.over = info.check and m.GameEndReasons.CHECKMATE or m.GameEndReasons.STALEMATE
    elseif insufficientMaterial(state.board) then
        info.over = m.GameEndReasons.INSUFFICIENT_MATERIAL
    elseif state.halfmove >= 100 then
        info.over = m.GameEndReasons.FIFTY_MOVES
    end

    return info
end

m.Chess = Chess
