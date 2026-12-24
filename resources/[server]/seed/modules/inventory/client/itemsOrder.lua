--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local function hasSlots()
    return CPlayer.GetCharacterInventory()?.slots ~= nil
end

local function getOrderKvpKey()
    return CPlayer.GetCharacterExclusiveKvpKey('inventory_order')
end

local function loadOrder()
    local kvpKey = getOrderKvpKey()
    if not kvpKey then
        return {}
    end

    local kvpValue = GetResourceKvpString(kvpKey)
    if not kvpValue or kvpValue == '' then
        return {}
    end

    return json.decode(kvpValue) or {}
end

function m.SortPersonalItems(invItems)
    if hasSlots() then
        return invItems
    end

    local order = loadOrder()
    if #order == 0 then
        return invItems
    end

    local rank = {}
    for i = 1, #order do
        rank[order[i]] = i
    end

    local sortedItems = table.move(invItems, 1, #invItems, 1, {})
    local naturalIdx = {}
    for i = 1, #sortedItems do
        naturalIdx[sortedItems[i]] = i
    end

    table.sort(sortedItems, function(a, b)
        local rankA, rankB = rank[a:GetUID()], rank[b:GetUID()]

        if rankA and rankB then
            return rankA < rankB
        end

        if rankA or rankB then
            return rankA ~= nil
        end

        return naturalIdx[a] < naturalIdx[b]
    end)

    return sortedItems
end

function m.ReorderPersonalItem(itemUid, beforeItemUid)
    if hasSlots() then
        return
    end

    if beforeItemUid == itemUid then
        return
    end

    local kvpKey = getOrderKvpKey()
    if not kvpKey then
        return
    end

    local inventory = CPlayer.GetCharacterInventory()
    if not inventory then
        return
    end

    local sortedItems = m.SortPersonalItems(inventory.items)
    local uids = {}

    for i = 1, #sortedItems do
        uids[i] = sortedItems[i]:GetUID()
    end

    local fromIdx
    for i = 1, #uids do
        if uids[i] == itemUid then
            fromIdx = i
            break
        end
    end

    if not fromIdx then
        return
    end

    table.remove(uids, fromIdx)

    local insertIdx = #uids + 1
    if beforeItemUid then
        for i = 1, #uids do
            if uids[i] == beforeItemUid then
                insertIdx = i
                break
            end
        end
    end

    table.insert(uids, insertIdx, itemUid)

    SetResourceKvp(kvpKey, json.encode(uids))
end

function m.GetNextPersonalItemUid(itemUid)
    local inventory = CPlayer.GetCharacterInventory()
    if not inventory then
        return nil
    end

    local sortedItems = m.SortPersonalItems(inventory.items)

    for i = 1, #sortedItems - 1 do
        if sortedItems[i]:GetUID() == itemUid then
            return sortedItems[i + 1]:GetUID()
        end
    end

    return nil
end

local PENDING_PLACEMENT_TTL <const> = 30000

local pendingPlacements = {}

function m.SetPendingPersonalPlacement(itemUid, beforeItemUid)
    if hasSlots() then
        return
    end

    local now = GetGameTimer()

    for uid, placement in pairs(pendingPlacements) do
        if now > placement.expiresAt then
            pendingPlacements[uid] = nil
        end
    end

    pendingPlacements[itemUid] = { beforeItemUid = beforeItemUid, expiresAt = now + PENDING_PLACEMENT_TTL }
end

function m.ApplyPendingPersonalPlacement(itemUid)
    local placement = pendingPlacements[itemUid]
    if not placement then
        return false
    end

    pendingPlacements[itemUid] = nil

    if GetGameTimer() > placement.expiresAt then
        return false
    end

    m.ReorderPersonalItem(itemUid, placement.beforeItemUid)
    return true
end
