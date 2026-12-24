--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local function waitReadyForInventoryUpdates(inventoryId)
    while not m.ready do
        Wait(0)
    end

    if inventoryId == CPlayer.GetCharacterInventoryId() then
        while not m.inventories[inventoryId] do
            Wait(0)
        end
    end
end

function m.GetDeleteAction()
    if not CPlayer.HasPermission('delete_items') then
        return nil
    end

    return {
        id = 'delete',
        name = i18nU('delete'),
        priority = -100,
        icon = 'circle-xmark',
        needInput = { type = 'amount' }
    }
end

local function reconstructItem(clInvItem)
    local item = SEED.GetItem(clInvItem.name)
    if not item then
        return
    end

    local actionAdded = false

    local actionsById = {}

    if clInvItem.actions then
        for i = 1, #clInvItem.actions do
            local action = clInvItem.actions[i]
            actionsById[action.id] = action
        end
    end

    for id, action in pairs(item.actions) do
        if action.client and not actionsById[id] then
            actionsById[id] = action
            clInvItem.actions[#clInvItem.actions + 1] = item:GetActionClientData(id, action)
            actionAdded = true
        end
    end

    m:EmitSync('item:addingActionsHook', clInvItem, item, function(id, name, options, fn)
        options = options or {}
        local priority = options.priority

        if not priority then
            for _id, _action in pairs(item.actions) do
                if not priority or _action.priority >= priority then
                    priority = _action.priority + 1
                end
            end
        end

        local actionCl = {
            id = id,
            name = name,
            priority = priority,
            icon = options.icon,
            needInput = options.needInput,
            fn = fn,
            client = true
        }

        clInvItem.actions[#clInvItem.actions + 1] = actionCl
        actionAdded = true
    end)

    if actionAdded then
        item:SortClientActions(clInvItem.actions)
    end
end

local function prepareItem(clInvItem)
    local deleteActionCl = m.GetDeleteAction()

    if deleteActionCl then
        clInvItem.actions[#clInvItem.actions + 1] = deleteActionCl
    end

    reconstructItem(clInvItem)

    local clSub = clInvItem.inventory

    if clSub then
        for i = 1, #clSub.items do
            prepareItem(clSub.items[i])
        end
    end
end

local function register(inventory)
    local tree = inventory:GetTree()

    for i = 1, #tree do
        m.inventories[tree[i]:DbGetId()] = tree[i]
    end
end

local function unregister(inventory)
    local tree = inventory:GetTree()

    for i = 1, #tree do
        m.inventories[tree[i]:DbGetId()] = nil
    end
end

SEED.OnNet('inventory:init', function(clInventory)
    while not CPlayer.GetCharacterInventoryId() do
        Wait(0)
    end

    for i = 1, #clInventory.items do
        prepareItem(clInventory.items[i])
    end

    local inventory = SEED.Classes.CInventory.FromClientData(clInventory)

    register(inventory)

    SEED.Emit('cinventory:init', inventory)
end)

local lastResyncRequest = 0

function m.RequestInventoryResync(reason)
    local now = GetGameTimer()

    if now - lastResyncRequest < 5000 then
        return
    end

    lastResyncRequest = now
    IO.Warn(('[inventory] body inventory missing on the client (%s), asking the server again'):format(tostring(reason)))
    m:EmitServer('requestInit')
end

function m.HasCharacterInventory()
    local inventory = CPlayer.GetCharacterInventory()
    return inventory ~= nil and inventory.identifier ~= nil
end

CreateThread(function()
    local attempts = 0

    while true do
        Wait(5000)

        if CPlayer.GetCharacterInventoryId() and not m.HasCharacterInventory() then
            if attempts < 10 then
                attempts = attempts + 1
                m.RequestInventoryResync('watchdog')
            end
        else
            attempts = 0
        end
    end
end)

SEED.OnNet('inventory:removed', function(inventoryId)
    local inventory = m.inventories[inventoryId]
    if not inventory then
        return
    end

    unregister(inventory)
    table.wipe(inventory)
end)

local function ensureInventory(inventoryId)
    if not m.inventories[inventoryId] then
        m.inventories[inventoryId] = SEED.Classes.CInventory(nil, {}, {}, 0.0)
    end

    return m.inventories[inventoryId]
end

SEED.OnNet('inventory:itemAdded', function(inventoryId, clInvItem)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)

    prepareItem(clInvItem)

    local _, invItemIdx = inventory:AddItem(clInvItem.name, clInvItem)
    local sub = inventory.items[invItemIdx].inventory

    if sub then
        register(sub)
    end
end)

SEED.OnNet('inventory:itemRemoved', function(inventoryId, itemUid)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)
    local invItem = inventory:GetItem(name, uniqueId, false)

    if invItem and invItem.inventory then
        unregister(invItem.inventory)
    end

    inventory:RemoveItem(name, uniqueId)
end)

SEED.OnNet('inventory:item:inventoryLinked', function(inventoryId, itemUid, clInventory)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)
    local invItem = inventory:GetItem(name, uniqueId, false)
    if not invItem then return end

    for i = 1, #clInventory.items do
        prepareItem(clInventory.items[i])
    end

    register(invItem:SetInventory(clInventory))
    inventory:EmitUp('item:inventoryLinked', invItem)
end)

SEED.OnNet('inventory:item:amountUpdated', function(inventoryId, itemUid, amount, oldAmount, piles)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId, false)
    if invItemIdx == -1 then return end

    if piles then
        invItem.piles = piles
    elseif invItem.piles and #invItem.piles == 1 then
        invItem.piles[1].amount = amount
    end

    invItem:SetAmount(amount)
end)

SEED.OnNet('inventory:item:pilesUpdated', function(inventoryId, itemUid, piles)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId, false)
    if invItemIdx == -1 then return end

    invItem:SetPiles(#piles > 0 and piles or nil)
end)

SEED.OnNet('inventory:items:pilesUpdated', function(inventoryId, updates)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local changes = {}

    for i = 1, #updates do
        local name, uniqueId = m.UnpackItemUid(updates[i].uid)
        local invItem = inventory:GetItem(name, uniqueId, false)

        if invItem then
            changes[#changes + 1] = { item = invItem, piles = updates[i].piles }
        end
    end

    inventory:SetItemsPiles(changes)
end)

SEED.OnNet('inventory:slotsUpdated', function(inventoryId, slots, illegalSlots)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    inventory:SetSlots(slots or nil, illegalSlots or nil)
end)

SEED.OnNet('inventory:item:renamed', function(inventoryId, itemUid, label, oldLabel)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId, false)
    if invItemIdx == -1 then return end

    invItem:Rename(label)
end)

SEED.OnNet('inventory:item:extraUpdated', function(inventoryId, itemUid, key, values)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId, false)
    if invItemIdx == -1 then return end

    invItem:SetExtra(key, values.new)
end)

SEED.OnNet('inventory:item:weightUpdated', function(inventoryId, itemUid, weight, oldWeight)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    local name, uniqueId = m.UnpackItemUid(itemUid)

    local invItem, invItemIdx = inventory:GetItem(name, uniqueId, false)
    if invItemIdx == -1 then return end

    invItem:SetWeight(weight)
end)

SEED.OnNet('inventory:maxWeightUpdated', function(inventoryId, maxWeight, oldMaxWeight)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    inventory:SetMaxWeight(maxWeight)
end)

SEED.OnNet('inventory:cleared', function(inventoryId)
    waitReadyForInventoryUpdates(inventoryId)

    local inventory = ensureInventory(inventoryId)
    inventory:Clear()
end)
