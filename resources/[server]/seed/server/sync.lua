--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local function savePosition(player)
    local character = player:GetCharacter()

    if not character then
        return
    end

    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return
    end

    local coords = GetEntityCoords(ped)

    if coords.x == 0.0 and coords.y == 0.0 and coords.z == 0.0 then
        return
    end

    character.lastPosition = { x = coords.x, y = coords.y, z = coords.z }
    character.lastHeading = GetEntityHeading(ped)
end

SEED.SavePlayerPosition = savePosition

local function onPositionReady(player)
    player:SetSession('positionReady', true)

    local character = player:GetCharacter()

    if not character then
        return
    end

    SEED.SyncItemsToClient(player.source)
    SEED.SendCommandsSuggestions(player.source)

    SEED.SendEarlyInfo(player.source)

    if character.statuses then
        for statusType, status in pairs(character.statuses) do
            local amount = status

            if type(status) == 'table' then
                amount = status.amount
            end

            SEED.EmitClient('status:amountUpdated', player.source, statusType, tonumber(amount) or 0)
        end
    end

    SEED.Emit('player:positionReady', player)
end

SEED.OnNet('positionUpdateReady', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and not player:GetSession('positionReady') then
        onPositionReady(player)
    end
end)

SEED.OnNet('setEntityOwner:success', function(playerId, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(netId) ~= 'number' then
        return
    end

    player:SetSession('ownedEntityNetId', netId)
    SEED.Emit('player:entityOwnerClaimed', player, netId)
end)

SEED.OnNet('askForDoorStateChange', function(playerId, doorHash, state)
    SEED.Emit('door:stateChangeAsked', playerId, doorHash, state)
end)

SEED.OnNet('getEntityDebugs:cb', function(playerId, debugs)
    SEED.Emit('entity:debugs', playerId, debugs)
end)

CreateThread(function()
    local interval = GlobalCFG.SpawnPositionUpdateInterval or 30000

    while true do
        Wait(interval)

        for _, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                savePosition(player)
                player:SaveCharacter()
            end
        end
    end
end)
