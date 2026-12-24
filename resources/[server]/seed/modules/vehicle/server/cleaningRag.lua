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

local MAX_DISTANCE <const> = 5.0

m:OnNet('cleaningRagUsed', function(playerId, netId)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not vehicle or not entity then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > MAX_DISTANCE then
        return
    end

    vehicle.extra = vehicle.extra or {}
    vehicle.extra.lastCleanedAt = os.time()
    vehicle.extra.lastCleanedBy = player:GetCharacterId()

    m.Repository.Save(vehicle)

    SEED.Emit('vehicle:cleaned', vehicle, player)
end)
