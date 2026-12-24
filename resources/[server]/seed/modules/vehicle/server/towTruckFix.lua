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

local MAX_ATTACH_DISTANCE <const> = 8.0

local function entityOf(netId)
    return m.GetEntityFromNetId(netId)
end

m:OnNet('attachVehicleToTowTruck', function(playerId, vehicleNetId, towTruckNetId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = entityOf(vehicleNetId)
    local towTruck = entityOf(towTruckNetId)

    if not player or not vehicle or not towTruck then
        return
    end

    if #(GetEntityCoords(vehicle) - GetEntityCoords(towTruck)) > MAX_ATTACH_DISTANCE then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(towTruck)) > MAX_ATTACH_DISTANCE * 2 then
        return
    end

    Entity(vehicle).state:set('attachedToTowTruck', tonumber(towTruckNetId), true)

    SEED.Emit('vehicle:attachedToTowTruck', player, vehicleNetId, towTruckNetId)
end)

m:OnNet('detachVehicleFromTowTruck', function(playerId, vehicleNetId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = entityOf(vehicleNetId)

    if not player or not vehicle then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(vehicle)) > MAX_ATTACH_DISTANCE * 2 then
        return
    end

    Entity(vehicle).state:set('attachedToTowTruck', nil, true)

    SEED.Emit('vehicle:detachedFromTowTruck', player, vehicleNetId)
end)

m:OnNetCb('setBoatAnchor', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not entity then
        return reply(false)
    end

    local ped = player:GetPed()

    if not GetVehiclePedIsIn or GetVehiclePedIsIn(ped, false) ~= entity then
        return reply(false)
    end

    local state = Entity(entity).state
    local anchored = state.anchored == true

    state:set('anchored', not anchored, true)

    if vehicle then
        vehicle.extra = vehicle.extra or {}
        vehicle.extra.anchored = not anchored
        m.Repository.Save(vehicle)
    end

    reply(true)
end)
