--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()

m.STATION_RADIUS = 80.0

local DISABLED_RADIUS <const> = 25.0

local function toVec3(v)
    if type(v) == 'vector3' or type(v) == 'vector4' then
        return vector3(v.x, v.y, v.z)
    end

    if type(v) == 'table' and v.x and v.y and v.z then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

m.ToVec3 = toVec3

function m.GetStationPlaces()
    local places = {}

    for _, zone in ipairs(CFG.Zones or {}) do
        local coords = toVec3(zone.coords)

        if coords then
            places[#places + 1] = coords
        end
    end

    for _, pump in ipairs(CFG.SpawnedPumps or {}) do
        local coords = toVec3(pump.coords)

        if coords then
            places[#places + 1] = coords
        end
    end

    local editor = Modules.Get('world-editor')
    local ok, nodes = pcall(function()
        return editor and editor.GetNodesOfType and editor.GetNodesOfType('gas-stations') or {}
    end)

    if ok and type(nodes) == 'table' then
        for _, node in pairs(nodes) do
            if not node.nodeDisabled then
                local coords = toVec3(node.coords or (node.values and node.values.coords))

                if coords then
                    places[#places + 1] = coords
                end

                for _, pump in ipairs(node.pumps or (node.values and node.values.pumps) or {}) do
                    local pumpCoords = type(pump) == 'table' and toVec3(pump.coords)

                    if pumpCoords then
                        places[#places + 1] = pumpCoords
                    end
                end
            end
        end
    end

    return places
end

local placesCache, placesCachedAt = nil, 0

function m.FindStation(coords)
    if not placesCache or GetGameTimer() - placesCachedAt > 30000 then
        placesCache, placesCachedAt = m.GetStationPlaces(), GetGameTimer()
    end

    local best, bestDistance = nil, m.STATION_RADIUS

    for i = 1, #placesCache do
        local distance = #(coords - placesCache[i])

        if distance <= bestDistance then
            best, bestDistance = placesCache[i], distance
        end
    end

    return best
end

function m.IsOutOfService(coords)
    for _, station in ipairs(CFG.DisabledGasStations or {}) do
        local place = toVec3(station)

        if place and #(coords - place) < DISABLED_RADIUS then
            return true
        end
    end

    return false
end

m:OnStart(function()
    m:Thread(function()
        while DB and DB.IsReady and not DB.IsReady() do
            Wait(500)
        end

        Wait(3000)

        IO.Debug(('gas-stations-gta5: %d station place(s)'):format(#m.GetStationPlaces()))
    end)
end)
