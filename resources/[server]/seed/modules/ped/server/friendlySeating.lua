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

local MAX_FRIENDLY_DISTANCE <const> = 15.0

m:OnNet('requestFriendlyDriver', function(playerId, driverId, vehicleNetId)
    local player = SEED.GetPlayer(playerId)
    local driver = SEED.GetPlayer(tonumber(driverId))

    if not player or not driver or not player:GetCharacter() or not driver:GetCharacter() then
        return
    end

    if m.IsKnockedOut(playerId) or m.IsKnockedOut(driver.source) then
        return
    end

    if #(player:GetCoords() - driver:GetCoords()) > MAX_FRIENDLY_DISTANCE then
        return
    end

    local netId = tonumber(vehicleNetId)

    if not netId then
        return
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then
        return
    end

    m:EmitClient('setFriendlyDriver', driver.source, netId)
end)

exports('canUseFriendlySeating', function(playerId)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and not m.IsKnockedOut(playerId)
end)
