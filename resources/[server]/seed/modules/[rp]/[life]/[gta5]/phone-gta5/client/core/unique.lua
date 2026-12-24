--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local state <const> = m.phoneState

local function isUniqueInventory()
    local item = m:CFG().Item
    return item.Inventory == 'seed_inv' and item.Unique and item.Require
end

local function wornNumber()
    local inventory = CPlayer.GetCharacterInventory()
    local invItems = inventory and inventory:GetItems(m:CFG().Item.Name)

    for i = 1, invItems and #invItems or 0 do
        if invItems[i].extra.e then
            return invItems[i].extra.n
        end
    end
end

local syncing, again = false, false

local function syncPhone()
    if syncing then
        again = true
        return
    end

    syncing = true

    repeat
        again = false

        local number = wornNumber()
        if number ~= state.number then
            m.impl.SetPhone(number, true)
        end
    until not again

    syncing = false
end

SEED.On('cinventory:init', function(inventory)
    if not isUniqueInventory() or inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    local itemName = m:CFG().Item.Name

    inventory:on('item:extraUpdated', function(invItem, key)
        if invItem.name == itemName and (key == 'e' or key == 'n') then
            CreateThread(syncPhone)
        end
    end)

    inventory:on('itemAdded', function(invItem)
        if invItem.name == itemName then
            CreateThread(syncPhone)
        end
    end)

    inventory:on('itemRemoved', function(invItem)
        if invItem.name == itemName then
            CreateThread(syncPhone)
        end
    end)
end)

CreateThread(function()
    if not isUniqueInventory() then
        return
    end

    while not m.bridge.IsReady() do
        Wait(100)
    end

    syncPhone()
end)
