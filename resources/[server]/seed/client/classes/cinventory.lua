--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CInventory = {}
local __instance = {
    __index = CInventory,
    __type = "CInventory"
}

function CInventory.New(identifier, items, blacklistedItems, maxWeight, illegalSlots, slots)
    local self = setmetatable(EventBase(), __instance)

    self.identifier = identifier

    local itemsCounter = #items

    self.items = {}
    self.itemsCounter = itemsCounter

    for i = 1, itemsCounter do
        local _invItem = items[i]

        local invItem = SEED.Classes.CInventoryItem(_invItem.name, _invItem)

        self:InitItem(invItem, false)
        self.items[i] = invItem
    end

    self.blacklistedItems = blacklistedItems or {}
    self.persistentMaxWeight = maxWeight or GlobalCFG.MaxWeight
    self.maxWeight = self.persistentMaxWeight
    self.illegalSlots = illegalSlots
    self.slots = slots

    return self
end

function CInventory.FromClientData(clInventory)
    return CInventory.New(clInventory.identifier, clInventory.items, {}, clInventory.maxWeight, clInventory.illegalSlots, clInventory.slots)
end

function CInventory:GetHolder()
    local holderItem = self.parent

    if type(holderItem) ~= "CInventoryItem" or holderItem.inventory ~= self then
        return nil
    end

    return holderItem.parent
end

function CInventory:EmitUp(event, ...)
    self:emit(event, ...)

    local holder = self:GetHolder()

    if holder then
        holder:EmitUp(event, ...)
    end
end

function CInventory:GetTree()
    local tree = { self }

    for i = 1, self.itemsCounter do
        local sub = self.items[i].inventory

        if sub then
            local subTree = sub:GetTree()

            for j = 1, #subTree do
                tree[#tree + 1] = subTree[j]
            end
        end
    end

    return tree
end

function CInventory:GetSubInventories()
    local subs = {}

    for i = 1, self.itemsCounter do
        local invItem = self.items[i]

        if invItem.inventory and not (invItem.container and invItem.container.sealed) then
            subs[#subs + 1] = invItem.inventory
        end
    end

    return subs
end

function CInventory:SetParent(parentRef)
    self.parent = parentRef
    return self
end

function CInventory:DbGetId()
    return self.identifier
end

function CInventory:InitItem(invItem, new)
    invItem:SetParent(self)

    local onAmountUpdated = nil
    local onRenamed = nil
    local onExtraUpdated = nil
    local onWeightUpdated = nil
    local onPilesUpdated = nil
    local onItemUpdated = nil

    onPilesUpdated = function(piles)
        self:EmitUp('item:pilesUpdated', invItem, piles)
    end

    onAmountUpdated = function(amount, oldAmount)
        if amount > 0 then
            self:EmitUp('item:amountUpdated', invItem, amount, oldAmount)
        end
    end

    onRenamed = function(label, oldLabel)
        self:EmitUp('item:renamed', invItem, label, oldLabel)
    end

    onExtraUpdated = function(key, values)
        self:EmitUp('item:extraUpdated', invItem, key, values)
    end

    onWeightUpdated = function(weight, oldWeight)
        self:EmitUp('item:weightUpdated', invItem, weight, oldWeight)
    end

    onItemUpdated = function(updates, oldValues)
        if updates.canRemove ~= nil and invItem.canRemove == oldValues.canRemove then
            invItem.canRemove = updates.canRemove
        end

        if updates.weight ~= nil and invItem.weight == oldValues.weight then
            invItem.weight = updates.weight
            onWeightUpdated(updates.weight, invItem.weight)
        end

        if updates.label ~= nil and invItem.label == oldValues.label then
            invItem.label = updates.label
            onRenamed(updates.label, invItem.label)
        end
    end

    invItem:on('amountUpdated', onAmountUpdated)
    invItem:on('renamed', onRenamed)
    invItem:on('extraUpdated', onExtraUpdated)
    invItem:on('weightUpdated', onWeightUpdated)
    invItem:on('pilesUpdated', onPilesUpdated)

    local item = SEED.GetItem(invItem.name)
    if item then
        item:on('updated', onItemUpdated)
    end

    self:emitSync('itemInit', invItem, new)
end

local function locate(self, itemName, uniqueId)
    local filter = type(itemName) == "function" and itemName

    for i = 1, self.itemsCounter do
        local invItem = self.items[i]

        if (filter and filter(invItem)) or (invItem.name == itemName and (not uniqueId or (invItem.uniqueId or invItem.stackKey) == uniqueId)) then
            return invItem, i
        end
    end

    return nil, -1
end

function CInventory:HasItem(itemName, uniqueId, recursive)
    assert(type(itemName) == "string" or type(itemName) == "function", "CInventory:HasItem expects 'itemName' as a 'string' or a 'function'")

    return (self:GetItem(itemName, uniqueId, recursive)) ~= nil
end

function CInventory:CountUniqueItems(itemName)
    return #self:GetItems(itemName)
end

function CInventory:FindItem(itemName, uniqueId)
    assert(type(itemName) == "string", "CInventory:FindItem expects 'itemName' as a 'string'")

    local _, idx = locate(self, itemName, uniqueId)

    return idx
end

function CInventory:GetItem(itemName, uniqueId, recursive)
    assert(type(itemName) == "string" or type(itemName) == "function", "CInventory:GetItem expects 'itemName' as a 'string' or a 'function'")

    local invItem, idx = locate(self, itemName, uniqueId)

    if invItem then
        return invItem, idx
    end

    if recursive == false then
        return nil, -1
    end

    local subs = self:GetSubInventories()

    for i = 1, #subs do
        local subItem, subIdx = subs[i]:GetItem(itemName, uniqueId)

        if subItem then
            return subItem, subIdx
        end
    end

    return nil, -1
end

function CInventory:GetItemFromIdx(itemIndex)
    return self.items[itemIndex]
end

function CInventory:GetItems(itemName, recursive)
    if not itemName and recursive == false then
        return self.items
    end

    local filter = type(itemName) == "function" and itemName
    local invItems = {}

    for i = 1, self.itemsCounter do
        if not itemName or self.items[i].name == itemName or (filter and filter(self.items[i])) then
            invItems[#invItems + 1] = self.items[i]
        end
    end

    if recursive == false then
        return invItems
    end

    local subs = self:GetSubInventories()

    for i = 1, #subs do
        local subItems = subs[i]:GetItems(itemName)

        for j = 1, #subItems do
            invItems[#invItems + 1] = subItems[j]
        end
    end

    return invItems
end

function CInventory:AddItem(itemName, options)
    assert(type(itemName) == "string", "CInventory:AddItem expects 'itemName' as a 'string'")

    if options and options.amount <= 0 then
        return false, -1
    end

    local invItem, invItemIdx = nil, -1

    if options and options.uniqueId then
        invItem, invItemIdx = locate(self, itemName, options.uniqueId)
    end

    if invItemIdx == -1 then
        invItem = SEED.Classes.CInventoryItem(itemName, options)

        self:InitItem(invItem, true)

        invItemIdx = self.itemsCounter + 1
        self.items[invItemIdx] = invItem
        self.itemsCounter = invItemIdx
        self:EmitUp('itemAdded', invItem)

        return true, invItemIdx
    else
        invItem:Add(options and options.amount or nil)
        return true, invItemIdx
    end
end

function CInventory:RemoveItem(itemName, uniqueId)
    local invItem, invItemIdx = locate(self, itemName, uniqueId)
    if invItemIdx == -1 then
        return false, -1
    end

    invItem:removeAllListeners()

    table.remove(self.items, invItemIdx)
    self.itemsCounter = self.itemsCounter - 1
    self:EmitUp('itemRemoved', invItem)
end

function CInventory:GetItemAtSlot(slot)
    for i = 1, self.itemsCounter do
        local piles = self.items[i].piles

        if piles then
            for p = 1, #piles do
                if piles[p].slot == slot then
                    return self.items[i], piles[p]
                end
            end
        end
    end

    return nil, nil
end

function CInventory:SetItemsPiles(changes)
    local items = {}

    for i = 1, #changes do
        changes[i].item.piles = #changes[i].piles > 0 and changes[i].piles or nil
        items[i] = changes[i].item
    end

    if #items > 0 then
        self:EmitUp('items:pilesUpdated', items)
    end
end

function CInventory:SetSlots(slots, illegalSlots)
    self.slots = slots
    self.illegalSlots = illegalSlots
    self:EmitUp('slotsUpdated', slots, illegalSlots, self)

    return self
end

function CInventory:SetMaxWeight(maxWeight)
    maxWeight = tonumber(maxWeight)

    local oldMaxWeight = self.maxWeight
    self.maxWeight = maxWeight
    self:EmitUp('maxWeightUpdated', maxWeight, oldMaxWeight, self)

    return self
end

function CInventory:GetWeight()
    local inventoryWeight = 0.0

    for i = 1, self.itemsCounter do
        local invItem = self.items[i]

        local contentWeight = invItem.inventory and not (invItem.extra and invItem.extra.e) and invItem.inventory:GetWeight() or 0.0

        inventoryWeight = inventoryWeight + (invItem.amount * invItem.weight) + contentWeight
    end

    return inventoryWeight
end

function CInventory:Clear()
    for i = 1, self.itemsCounter do
        local invItem = self.items[i]

        invItem:removeAllListeners()
        self:EmitUp('itemRemoved', invItem)
    end

    table.wipe(self.items)
    self.itemsCounter = 0
    self:EmitUp("cleared", self)
end

setmetatable(CInventory, {
    __index = EventBase,
    __call = function(self, ...)
        return CInventory.New(...)
    end
})

SEED.Classes.CInventory = CInventory