--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

local S = m.Server

local ERRORS <const> = {
    GENERIC = 0x1,
    TOO_FAR = 0x2,
    REPEATED = 0x3,
    ALREADY_HAVE = 0x4,
    CANT_NOW = 0x5,
}

if not SEED.GetItem('brick') then
    SEED.RegisterItem('brick', i18n('brick'), {
        category = 'weapon',
        icon = 'brick',
        weight = 2.0,
        isUnique = true,
        objectModel = GetHashKey('prop_brick_0a')
    })
end

m:OnNetCb('tryToTakeBrick', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(ERRORS.GENERIC)
    end

    if player:GetSession('cuffed') or player:GetSession('brick') then
        return reply(ERRORS.CANT_NOW)
    end

    local ped = player:GetPed()

    if not ped or ped == 0 or IsEntityDead(ped) then
        return reply(ERRORS.CANT_NOW)
    end

    if player:HasItem('brick', 1) then
        return reply(ERRORS.ALREADY_HAVE)
    end

    local added = player:AddItem('brick', 1)

    if not added then
        return reply(ERRORS.GENERIC)
    end

    player:SetSession('brick', added.uid or added.uniqueId or added.id)

    reply(nil)
end)

SEED.On('player:characterDropped', function(player)
    player:ClearSession('brick')
end)
