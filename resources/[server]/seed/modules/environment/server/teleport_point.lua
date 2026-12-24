--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

local MAX_TELEPORT_DISTANCE <const> = 10.0

local function validateNode(playerId, nodeType, nodeId, maxDistance)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() or type(nodeId) ~= 'string' then
        return nil, 0x1
    end

    if player:GetSession('teleportLock') then
        return nil, 0x1
    end

    local data = m.GetNodeData and m.GetNodeData(nodeType, nodeId)

    if data and data.coords then
        local coords = data.coords

        if type(coords) == 'table' and coords.x and coords.y and coords.z then
            if not m.IsWithin(player:GetCoords(), coords, maxDistance or MAX_TELEPORT_DISTANCE) then
                return nil, 0x1
            end
        end
    end

    return data or {}
end

m:OnNetCb('teleport', function(playerId, reply, nodeId)
    local node, errorCode = validateNode(playerId, 'teleportPoints', nodeId)

    if not node then
        return reply(errorCode)
    end

    local player = SEED.GetPlayer(playerId)
    if not player then
        return reply(0x1)
    end

    player:SetSession('teleportLock', true)
    SetTimeout(1500, function()
        player:ClearSession('teleportLock')
    end)

    m:EmitClient('teleport', playerId, nodeId)
    reply(nil)
end)

m:OnNetCb('teleportElevator', function(playerId, reply, elevatorId, fromFloor, toFloor)
    local node, errorCode = validateNode(playerId, 'elevators', elevatorId)

    if not node then
        return reply(errorCode)
    end

    local player = SEED.GetPlayer(playerId)
    if not player then
        return reply(0x1)
    end

    local floors = node.floors or node.coords

    if type(floors) ~= 'table' or not floors[toFloor] then
        return reply(0x1)
    end

    player:SetSession('teleportLock', true)
    SetTimeout(2000, function()
        player:ClearSession('teleportLock')
    end)

    m:EmitClient('teleportElevator', playerId, elevatorId, toFloor, floors[toFloor])
    reply(nil)
end)
