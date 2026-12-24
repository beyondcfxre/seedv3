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

local PUSH <const> = CFG.Push or {}
local REQUEST_COOLDOWN <const> = (PUSH.RequestCooldown or 2) * 1000

local pushes = {}

local function getSpeed(entity)
    if GetEntitySpeed then
        return GetEntitySpeed(entity)
    end

    local velocity = GetEntityVelocity and GetEntityVelocity(entity)

    if velocity then
        return math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    end

    return 0.0
end

local function canPushEntity(player, entity)
    local playerCoords = player:GetCoords()

    if #(playerCoords - GetEntityCoords(entity)) > (PUSH.MaxDistance or 6.0) then
        return false
    end

    local class = GetVehicleClass(entity)

    if PUSH.ForbiddenClasses and PUSH.ForbiddenClasses[class] then
        return false
    end

    return true
end

m:OnNetCb('vehicle:startPush', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local entity = m.GetEntityFromNetId(netId)

    if not player or not entity then
        return reply('Invalid vehicle')
    end

    if not player:GetCharacterId() then
        return reply('No character')
    end

    if player:GetSession('trunk') then
        return reply('In a trunk')
    end

    local existing = pushes[playerId]
    local now = GetGameTimer()

    if existing then
        if existing.netId == netId then
            return reply(nil)
        end

        return reply('Already pushing another vehicle')
    end

    if GetVehiclePedIsIn and GetVehiclePedIsIn(player:GetPed(), false) ~= 0 then
        return reply('In a vehicle')
    end

    if not canPushEntity(player, entity) then
        return reply('Too far from the vehicle')
    end

    if getSpeed(entity) > (PUSH.MaxSpeed or 4.0) then
        return reply('Vehicle moving too fast')
    end

    pushes[playerId] = {
        netId = netId,
        startedAt = now,
        lastRequestAt = now,
    }

    reply(nil)
end)

m:OnNet('vehicle:stopPush', function(playerId)
    pushes[playerId] = nil
end)

local function revoke(playerId, reason)
    pushes[playerId] = nil
    m:EmitClient('vehicle:pushRevoked', playerId, reason)
end

SEED.On('player:dropped', function(player)
    pushes[player.source] = nil
end)

CreateThread(function()
    while true do
        Wait(1000)

        local now = GetGameTimer()

        for playerId, push in pairs(pushes) do
            local player = SEED.GetPlayer(playerId)
            local entity = m.GetEntityFromNetId(push.netId)

            if not player or not entity then
                pushes[playerId] = nil
            elseif now - push.startedAt > (PUSH.MaxDuration or 600000) then
                revoke(playerId, 'The push lasted too long')
            elseif #(player:GetCoords() - GetEntityCoords(entity)) > (PUSH.MaxDistance or 6.0) + 1.5 then
                revoke(playerId, 'Too far from the vehicle')
            elseif getSpeed(entity) > (PUSH.MaxSpeed or 4.0) then
                revoke(playerId, 'Vehicle moving too fast')
            elseif player:GetSession('trunk') then
                revoke(playerId, 'In a trunk')
            end
        end
    end
end)
