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

local FLIP <const> = CFG.Flip or {}
local FINISH_TOLERANCE <const> = 1500

local flips = {}

m:OnNetCb('vehicle:startFlip', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local entity = m.GetEntityFromNetId(netId)

    if not player or not entity then
        return reply('Invalid vehicle')
    end

    if flips[playerId] then
        return reply('Already flipping a vehicle')
    end

    local session = player:GetSession('lastFlipAt')

    if session and GetGameTimer() - session < (FLIP.RequestCooldown or 5) * 1000 then
        return reply('Please wait before trying again')
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > (FLIP.MaxDistance or 6.0) then
        return reply('Too far from the vehicle')
    end

    local ok, flipped = pcall(m.IsFlipped, entity)

    if not ok or not flipped then
        return reply('The vehicle is not flipped')
    end

    player:SetSession('lastFlipAt', GetGameTimer())

    flips[playerId] = {
        netId = netId,
        startedAt = GetGameTimer(),
    }

    reply(nil)
end)

m:OnNet('vehicle:finishFlip', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local flip = flips[playerId]

    if not player or not flip then
        return
    end

    flips[playerId] = nil

    local entity = m.GetEntityFromNetId(flip.netId)

    if not entity then
        return
    end

    if GetGameTimer() - flip.startedAt < (FLIP.Duration or 15000) - FINISH_TOLERANCE then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > (FLIP.MaxDistance or 6.0) + 1.5 then
        return
    end

    local coords = GetEntityCoords(entity)

    if SetEntityRotation then
        SetEntityRotation(entity, 0.0, 0.0, GetEntityHeading(entity), 2, true)
    end

    SetEntityCoords(entity, coords.x, coords.y, coords.z + (FLIP.LiftHeight or 0.5), false, false, false, false)

    SEED.Emit('vehicle:flipped', player, flip.netId)
end)

m:OnNet('vehicle:cancelFlip', function(playerId)
    if not flips[playerId] then
        return
    end

    flips[playerId] = nil
    SEED.Emit('vehicle:flipCancelled', playerId)
end)

SEED.On('player:dropped', function(player)
    flips[player.source] = nil
end)

CreateThread(function()
    while true do
        Wait(1000)

        for playerId, flip in pairs(flips) do
            local player = SEED.GetPlayer(playerId)
            local entity = m.GetEntityFromNetId(flip.netId)

            if not player or not entity then
                flips[playerId] = nil
            elseif player.character and player:GetSession('trunk') then
                flips[playerId] = nil
                m:EmitClient('vehicle:flipRevoked', playerId, 'In a trunk')
            elseif #(player:GetCoords() - GetEntityCoords(entity)) > (FLIP.MaxDistance or 6.0) + 2.0 then
                flips[playerId] = nil
                m:EmitClient('vehicle:flipRevoked', playerId, 'Too far from the vehicle')
            elseif GetGameTimer() - flip.startedAt > (FLIP.Duration or 15000) + 30000 then
                flips[playerId] = nil
                m:EmitClient('vehicle:flipRevoked', playerId, 'The effort lasted too long')
            end
        end
    end
end)
