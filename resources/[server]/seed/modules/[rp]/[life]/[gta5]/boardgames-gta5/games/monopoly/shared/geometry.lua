--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Geometry = {}

local MONO_SIZE <const> = 0.5
local MONO_TOP <const> = 0.012
local MONO_TEXTURE <const> = 2048
local MONO_CORNER <const> = 270
local MONO_CELL <const> = (MONO_TEXTURE - 2 * MONO_CORNER) / 9
local TOKEN_OFFSETS <const> = { vec3(-0.009, -0.009, 0), vec3(0.009, -0.009, 0), vec3(-0.009, 0.009, 0), vec3(0.009, 0.009, 0), vec3(0, -0.018, 0), vec3(0, 0.018, 0) }
local JAIL_OFFSETS <const> = { vec3(-0.008, -0.008, 0), vec3(0.008, -0.008, 0), vec3(-0.008, 0.008, 0), vec3(0.008, 0.008, 0), vec3(0, 0, 0), vec3(0, 0.016, 0) }

Geometry.Top = MONO_TOP

local function monoPixel(px, py)
    return vec3((px / MONO_TEXTURE - 0.5) * MONO_SIZE, (0.5 - py / MONO_TEXTURE) * MONO_SIZE, MONO_TOP)
end

local function monoCenter(square)
    local S, C, W = MONO_TEXTURE, MONO_CORNER, MONO_CELL

    if square == 0 then return S - C / 2, S - C / 2, 0 end
    if square == 10 then return C / 2, S - C / 2, 1 end
    if square == 20 then return C / 2, C / 2, 2 end
    if square == 30 then return S - C / 2, C / 2, 3 end

    if square < 10 then return S - C - (square - 0.5) * W, S - C / 2, 0 end
    if square < 20 then return C / 2, S - C - (square - 10.5) * W, 1 end
    if square < 30 then return C + (square - 20.5) * W, C / 2, 2 end

    return S - C / 2, C + (square - 30.5) * W, 3
end

function Geometry.Square(square)
    local px, py, side = monoCenter(square)

    return monoPixel(px, py), side * -90.0
end

function Geometry.TokenSpot(square, slot, count)
    local center, heading = Geometry.Square(square)
    local offset = count > 1 and TOKEN_OFFSETS[(slot - 1) % #TOKEN_OFFSETS + 1] or vec3(0, 0, 0)

    return center + offset, heading
end

function Geometry.JailSpot(slot)
    local center = monoPixel(MONO_CORNER * 0.69, MONO_TEXTURE - MONO_CORNER * 0.69)

    return center + JAIL_OFFSETS[(slot - 1) % #JAIL_OFFSETS + 1]
end

function Geometry.HouseSpot(square, index)
    local px, py, side = monoCenter(square)
    local band = MONO_CORNER - MONO_CORNER * 0.11
    local along = (index - 2.5) * MONO_CELL * 0.2

    if side == 0 then
        px, py = px + along, MONO_TEXTURE - band
    elseif side == 1 then
        px, py = band, py + along
    elseif side == 2 then
        px, py = px - along, band
    else
        px, py = MONO_TEXTURE - band, py - along
    end

    return monoPixel(px, py), side * -90.0
end

function Geometry.DiceSpot(index)
    return vec3(-0.03 + index * 0.025, -0.06, MONO_TOP)
end

m.MonopolyGeometry = Geometry
