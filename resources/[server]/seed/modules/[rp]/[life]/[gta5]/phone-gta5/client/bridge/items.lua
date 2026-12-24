--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.bridge = m.bridge or {}

function m.bridge.HasItem(itemName)
    local inventory <const> = CPlayer.GetCharacterInventory()

    return inventory ~= nil and inventory:HasItem(itemName) == true
end

function m.bridge.HasPhoneNumber(number)
    local inventory <const> = CPlayer.GetCharacterInventory()

    return inventory ~= nil and m.GetPhoneItemFromPhoneNumber(inventory, number) ~= nil
end

function m.bridge.GetFirstNumber()
    local inventory <const> = CPlayer.GetCharacterInventory()
    local item <const> = inventory and inventory:GetItem(m:CFG().Item.Name)

    return item and item.extra.n
end

function m.bridge.HasPhoneItem(number)
    local item <const> = m:CFG().Item

    if not item.Require then
        return true
    end

    if item.Unique then
        return m.bridge.HasPhoneNumber(number)
    end

    return m.bridge.HasItem(item.Name)
end

m:OnNet('phone:usedPhoneVariation', function(variation)
    IO.Debug(('phone variation %s ignored: no Item.Names configured'):format(tostring(variation)))
end)
