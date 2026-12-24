--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Geometry = {}

local OUIJA_TOP <const> = 0.018
local OUIJA_TEXTURE <const> = 1024

Geometry.Top = OUIJA_TOP
Geometry.PlanchetteWindow = vec3(0.0, 0.025, 0.0)

local OUIJA_SPOTS <const> = {
    A = { 120, 364 }, B = { 178, 321 }, C = { 248, 285 }, D = { 306, 268 }, E = { 374, 250 }, F = { 438, 241 }, G = { 502, 236 },
    H = { 576, 240 }, I = { 636, 248 }, J = { 686, 259 }, K = { 752, 282 }, L = { 814, 310 }, M = { 890, 350 },
    N = { 121, 506 }, O = { 182, 458 }, P = { 231, 428 }, Q = { 306, 396 }, R = { 369, 374 }, S = { 434, 357 }, T = { 498, 350 },
    U = { 580, 355 }, V = { 637, 368 }, W = { 711, 397 }, X = { 778, 424 }, Y = { 846, 454 }, Z = { 894, 510 },
    ["1"] = { 230, 568 }, ["2"] = { 281, 568 }, ["3"] = { 340, 568 }, ["4"] = { 404, 568 }, ["5"] = { 469, 568 },
    ["6"] = { 532, 568 }, ["7"] = { 594, 568 }, ["8"] = { 654, 568 }, ["9"] = { 718, 568 }, ["0"] = { 784, 568 },
    YES = { 232, 102 }, NO = { 790, 103 }, GOODBYE = { 505, 680 }, REST = { 505, 470 },
}

function Geometry.Spot(key)
    local spot = OUIJA_SPOTS[key]
    if not spot then
        return nil
    end

    local u, v = spot[1] / OUIJA_TEXTURE, spot[2] / OUIJA_TEXTURE
    local x = (u - 0.5) / 0.4901 * 0.22
    local y = -(v - 0.37695) / 0.31555 * 0.1468

    return vec3(x, y, OUIJA_TOP)
end

function Geometry.SpotAt(x, y, radius)
    local best, bestDistance = nil, radius

    for key in pairs(OUIJA_SPOTS) do
        local spot = key ~= "REST" and Geometry.Spot(key)
        local distance = spot and #(vec2(spot.x, spot.y) - vec2(x, y))

        if distance and distance < bestDistance then
            best, bestDistance = key, distance
        end
    end

    return best
end

m.OuijaGeometry = Geometry
