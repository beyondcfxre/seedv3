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

S.Register('cane', i18n('cane'), {
    category = 'tool',
    icon = 'cane',
    weight = 0.6,
    isUnique = true,
    objectModelKey = 'prop_cane_01'
})

local function isCaneOut(player)
    local cane = S.FindItem(player, nil, 'cane')

    return cane ~= nil and S.GetExtra(cane, 'held') == true
end

function m.SetCaneHeld(player, held, invItem)
    local item = invItem or S.FindItem(player, nil, 'cane')

    if not item then
        return
    end

    S.SetExtra(item, 'held', held or nil)

    m:EmitClient('cane:held', player.source, held == true, item.uid or item.uniqueId or item.id)
    SEED.Emit('cane:held', player, held == true)
end

m.IsCaneOut = isCaneOut

local cane = SEED.GetItem('cane')

if cane then
    cane:Action('use', i18n('use'), nil, function(player, invItem)
        if not S.CanAct(player) then
            return
        end

        m.SetCaneHeld(player, not isCaneOut(player), invItem)
    end)
end

SEED.On('player:dropped', function(player)
    if isCaneOut(player) then
        m.SetCaneHeld(player, false)
    end
end)
