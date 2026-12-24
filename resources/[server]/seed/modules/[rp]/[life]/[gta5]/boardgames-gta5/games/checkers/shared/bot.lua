--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local MAN_VALUE <const> = 100
local KING_VALUE <const> = 320
local WIN <const> = 100000

local YIELD_EVERY <const> = 50

local Checkers
local nodes = 0

local function evaluate(state, color)
    local score = 0

    local size = Checkers.SIZE

    for i = 1, size * size do
        local piece = state.board[i]

        if piece ~= m.EMPTY then
            local rank = (i - 1) // size
            local pieceColor = m.PieceColor(piece)
            local value = KING_VALUE

            if m.PieceKind(piece) == m.CheckersPieces.MAN then
                value = MAN_VALUE + (pieceColor == m.Colors.WHITE and rank or size - 1 - rank) * 5
            end

            score += pieceColor == color and value or -value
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

    local moves = Checkers.AllMoves(state)

    if #moves == 0 then
        return -WIN - depth
    end

    for _, move in ipairs(moves) do
        local child = Checkers.Copy(state)
        Checkers.Apply(child, move)

        local score = -negamax(child, depth - 1, -beta, -alpha)

        if score >= beta then
            return score
        end

        alpha = math.max(alpha, score)
    end

    return alpha
end

function m.CheckersBotMove(state, depth)
    Checkers = m.Checkers

    local best, bestScore = nil, -math.huge

    for _, move in ipairs(Checkers.AllMoves(state)) do
        local child = Checkers.Copy(state)
        Checkers.Apply(child, move)

        local score = -negamax(child, depth - 1, -math.huge, math.huge) + math.random() * 10

        if score > bestScore then
            best, bestScore = move, score
        end
    end

    if not best then
        return nil
    end

    local from, to = best.path[1], best.path[#best.path]

    for index, route in ipairs(Checkers.Routes(state, from, to)) do
        if Checkers.CaptureKey(route) == Checkers.CaptureKey(best) then
            return from, to, index
        end
    end

    return from, to
end
