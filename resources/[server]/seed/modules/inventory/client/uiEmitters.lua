--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local function isOrderedPersonalInventory(inventory)
    return not inventory.slots and not m.modifiedPersonalInventoryId and CPlayer.GetCharacterInventoryId() == inventory.identifier
end

local function addInvItemToFeed(invItem, delta)
    ui.AddToFeed(invItem.label, delta, {
        icon = invItem.icon,
        category = invItem.category,
        extra = invItem.extra,
        currency = invItem.category == 'liquidity' and invItem.name or nil
    })
end

local FEED_WINDOW_MS = 150
local feedDeltas, feedOrder, feedFlushScheduled = {}, {}, false

local OWN_CHANGE_MS = 4000
local ownChanges = {}

function m.ExpectOwnChange(itemUid, delta)
    if m.modifiedPersonalInventoryId or type(itemUid) ~= 'string' or type(delta) ~= 'number' or delta == 0 then
        return
    end

    local own = ownChanges[itemUid]

    if not own then
        own = {}
        ownChanges[itemUid] = own
    end

    own[#own + 1] = { delta = delta, expires = GetGameTimer() + OWN_CHANGE_MS }
end

local function takeOutOwnChange(itemUid, delta)
    local own = ownChanges[itemUid]

    if not own then
        return delta
    end

    delta = m.DiscountOwnChanges(own, delta, GetGameTimer())

    if #own == 0 then
        ownChanges[itemUid] = nil
    end

    return delta
end

local function flushFeed()
    local deltas, order = feedDeltas, feedOrder
    feedDeltas, feedOrder, feedFlushScheduled = {}, {}, false

    for i = 1, #order do
        local entry = deltas[order[i]]

        if entry.delta ~= 0 then
            addInvItemToFeed(entry.invItem, entry.delta)
        end
    end
end

local function queueFeed(invItem, delta)
    if m.feedMuted then
        return
    end

    local uid = invItem:GetUID()

    delta = delta == 0 and 0 or takeOutOwnChange(uid, delta)

    if delta == 0 then
        return
    end

    local entry = feedDeltas[uid]

    if not entry then
        entry = { invItem = invItem, delta = 0 }
        feedDeltas[uid] = entry
        feedOrder[#feedOrder + 1] = uid
    end

    entry.delta = entry.delta + delta

    if not feedFlushScheduled then
        feedFlushScheduled = true
        SetTimeout(FEED_WINDOW_MS, flushFeed)
    end
end

local feedHooked = setmetatable({}, { __mode = 'k' })

local function initCarriedInventoryFeed(inventory)
    if feedHooked[inventory] then
        return
    end

    feedHooked[inventory] = true

    inventory:on('itemAdded', function(invItem)
        queueFeed(invItem, invItem.amount)
    end)

    inventory:on('itemRemoved', function(invItem)
        queueFeed(invItem, -invItem.amount)
    end)

    inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
        queueFeed(invItem, amount - oldAmount)
    end)
end

local function shownId(inventory, changed)
    if inventory:GetHolder() then
        return nil
    end

    local id = inventory.identifier
    local mpId = m.modifiedPersonalInventoryId

    if (mpId and mpId == id) or CPlayer.GetCharacterInventoryId() == id or m.currentInventoryData?.target?.id == id or m.GetExtraSection(id) then
        return changed.identifier
    end

    return nil
end

local function initInventoryUiUpdates(inventory)
    inventory:on('itemAdded', function(invItem)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        local beforeItemUid = nil
        if isOrderedPersonalInventory(invItem.parent) then
            local itemUid = invItem:GetUID()
            m.ApplyPendingPersonalPlacement(itemUid)
            beforeItemUid = m.GetNextPersonalItemUid(itemUid)
        end

        m.SendUiMessage('addItem', {
            inventoryId = inventoryId,
            item = m.InvItemToUiItem(invItem),
            beforeItemUid = beforeItemUid
        })
    end)

    inventory:on('itemRemoved', function(invItem)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('removeItem', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID()
        })
    end)

    inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        local itemUid = invItem:GetUID()

        m.SendUiMessage('updateItemAmount', {
            inventoryId = inventoryId,
            itemUid = itemUid,
            itemAmount = amount,
            piles = invItem.piles
        })

        if amount > oldAmount and isOrderedPersonalInventory(invItem.parent) and m.ApplyPendingPersonalPlacement(itemUid) then
            m.SendUiMessage('moveItem', {
                inventoryId = inventoryId,
                itemUid = itemUid,
                beforeItemUid = m.GetNextPersonalItemUid(itemUid)
            })
        end
    end)

    inventory:on('item:pilesUpdated', function(invItem, piles)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('updateItemPiles', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID(),
            piles = piles or {}
        })
    end)

    inventory:on('items:pilesUpdated', function(invItems)
        local inventoryId = shownId(inventory, invItems[1].parent)
        if not inventoryId then
            return
        end

        local updates = {}

        for i = 1, #invItems do
            updates[i] = { itemUid = invItems[i]:GetUID(), piles = invItems[i].piles or {} }
        end

        m.SendUiMessage('updateItemsPiles', { inventoryId = inventoryId, updates = updates })
    end)

    inventory:on('slotsUpdated', function(slots, illegalSlots, changed)
        local inventoryId = shownId(inventory, changed)
        if not inventoryId then
            return
        end

        m.SendUiMessage('setSlots', {
            inventoryId = inventoryId,
            slots = slots,
            illegalSlots = illegalSlots or false
        })
    end)

    inventory:on('item:renamed', function(invItem, label, oldLabel)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('renameItem', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID(),
            itemLabel = label
        })
    end)

    inventory:on('item:extraUpdated', function(invItem, key, values)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('setItemExtra', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID(),
            itemKey = key,
            itemValue = values.new
        })
    end)

    inventory:on('item:weightUpdated', function(invItem, weight, oldWeight)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('updateItemWeight', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID(),
            itemWeight = weight
        })
    end)

    inventory:on('maxWeightUpdated', function(maxWeight, oldMaxWeight, changed)
        local inventoryId = shownId(inventory, changed)
        if not inventoryId then
            return
        end

        m.SendUiMessage('setMaxWeight', {
            inventoryId = inventoryId,
            maxWeight = m.UiMaxWeight(maxWeight),
            overloadMaxWeight = m.UiMaxWeight(m.GetOverloadMaxWeight(changed.identifier, maxWeight))
        })
    end)

    inventory:on('item:inventoryLinked', function(invItem)
        local inventoryId = shownId(inventory, invItem.parent)
        if not inventoryId then
            return
        end

        m.SendUiMessage('setItemInventory', {
            inventoryId = inventoryId,
            itemUid = invItem:GetUID(),
            inventory = m.InvItemToUiItem(invItem).inventory or false
        })
    end)
end

SEED.On('cinventory:init', function(inventory)
    while not m.ready do
        Wait(0)
    end

    local inventoryId = inventory.identifier
    initInventoryUiUpdates(inventory)

    if CPlayer.GetCharacterInventoryId() == inventoryId then
        for keyIdx = 1, #m.hotbarKeysInfos do
            local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(keyIdx))
            local kvpValue = GetResourceKvpString(kvpKey)

            if kvpValue and kvpValue ~= '' then
                kvpValue = json.decode(kvpValue)

                local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]
                hotbarKeyInfos.itemUid = kvpValue.itemUid

                local name, uniqueId = m.UnpackItemUid(kvpValue.itemUid)
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)

                if invItemIdx ~= -1 and invItem.amount > 0 then
                    hotbarKeyInfos.htmlInfo.icon = invItem.icon
                    hotbarKeyInfos.htmlInfo.label = invItem.label

                    kvpValue.htmlInfoIcon = invItem.icon
                    kvpValue.htmlInfoLabel = invItem.label
                    SetResourceKvp(kvpKey, json.encode(kvpValue))
                else
                    hotbarKeyInfos.htmlInfo.icon = kvpValue.htmlInfoIcon
                    hotbarKeyInfos.htmlInfo.label = kvpValue.htmlInfoLabel
                end
            end
        end

        local character = CPlayer.Get("GM").character

        m.SendInfos({
            personal = {
                id = inventoryId,
                name = ("%s %s"):format(character.firstname or "Jhon", character.lastname or "Doe"),
                customId = tostring(CPlayer().ServerID),
                maxWeight = inventory.maxWeight + 0.0,
                overloadMaxWeight = m.GetOverloadMaxWeight(inventoryId, inventory.maxWeight) + 0.0,
                slots = inventory.slots,
                illegalSlots = inventory.illegalSlots or false,
                items = m.InvItemsToUiItems(m.SortPersonalItems(inventory.items))
            },
            hotbar = not inventory.slots and m.GetHotbarUIMessage() or nil
        })

        initCarriedInventoryFeed(inventory)

        inventory:on('item:renamed', function(invItem, label, oldLabel)
            local invItemUid = invItem:GetUID()

            for keyIdx = 1, #m.hotbarKeysInfos do
                local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]

                if hotbarKeyInfos.itemUid == invItemUid then
                    hotbarKeyInfos.htmlInfo.label = label
                    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(keyIdx)), json.encode({ itemUid = invItemUid, htmlInfoIcon = invItem.icon, htmlInfoLabel = label }))
                    m.SendInfos({ hotbar = m.GetHotbarUIMessage() })
                    break
                end
            end
        end)
    elseif m.currentInventoryData?.target?.id == inventoryId then
        local groundDrop, groundPickup = m.GetGroundTransferRules()

        m.SendInfos({ target = {
            id = inventoryId,
            name = inventory.name,
            maxWeight = m.UiMaxWeight(inventory.maxWeight),
            slots = inventory.slots,
            illegalSlots = inventory.illegalSlots or false,
            items = m.InvItemsToUiItems(inventory.items),
            groundDrop = groundDrop,
            groundPickup = groundPickup
        } })
    elseif m.GetExtraSection(inventoryId) then
        m.SendInfos({ extras = m.GetExtrasUi(m.currentInventoryData.extras) })
    end
end)

local function isNearbyShown()
    return m.IsUiVisible() and m.GetShownGround() ~= nil
end

local function sameNearbyItems(a, b)
    if #a ~= #b then
        return false
    end

    for i = 1, #a do
        if a[i].metaUi?.pickupId ~= b[i].metaUi?.pickupId or a[i].amount ~= b[i].amount then
            return false
        end
    end

    return true
end

local function refreshNearby()
    if not m.IsUiVisible() then
        return
    end

    local ground, section = m.GetShownGround()

    if not ground then
        return
    end

    local nearby = m.GetNearbyTargetData()

    if sameNearbyItems(ground.items, nearby.items) then
        return
    end

    ground.items = nearby.items

    m.SendInfos({
        [section] = {
            id = nearby.id,
            name = nearby.name,
            maxWeight = nearby.maxWeight,
            slots = nearby.slots,
            illegalSlots = false,
            items = m.InvItemsToUiItems(nearby.items)
        }
    })
end

local nearbyRefreshQueued = false

local function queueNearbyRefresh()
    if nearbyRefreshQueued or not isNearbyShown() then
        return
    end

    nearbyRefreshQueued = true

    SetTimeout(50, function()
        nearbyRefreshQueued = false
        refreshNearby()
    end)
end

m:On('droppedLootsChanged', queueNearbyRefresh)

m:Thread(function()
    while true do
        Wait(CFG.NearbyRefreshMs)
        refreshNearby()
    end
end)