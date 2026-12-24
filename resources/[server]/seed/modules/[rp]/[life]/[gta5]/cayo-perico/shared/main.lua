--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cayo-perico')

if CHECK_SERVER_ID("hurricane") then
    function m.IsCoordsInIsland(coords)
        return false
    end

    return
end

m.ISLAND_COORDS = vec3(4840.571, -5174.425, 2.0)

function m.IsCoordsInIsland(coords)
    return #(coords - m.ISLAND_COORDS) < 2000.0
end

function m.ExchangeRate(from, to)
    local cfgCurrencies = GlobalCFG.Currencies

    local fromValue = (cfgCurrencies[from] or {}).cashValue or 1
    local toValue = (cfgCurrencies[to] or {}).cashValue or 1

    if toValue == 0 then
        return 1
    end

    return fromValue / toValue
end