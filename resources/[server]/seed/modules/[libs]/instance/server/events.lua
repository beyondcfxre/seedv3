--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('instance')

if not m then
    return
end

SEED.On('player:dropped', function(player)
    local instanceId = m.playerInstance and m.playerInstance[player.source]

    if not instanceId then
        return
    end

    local instance = m.GetInstance(instanceId)

    if not instance or instance.hostServerId ~= player.source then
        return
    end

    local newHost = nil

    for playerId in pairs(instance.players) do
        if playerId ~= player.source then
            newHost = playerId
            break
        end
    end

    if newHost then
        m.SetHost(instanceId, newHost)
    else
        m.CloseInstance(instanceId)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    if not SetPlayerRoutingBucket then
        return
    end

    for playerId in pairs(m.playerInstance or {}) do
        SetPlayerRoutingBucket(playerId, 0)
    end
end)

SEED.Emit('instance:ready')
