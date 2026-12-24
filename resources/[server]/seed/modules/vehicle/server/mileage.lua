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

local CFG = m:CFG()

function m.GetWear(vehicle)
    return m.GetMileageWearTier(vehicle.mileage or 0.0)
end

function m.SendMileage(playerId, netId)
    local vehicle = select(1, m.GetOwnedFromNetId(netId))

    if not vehicle then
        return
    end

    local wear = m.GetWear(vehicle)

    m:EmitClient('mileageUpdated', playerId, netId, vehicle.mileage or 0.0, wear or { km = 0, topSpeedLoss = 0, powerLoss = 0 })
end

m:OnNet('requestMileage', function(playerId, netId)
    m.SendMileage(playerId, netId)
end)

function m.AddMileage(vehicle, km)
    km = tonumber(km)

    if not vehicle or not km or km <= 0 or km > 100.0 then
        return nil
    end

    local previous = m.GetWear(vehicle)

    vehicle.mileage = (vehicle.mileage or 0.0) + km
    m.Repository.Save(vehicle)

    local current = m.GetWear(vehicle)

    if current and (not previous or current.km > previous.km) then
        return current
    end

    return nil
end

m:OnStart(function()
    m:Thread(function()
        local lastPosition = {}

        while true do
            Wait(30000)

            for netId, vehicleId in pairs(m.ActiveVehicles) do
                local entity = m.GetEntityFromNetId(netId)

                if entity then
                    local vehicle = m.Repository.Get(vehicleId)
                    local coords = GetEntityCoords(entity)
                    local previous = lastPosition[netId]

                    lastPosition[netId] = { x = coords.x, y = coords.y, z = coords.z }

                    if vehicle and previous then
                        local dx, dy = coords.x - previous.x, coords.y - previous.y
                        local distance = math.sqrt(dx * dx + dy * dy) / 1000.0

                        if distance > 0.0 and distance < 1.0 then
                            vehicle.mileage = (vehicle.mileage or 0.0) + distance
                            m.Repository.Save(vehicle)
                        end
                    end
                else
                    lastPosition[netId] = nil
                end
            end
        end
    end)
end)
