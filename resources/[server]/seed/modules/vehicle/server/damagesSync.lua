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

local SYNC_INTERVAL <const> = 5000
local MAX_DEFORMATION_POINTS <const> = 4096

local function sanitize(damages)
    if type(damages) ~= 'table' then
        return {}
    end

    local clean = {
        windowsIntact = type(damages.windowsIntact) == 'table' and damages.windowsIntact or nil,
        tyresBurst = type(damages.tyresBurst) == 'table' and damages.tyresBurst or nil,
        deformation = nil,
    }

    if type(damages.deformation) == 'table' and #damages.deformation <= MAX_DEFORMATION_POINTS then
        local points = {}

        for i = 1, #damages.deformation do
            local point = damages.deformation[i]

            if type(point) == 'table' then
                points[i] = {
                    x = tonumber(point.x) or 0.0,
                    y = tonumber(point.y) or 0.0,
                    z = tonumber(point.z) or 0.0,
                }
            end
        end

        clean.deformation = points
    end

    return clean
end

local function apply(netId, damages)
    local vehicle = select(1, m.GetOwnedFromNetId(netId))

    if not vehicle then
        return false
    end

    local now = GetGameTimer()

    if vehicle.lastDamagesSync and now - vehicle.lastDamagesSync < SYNC_INTERVAL then
        return false
    end

    vehicle.lastDamagesSync = now
    vehicle.damages = sanitize(damages)

    m.Repository.Save(vehicle)

    return true
end

m:OnNet('syncVehicleDamages', function(playerId, netId, damages)
    local vehicle = select(1, m.GetOwnedFromNetId(netId))

    if not vehicle then
        return
    end

    local player = SEED.GetPlayer(playerId)

    if not player or not m.CanAccessVehicle(player, vehicle) then
        return
    end

    apply(netId, damages)
end)

m:OnNet('syncVehiclesDamages', function(playerId, vehiclesDamages)
    local player = SEED.GetPlayer(playerId)

    if not player or type(vehiclesDamages) ~= 'table' then
        return
    end

    for i = 1, math.min(#vehiclesDamages, 50) do
        local entry = vehiclesDamages[i]

        if type(entry) == 'table' then
            local netId = tonumber(entry[1]) or 0
            local vehicle = select(1, m.GetOwnedFromNetId(netId))

            if vehicle and m.CanAccessVehicle(player, vehicle) then
                apply(netId, entry[2])
            end
        end
    end
end)

function m.RequestVehicleDamages(netId, playerId)
    m:EmitClient('sendVehicleDamages', playerId, netId)
end
