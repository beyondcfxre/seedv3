--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local PERSIST_INTERVAL <const> = 60000

local function readStateFuel(entity)
    local level = Entity(entity).state.fuelLevel

    if type(level) == 'number' then
        return level
    end

    return nil
end

function m.SetVehicleFuelLevel(netId, level, onlyPlayerId)
    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return false
    end

    level = math.max(0.0, math.min(100.0, tonumber(level) or 0.0))

    Entity(entity).state:set('fuelLevel', level, true)

    if onlyPlayerId then
        m:EmitClient('fuelLevelSet', onlyPlayerId, netId, level)
    else
        local targets = {}

        for id, player in pairs(SEED.GetPlayers()) do
            if #(player:GetCoords() - GetEntityCoords(entity)) <= 100.0 then
                targets[#targets + 1] = id
            end
        end

        m:EmitClients('fuelLevelSet', targets, netId, level)
    end

    local vehicle = select(1, m.GetOwnedFromNetId(netId))

    if vehicle then
        vehicle.fuel = level
        m.Repository.Save(vehicle)
    end

    return true
end

function m.RestoreFuel(vehicle, netId)
    local entity = m.GetEntityFromNetId(netId)

    if entity and vehicle then
        Entity(entity).state:set('fuelLevel', vehicle.fuel or 100.0, true)
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(PERSIST_INTERVAL)

            for netId, vehicleId in pairs(m.ActiveVehicles) do
                local entity = m.GetEntityFromNetId(netId)

                if entity then
                    local vehicle = m.Repository.Get(vehicleId)
                    local level = readStateFuel(entity)

                    if vehicle and level then
                        vehicle.fuel = level
                        m.Repository.Save(vehicle)
                    end
                end
            end
        end
    end)
end)
