--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CFG = m:CFG()

local SLOP <const> = 1500

local function pending(player)
    return player:GetSession('slimJim')
end

local function clearPending(player)
    player:ClearSession('slimJim')
end

m:OnNetCb('slimJim:begin', function(playerId, reply, netId, door)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return reply(false)
    end

    if pending(player) then
        return reply(false)
    end

    if not S.HasItem(player, 'slim_jim', 1) then
        return reply(false)
    end

    local entity = S.GetEntity(netId)

    if not entity or GetEntityType(entity) ~= 2 then
        return reply(false)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > (CFG.SlimJim.MaxDistance or 5.0) then
        return reply(false)
    end

    player:SetSession('slimJim', {
        netId = netId,
        door = math.tointeger(door) or 0,
        startedAt = GetGameTimer(),
        startCoords = GetEntityCoords(entity),
    })

    reply(true)
end)

m:OnNet('slimJim:cancel', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        clearPending(player)
    end
end)

m:OnNet('slimJim:finish', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local work = player and pending(player)

    if not player or not work then
        return
    end

    clearPending(player)

    local duration = CFG.SlimJim.Duration or 20000

    if GetGameTimer() - work.startedAt < duration - SLOP then
        return
    end

    local entity = S.GetEntity(work.netId)

    if not entity then
        player:Notify(i18n('items_slim_jim_slipped'))
        return
    end

    if #(GetEntityCoords(entity) - work.startCoords) > (CFG.SlimJim.MaxVehicleDrift or 1.0) then
        player:Notify(i18n('items_slim_jim_slipped'))
        return
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > (CFG.SlimJim.MaxDistance or 5.0) then
        player:Notify(i18n('too_far'))
        return
    end

    player:Notify(i18n('items_slim_jim_unlocked'))

    local vehicleMod = Modules.Get('vehicle')

    if vehicleMod and type(vehicleMod.UnlockDoorFromServer) == 'function' then
        vehicleMod.UnlockDoorFromServer(entity, work.door, player)
    end

    SEED.Emit('vehicle:doorUnlocked', player, work.netId, work.door)
    S.Log(player, 'items.slim_jim.unlocked', '${actor} a déverrouillé un véhicule', {
        netId = work.netId,
    })
end)
