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

local function isKeyringEquipped(player)
    local keyring = S.FindItem(player, nil, 'keyring')

    return keyring ~= nil and S.GetExtra(keyring, 'e') == true
end

function m.CarriesKeys(player)
    local keyring = S.FindItem(player, nil, 'keyring')

    if not keyring then
        return true
    end

    return S.GetExtra(keyring, 'e') == true
end

SEED.On('equipables:changed', function(player, name, equipped)
    if name ~= 'keyring' then
        return
    end

    player:SetSession('keyringEquipped', equipped == true)
    SEED.Emit('vehicle:keys:refresh', player)
end)

local keyring = SEED.GetItem('keyring')

if keyring then
    keyring:Action('use', i18n('use'), nil, function(player, invItem)
        local inventory = Modules.Get('inventory')

        if inventory and inventory.ToggleEquip then
            inventory.ToggleEquip(player, invItem)
            return
        end

        m:EmitClient('equipables:refresh', player.source)
    end)
end

m.IsKeyringEquipped = isKeyringEquipped
