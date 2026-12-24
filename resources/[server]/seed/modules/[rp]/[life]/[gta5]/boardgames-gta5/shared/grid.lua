--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local GRID_HALF_X <const> = 0.2025
local GRID_HALF_Y <const> = 0.2046
local GRID_TOP <const> = 0.0305
local GRAVEYARD_WIDTH <const> = 0.4

local function MakeGrid(size)
    local Grid = { Size = size, Top = GRID_TOP, Width = GRID_HALF_X * 2, Length = GRID_HALF_Y * 2 }

    function Grid.Square(square)
        local file, rank = square % size, square // size
        local x = -GRID_HALF_X + (rank + 0.5) * (GRID_HALF_X * 2 / size)
        local y = GRID_HALF_Y - (file + 0.5) * (GRID_HALF_Y * 2 / size)

        return vec3(x, y, GRID_TOP)
    end

    function Grid.SquareAt(localX, localY)
        local rank = math.floor((localX + GRID_HALF_X) / (GRID_HALF_X * 2 / size))
        local file = math.floor((GRID_HALF_Y - localY) / (GRID_HALF_Y * 2 / size))

        if rank < 0 or rank >= size or file < 0 or file >= size then
            return nil
        end

        return rank * size + file
    end

    function Grid.SquareSize()
        return GRID_HALF_X * 2 / size, GRID_HALF_Y * 2 / size
    end

    function Grid.Graveyard(color, index)
        local side = color == m.Colors.WHITE and 1 or -1
        local row = (index - 1) // size
        local col = (index - 1) % size

        return vec3((GRID_HALF_X - (col + 0.5) * GRAVEYARD_WIDTH / size) * side, (GRID_HALF_Y + 0.085 + row * 0.04) * side, 0.0)
    end

    return Grid
end

m.Grid = MakeGrid(8)
m.DraughtsGrid = MakeGrid(10)
