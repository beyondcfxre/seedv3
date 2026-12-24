--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local WIN <const> = 100000
local ORDER <const> = { 3, 2, 4, 1, 5, 0, 6 }
local WINDOW_SCORES <const> = { 0, 2, 10, 0 }
local CENTER_SCORE <const> = 3

local YIELD_EVERY <const> = 200

local ConnectFour
local nodes = 0

local function evaluate(state, color)
    local board, cols, rows = state.board, ConnectFour.COLS, ConnectFour.ROWS
    local score = 0

    for row = 0, rows - 1 do
        if board[ConnectFour.Cell(3, row) + 1] == color then
            score += CENTER_SCORE
        elseif board[ConnectFour.Cell(3, row) + 1] ~= m.EMPTY then
            score -= CENTER_SCORE
        end
    end

    for _, d in ipairs({ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }) do
        for col = 0, cols - 1 do
            for row = 0, rows - 1 do
                local endCol, endRow = col + d[1] * 3, row + d[2] * 3

                if endCol < cols and endRow >= 0 and endRow < rows then
                    local mine, theirs = 0, 0

                    for i = 0, 3 do
                        local piece = board[ConnectFour.Cell(col + d[1] * i, row + d[2] * i) + 1]

                        if piece == color then
                            mine += 1
                        elseif piece ~= m.EMPTY then
                            theirs += 1
                        end
                    end

                    if theirs == 0 then
                        score += WINDOW_SCORES[mine + 1]
                    elseif mine == 0 then
                        score -= WINDOW_SCORES[theirs + 1]
                    end
                end
            end
        end
    end

    return score
end

local function negamax(state, depth, alpha, beta)
    nodes += 1

    if nodes % YIELD_EVERY == 0 then
        Wait(0)
    end

    if state.moves == ConnectFour.COLS * ConnectFour.ROWS then
        return 0
    end

    if depth == 0 then
        return evaluate(state, state.turn)
    end

    for _, col in ipairs(ORDER) do
        if ConnectFour.CanPlay(state, col) then
            local _, row = ConnectFour.Apply(state, col)
            local score

            if ConnectFour.LineThrough(state.board, col, row) then
                score = WIN + depth
            else
                score = -negamax(state, depth - 1, -beta, -alpha)
            end

            ConnectFour.Undo(state, col)

            if score >= beta then
                return score
            end

            alpha = math.max(alpha, score)
        end
    end

    return alpha
end

function m.ConnectFourBotMove(state, depth)
    ConnectFour = m.ConnectFour

    local search = ConnectFour.Copy(state)
    local best, bestScore = nil, -math.huge

    for _, col in ipairs(ORDER) do
        if ConnectFour.CanPlay(search, col) then
            local _, row = ConnectFour.Apply(search, col)
            local score

            if ConnectFour.LineThrough(search.board, col, row) then
                score = WIN + depth
            else
                score = -negamax(search, depth - 1, -math.huge, math.huge) + math.random() * 2
            end

            ConnectFour.Undo(search, col)

            if score > bestScore then
                best, bestScore = col, score
            end
        end
    end

    return best, best
end
