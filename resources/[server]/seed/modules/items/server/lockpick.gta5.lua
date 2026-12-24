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

local KITS <const> = {
    lockpick = true,
    advanced_lockpick = true,
}

function m.HasLockpick(player, kitName)
    return KITS[kitName] == true and S.HasItem(player, kitName, 1)
end

function m.ConsumeLockpick(player, kitName, broken)
    if not KITS[kitName] then
        return false
    end

    local item = S.FindItem(player, nil, kitName)

    if not item then
        return false
    end

    S.Consume(player, item, 1)

    if broken then
        S.Log(player, 'items.lockpick.broken', '${actor} a cassé un ${kit}', { kit = kitName })
    end

    return true
end

m:OnNet('lockpick:consume', function(playerId, kitName, broken)
    local player = SEED.GetPlayer(playerId)

    if player then
        m.ConsumeLockpick(player, kitName, broken == true)
    end
end)

function m.RequestHold(player, invItem)
    local inventory = Modules.Get('inventory')

    if inventory and type(inventory.HoldItem) == 'function' then
        inventory.HoldItem(player, invItem)
        return
    end

    SEED.Emit('items:handRequest', player, invItem)
end
