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

local MAX_DISTANCE <const> = 3.0
local BMX_MODEL <const> = GetHashKey('bmx')

local function isOwnedBy(player, entity)
    return GetEntityModel(entity) == BMX_MODEL
end

m:OnNetCb('bmx:takeBack', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return reply(false)
    end

    local entity = S.GetEntity(netId)

    if not entity or not isOwnedBy(player, entity) then
        return reply(false)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > MAX_DISTANCE then
        return reply(false)
    end

    if not S.GiveItem(player, 'bmx', 1) then
        return reply(false)
    end

    DeleteEntity(entity)
    player:ClearSession('bmxEntity')

    reply(true)
end)

function m.SetBmxEntity(player, entity)
    player:SetSession('bmxEntity', entity)
end

function m.OnBmxUsed(player)
    if player:GetSession('bmxEntity') and DoesEntityExist(player:GetSession('bmxEntity')) then
        player:Notify(i18n('items_bmx_already_out'))
        return false
    end

    return true
end

SEED.On('player:dropped', function(player)
    local entity = player:GetSession('bmxEntity')

    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end)
