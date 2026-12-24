--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local ConnectFour = {}

local EMPTY <const> = m.EMPTY
local WHITE <const> = m.Colors.WHITE
local COLS <const> = 7
local ROWS <const> = 6
local LINES <const> = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }

ConnectFour.COLS = COLS
ConnectFour.ROWS = ROWS

function ConnectFour.Cell(col, row)
    return row * COLS + col
end

function ConnectFour.New()
    local board, heights = {}, {}

    for i = 1, COLS * ROWS do
        board[i] = EMPTY
    end

    for col = 1, COLS do
        heights[col] = 0
    end

    return { board = board, heights = heights, turn = WHITE, moves = 0 }
end

function ConnectFour.Copy(state)
    return { board = table.clone(state.board), heights = table.clone(state.heights), turn = state.turn, moves = state.moves }
end

function ConnectFour.CanPlay(state, col)
    return col >= 0 and col < COLS and state.heights[col + 1] < ROWS
end

function ConnectFour.LineThrough(board, col, row)
    local color = board[ConnectFour.Cell(col, row) + 1]

    for _, d in ipairs(LINES) do
        local line = { ConnectFour.Cell(col, row) }

        for _, sign in ipairs({ 1, -1 }) do
            local c, r = col + d[1] * sign, row + d[2] * sign

            while c >= 0 and c < COLS and r >= 0 and r < ROWS and board[ConnectFour.Cell(c, r) + 1] == color do
                line[#line + 1] = ConnectFour.Cell(c, r)
                c, r = c + d[1] * sign, r + d[2] * sign
            end
        end

        if #line >= 4 then
            return line
        end
    end
end

function ConnectFour.Apply(state, col)
    local row = state.heights[col + 1]
    local cell = ConnectFour.Cell(col, row)

    state.board[cell + 1] = state.turn
    state.heights[col + 1] = row + 1
    state.turn = m.OtherColor(state.turn)
    state.moves += 1

    return cell, row
end

function ConnectFour.Undo(state, col)
    local row = state.heights[col + 1] - 1

    state.board[ConnectFour.Cell(col, row) + 1] = EMPTY
    state.heights[col + 1] = row
    state.turn = m.OtherColor(state.turn)
    state.moves -= 1
end

function ConnectFour.Play(state, from, to)
    if from ~= to or not ConnectFour.CanPlay(state, from) then
        return nil
    end

    local color = state.turn
    local cell, row = ConnectFour.Apply(state, from)
    local info = { from = cell, to = cell, col = from, row = row, color = color }
    local line = ConnectFour.LineThrough(state.board, from, row)

    if line then
        info.line = line
        info.over = m.GameEndReasons.FOUR_IN_A_ROW
    elseif state.moves == COLS * ROWS then
        info.over = m.GameEndReasons.BOARD_FULL
    end

    return info
end

m.ConnectFour = ConnectFour
