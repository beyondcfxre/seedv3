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

local RAM_COOLDOWN <const> = 5
local MAX_DISTANCE <const> = 3.0

S.Register('ram', 'Bélier', {
    category = 'tool',
    icon = 'ram',
    weight = 3.0,
    isIllegal = true
})

function m.UseRam(player, netId, door)
    if not S.CanAct(player) then
        return false, i18n('cant_do_action_now')
    end

    if os.time() - (player:GetSession('ram:lastUse') or 0) < RAM_COOLDOWN then
        return false, i18n('action_repeated_too_fast')
    end

    if not S.HasItem(player, 'ram', 1) then
        return false, i18n('generic_error')
    end

    local entity = S.GetEntity(netId)

    if not entity or #(player:GetCoords() - GetEntityCoords(entity)) > MAX_DISTANCE then
        return false, i18n('too_far')
    end

    player:SetSession('ram:lastUse', os.time())

    SEED.Emit('door:rammed', player, netId, math.tointeger(door) or 0)
    S.Log(player, 'items.ram.used', '${actor} a utilisé un bélier', {
        netId = netId,
    })

    return true
end

m:OnNetCb('ram:use', function(playerId, reply, netId, door)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(false, 0x1)
    end

    local ok, err = m.UseRam(player, netId, door)

    reply(ok, (not ok) and err or nil)
end)
