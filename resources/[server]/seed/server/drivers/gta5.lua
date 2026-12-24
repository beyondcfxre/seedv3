--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

GTA5 = GTA5 or {}

function GTA5.GetPlayerPed(player)
    return player:GetPed()
end

function GTA5.GetPedCoords(ped)
    return GetEntityCoords(ped)
end

function GTA5.GetPedHeading(ped)
    return GetEntityHeading(ped)
end

function GTA5.GetPedVehicle(ped)
    if not GetVehiclePedIsIn then
        return nil
    end

    local vehicle = GetVehiclePedIsIn(ped, false)
    return vehicle ~= 0 and vehicle or nil
end

function GTA5.GetPedArmour(ped)
    return GetPedArmour(ped)
end

function GTA5.GetVehiclePlate(vehicle)
    return GetVehicleNumberPlateText(vehicle)
end

function GTA5.GetVehicleClass(vehicle)
    return GetVehicleClass(vehicle)
end

function GTA5.IsVehicleDestroyed(vehicle)
    return IsEntityDead(vehicle) or GetVehicleEngineHealth(vehicle) <= -100.0
end

function GTA5.GetVehicleFromNetId(source)
    local netId = tonumber(source)

    if not netId then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    if GetEntityType(entity) ~= 2 then
        return nil
    end

    return entity
end

function GTA5.GetNetId(entity)
    return NetworkGetNetworkIdFromEntity(entity)
end

function GTA5.GetEntityCoordsFromNetId(netId)
    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    return GetEntityCoords(entity)
end

function GTA5.SetEntityRoutingBucketForPlayer(player, netId)
    local entity = NetworkGetEntityFromNetworkId(netId)
    local bucket = player:GetSession('routingBucket') or 0

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        SetEntityRoutingBucket(entity, bucket)
        return true
    end

    return false
end

function GTA5.GetEntityState(entity)
    return _G.Entity(entity).state
end
