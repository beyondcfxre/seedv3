--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('ped')
if not m then
    return
end

local attached = {}

local function attachedCount(vehicleNetId)
    local riders = attached[vehicleNetId]

    if not riders then
        return 0
    end

    local count = 0
    for _ in pairs(riders) do
        count = count + 1
    end

    return count
end

m:OnNetCb('tryAttachVehicle', function(playerId, reply, vehicleNetId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() or m.IsKnockedOut(playerId) then
        return reply(0x1)
    end

    local netId = tonumber(vehicleNetId)
    local entity = netId and NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then
        return reply(0x1)
    end

    local allowed = m.GetAllowedAttachingVehicle and m.GetAllowedAttachingVehicle(GetEntityModel(entity))

    if not allowed then
        return reply(0x1)
    end

    if attachedCount(netId) >= (allowed.maxAttachedPlayers or 1) then
        return reply(0x1)
    end

    if player:GetSession('attachedVehicleNetId') then
        return reply(0x1)
    end

    attached[netId] = attached[netId] or {}
    attached[netId][playerId] = true
    player:SetSession('attachedVehicleNetId', netId)

    reply(nil)
end)

m:OnNet('detachVehicle', function(playerId, vehicleNetId)
    local netId = tonumber(vehicleNetId)

    if not netId then
        return
    end

    if attached[netId] then
        attached[netId][playerId] = nil

        if not next(attached[netId]) then
            attached[netId] = nil
        end
    end

    local player = SEED.GetPlayer(playerId)
    if player then
        player:ClearSession('attachedVehicleNetId')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source

    for netId, riders in pairs(attached) do
        riders[src] = nil

        if not next(riders) then
            attached[netId] = nil
        end
    end
end)
