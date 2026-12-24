--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Checkers = {}

local EMPTY <const> = m.EMPTY
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK
local MAN <const> = m.CheckersPieces.MAN
local KING <const> = m.CheckersPieces.KING
local QUIET_LIMIT <const> = 50
local SIZE <const> = 10
local DIRS <const> = { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }

local function at(board, file, rank)
    if file < 0 or file >= SIZE or rank < 0 or rank >= SIZE then
        return nil
    end

    return board[rank * SIZE + file + 1]
end

local function isKing(piece)
    return m.PieceKind(piece) == KING
end

function Checkers.New()
    local board = {}

    for rank = 0, SIZE - 1 do
        for file = 0, SIZE - 1 do
            local piece = EMPTY

            if (file + rank) % 2 == 0 and rank < SIZE / 2 - 1 then
                piece = m.MakePiece(WHITE, MAN)
            elseif (file + rank) % 2 == 0 and rank > SIZE / 2 then
                piece = m.MakePiece(BLACK, MAN)
            end

            board[rank * SIZE + file + 1] = piece
        end
    end

    return { board = board, turn = WHITE, moves = 0, quiet = 0 }
end

function Checkers.Copy(state)
    return { board = table.clone(state.board), turn = state.turn, moves = state.moves, quiet = state.quiet }
end

local function captureSequences(board, square, piece, path, taken, out)
    local file, rank = square % SIZE, square // SIZE
    local color = m.PieceColor(piece)
    local found = false

    for _, d in ipairs(DIRS) do
        local f, r = file + d[1], rank + d[2]

        if isKing(piece) then
            while at(board, f, r) == EMPTY do
                f, r = f + d[1], r + d[2]
            end
        end

        local victim = at(board, f, r)
        local victimSquare = r * SIZE + f

        if victim and victim ~= EMPTY and m.PieceColor(victim) ~= color and not taken[victimSquare] then
            local lf, lr = f + d[1], r + d[2]

            while at(board, lf, lr) == EMPTY do
                local landing = lr * SIZE + lf
                local nextTaken = table.clone(taken)
                nextTaken[victimSquare] = true

                local nextPath = table.clone(path)
                nextPath[#nextPath + 1] = landing

                board[square + 1], board[landing + 1] = EMPTY, piece
                local deeper = captureSequences(board, landing, piece, nextPath, nextTaken, out)
                board[square + 1], board[landing + 1] = piece, EMPTY

                if not deeper then
                    local captured = {}

                    for sq in pairs(nextTaken) do
                        captured[#captured + 1] = sq
                    end

                    out[#out + 1] = { path = nextPath, captured = captured }
                end

                found = true

                if not isKing(piece) then
                    break
                end

                lf, lr = lf + d[1], lr + d[2]
            end
        end
    end

    return found
end

local function simpleMoves(board, square, piece, out)
    local file, rank = square % SIZE, square // SIZE
    local forward = m.PieceColor(piece) == WHITE and 1 or -1

    for _, d in ipairs(DIRS) do
        if isKing(piece) or d[2] == forward then
            local f, r = file + d[1], rank + d[2]

            while at(board, f, r) == EMPTY do
                out[#out + 1] = { path = { square, r * SIZE + f }, captured = {} }

                if not isKing(piece) then
                    break
                end

                f, r = f + d[1], r + d[2]
            end
        end
    end
end

function Checkers.AllMoves(state)
    local board = state.board
    local captures = {}

    for square = 0, SIZE * SIZE - 1 do
        local piece = board[square + 1]

        if m.PieceColor(piece) == state.turn then
            captureSequences(board, square, piece, { square }, {}, captures)
        end
    end

    if #captures > 0 then
        local best = 0

        for _, c in ipairs(captures) do
            best = math.max(best, #c.captured)
        end

        local kept = {}

        for _, c in ipairs(captures) do
            if #c.captured == best then
                kept[#kept + 1] = c
            end
        end

        return kept
    end

    local moves = {}

    for square = 0, SIZE * SIZE - 1 do
        local piece = board[square + 1]

        if m.PieceColor(piece) == state.turn then
            simpleMoves(board, square, piece, moves)
        end
    end

    return moves
end

function Checkers.LegalMoves(state, square)
    local moves = {}

    for _, move in ipairs(Checkers.AllMoves(state)) do
        if move.path[1] == square then
            moves[#moves + 1] = move
        end
    end

    return moves
end

function Checkers.CaptureKey(move)
    local captured = table.clone(move.captured)

    table.sort(captured)

    return table.concat(captured, ",")
end

function Checkers.Routes(state, from, to)
    local routes, seen = {}, {}

    for _, move in ipairs(Checkers.LegalMoves(state, from)) do
        local key = Checkers.CaptureKey(move)

        if move.path[#move.path] == to and not seen[key] then
            seen[key] = true
            routes[#routes + 1] = move
        end
    end

    return routes
end

function Checkers.Play(state, from, to, route)
    local chosen = Checkers.Routes(state, from, to)[route or 1]

    if not chosen then
        return nil
    end

    local info = Checkers.Apply(state, chosen)

    if #Checkers.AllMoves(state) == 0 then
        info.over = m.GameEndReasons.NO_MOVES
    elseif state.quiet >= QUIET_LIMIT then
        info.over = m.GameEndReasons.NO_PROGRESS
    end

    return info
end

function Checkers.Apply(state, move)
    local board = state.board
    local from, to = move.path[1], move.path[#move.path]
    local piece = board[from + 1]

    board[from + 1] = EMPTY

    for _, sq in ipairs(move.captured) do
        board[sq + 1] = EMPTY
    end

    local color = m.PieceColor(piece)
    local lastRank = color == WHITE and SIZE - 1 or 0
    local promoted = not isKing(piece) and to // SIZE == lastRank

    board[to + 1] = promoted and m.MakePiece(color, KING) or piece
    state.turn = m.OtherColor(color)
    state.moves += 1
    state.quiet = (#move.captured > 0 or not isKing(piece)) and 0 or state.quiet + 1

    return { from = from, to = to, path = move.path, captured = move.captured, promoted = promoted }
end

Checkers.SIZE = SIZE

m.Checkers = Checkers
