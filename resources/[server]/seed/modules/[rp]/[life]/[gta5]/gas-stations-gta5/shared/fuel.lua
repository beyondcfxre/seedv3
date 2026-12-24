--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')

local Fuel = {}

local MAX_LITERS <const> = 200.0

function Fuel.ClampLiters(liters, cap)
    liters = tonumber(liters)

    if not liters or liters ~= liters then
        return 0.0
    end

    return math.max(0.0, math.min(liters, cap or MAX_LITERS, MAX_LITERS))
end

function Fuel.Affordable(funds, literPrice)
    if literPrice <= 0 then
        return MAX_LITERS
    end

    return math.min(MAX_LITERS, math.floor(math.max(0.0, funds) / literPrice * 10.0) / 10.0)
end

function Fuel.Cost(liters, literPrice)
    return math.floor(liters * literPrice + 1e-6)
end

function Fuel.Step(s, dt)
    local limit, reason = s.room, 'full'

    if s.budget < limit then
        limit, reason = s.budget, 'budget'
    end

    local liters = math.min(s.liters + s.rate * math.max(dt, 0.0), limit)

    return liters, liters >= limit and reason or nil
end

function Fuel.PumpKey(coords)
    return ('%d:%d:%d'):format(math.floor(coords.x * 2 + 0.5), math.floor(coords.y * 2 + 0.5), math.floor(coords.z * 2 + 0.5))
end

function Fuel.SlotKey(coords, side)
    return ('%s#%d'):format(Fuel.PumpKey(coords), side)
end

m.Fuel = Fuel
