--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local PIECES <const> = m.ChessPieces

local VALUES <const> = {
    [PIECES.PAWN] = 100,
    [PIECES.KNIGHT] = 320,
    [PIECES.BISHOP] = 330,
    [PIECES.ROOK] = 500,
    [PIECES.QUEEN] = 900,
    [PIECES.KING] = 0,
}
local MATE <const> = 100000

local YIELD_EVERY <const> = 50

local Chess
local nodes = 0

local function evaluate(state, color)
    local score = 0

    for i = 1, 64 do
        local piece = state.board[i]

        if piece ~= m.EMPTY then
            local kind = m.PieceKind(piece)
            local file, rank = Chess.FileRank(i - 1)
            local center = 3.5 - math.max(math.abs(file - 3.5), math.abs(rank - 3.5))
            local value = VALUES[kind] + (kind == PIECES.KING and 0 or center * 6)

            if kind == PIECES.PAWN then
                value += (m.PieceColor(piece) == m.Colors.WHITE and rank or 7 - rank) * 4
            end

            score += m.PieceColor(piece) == color and value or -value
        end
    end

    return score
end

local function negamax(state, depth, alpha, beta)
    nodes += 1

    if nodes % YIELD_EVERY == 0 then
        Wait(0)
    end

    if depth == 0 then
        return evaluate(state, state.turn)
    end

    local color = state.turn
    local legal = false

    for _, move in ipairs(Chess.PseudoMoves(state)) do
        local child = Chess.Copy(state)
        Chess.Apply(child, move)

        if not Chess.InCheck(child, color) then
            legal = true

            local score = -negamax(child, depth - 1, -beta, -alpha)

            if score >= beta then
                return score
            end

            alpha = math.max(alpha, score)
        end
    end

    if not legal then
        return Chess.InCheck(state, color) and -MATE - depth or 0
    end

    return alpha
end

function m.ChessBotMove(state, depth)
    Chess = m.Chess

    local best, bestScore = nil, -math.huge

    for _, move in ipairs(Chess.PseudoMoves(state)) do
        local child = Chess.Copy(state)
        Chess.Apply(child, move)

        if not Chess.InCheck(child, state.turn) then
            local score = -negamax(child, depth - 1, -math.huge, math.huge) + math.random() * 10

            if score > bestScore then
                best, bestScore = move, score
            end
        end
    end

    if best then
        return best.from, best.to, best.promo
    end
end
