--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('inventory')
if not m then
    return
end

local S = m.Internal
local CFG = m:CFG()

local SEARCH_MAX_DISTANCE <const> = CFG.SearchMaxDistance or 3.0
local PICKUP_MAX_DISTANCE <const> = CFG.PickupMaxDistance or 3.0

local SEARCHING_AS <const> = {
    ADMIN = 1,
    POLICE = 2,
    ILLEGAL = 3,
    CIVILIAN_SECURITY = 4,
    CIVILIAN = 5,
}

local PERMISSIONS_BY_TYPE <const> = {
    [SEARCHING_AS.ADMIN] = { 'search_players' },
    [SEARCHING_AS.POLICE] = { 'police_search', 'search_players' },
    [SEARCHING_AS.ILLEGAL] = { 'illegal_search', 'search_players' },
    [SEARCHING_AS.CIVILIAN_SECURITY] = { 'security_search', 'search_players' },
    [SEARCHING_AS.CIVILIAN] = { 'civilian_search', 'search_players' },
}

local function sessionOf(playerId)
    return S.searches[playerId]
end

local function canSearch(player, searchingAs)
    if player:IsOwner() then
        return true
    end

    local permissions = PERMISSIONS_BY_TYPE[searchingAs]

    if not permissions then
        return false
    end

    for i = 1, #permissions do
        if player:HasPermission(permissions[i]) then
            return true
        end
    end

    return false
end

local function distance(player, target)
    return #(player:GetCoords() - target:GetCoords())
end

local BASE_EVENT_MSG_ID <const> = SEED.NetworkSuffix and tostring(GetHashKey('baseEvent' .. SEED.NetworkSuffix)) or nil
local BASE_EVENT_RPC_HASH <const> = GetHashKey('baseEvent@seed:rpc')

local function notify(playerId, message)
    local args = Utils.PackArgs(message)

    if BASE_EVENT_MSG_ID then
        TriggerClientEvent(BASE_EVENT_MSG_ID, playerId, BASE_EVENT_RPC_HASH, 'Notification', args)
    elseif SEED.RawNet then
        SEED.RawNet.EmitClient('seed:rpc', playerId, 'Notification', args)
    end
end

local function writeLog(category, template, data)
    local logs = Modules.Get('logs')

    if logs and logs.Write then
        pcall(logs.Write, logs, category, template, data)
    end
end

local function revokeTree(player, inv)
    local allowed = player:GetSession('allowedInventories')

    if allowed then
        local function revoke(target, depth)
            if depth > 4 then
                return
            end

            allowed[target.id] = nil

            for i = 1, #target.items do
                local subId = target.items[i].containerInventoryId
                local sub = subId and S.getInventory(subId)

                if sub then
                    revoke(sub, depth + 1)
                end
            end
        end

        revoke(inv, 0)
    end
end

local function endSearch(searcherId, interrupted)
    local session = S.searches[searcherId]

    if not session then
        return
    end

    local searcher = SEED.GetPlayer(searcherId)
    local target = SEED.GetPlayer(session.target)
    local targetInventoryId = session.targetInventoryId

    S.searches[searcherId] = nil
    S.searchedBy[session.target] = nil

    if searcher then
        local inv = S.getInventory(targetInventoryId)

        if inv then
            revokeTree(searcher, inv)

            local function removeTreeViewer(target, depth)
                if depth > 4 then
                    return
                end

                S.removeViewer(searcherId, target)

                for i = 1, #target.items do
                    local subId = target.items[i].containerInventoryId
                    local sub = subId and S.getInventory(subId)

                    if sub then
                        removeTreeViewer(sub, depth + 1)
                    end
                end
            end

            removeTreeViewer(inv, 0)
        end
    end

    if target then
        m:EmitClient('characterSearchEnded', target.source)
    end

    if searcher and interrupted then
        m:EmitClient('characterSearchInterrupted', searcher.source, session.target)
    end
end
S.endSearch = endSearch

local function endAllSearches(playerId)
    if S.searches[playerId] then
        endSearch(playerId, false)
    end

    local searcherId = S.searchedBy[playerId]

    if searcherId then
        endSearch(searcherId, true)
    end
end

S.endAllSearches = endAllSearches

local function isTargetPosing(target)
    local ok, posing = pcall(function()
        return Player(target.source).state.hasHandsUp == true
    end)

    return ok and posing == true
end

m:OnNet('searchCharacterInventory', function(playerId, targetId, searchingAs)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)
    searchingAs = math.tointeger(tonumber(searchingAs) or 0)

    if not player or not target or target.source == playerId then
        return
    end

    if not target:GetCharacter() or not player:GetCharacter() then
        return
    end

    if not PERMISSIONS_BY_TYPE[searchingAs] then
        return
    end

    if not canSearch(player, searchingAs) then
        notify(playerId, i18n('not_enough_permissions'))
        return
    end

    if distance(player, target) > SEARCH_MAX_DISTANCE then
        notify(playerId, i18n('inventory_no_player_nearby', SEED.RAGE_Color('Red'), SEED.RAGE_DefaultColor()))
        return
    end

    endAllSearches(playerId)
    endAllSearches(target.source)

    local targetInventory = S.ensureCharacterInventory(target)

    if not targetInventory then
        return
    end

    S.searches[playerId] = {
        target = target.source,
        targetInventoryId = targetInventory.id,
        searchingAs = searchingAs,
        startedAt = GetGameTimer(),
    }

    S.searchedBy[target.source] = playerId

    S.allowInventory(playerId, targetInventory)
    S.syncInit(playerId, targetInventory)

    m:EmitClient('openCharacterInventory', playerId, target.source, targetInventory.id, searchingAs, isTargetPosing(target))

    m:EmitClient('characterSearchStarted', target.source,
        playerId,
        searchingAs,
        searchingAs ~= SEARCHING_AS.ADMIN
    )

    writeLog('inventory.search', '${actor} searched ${target}', {
        actor = player,
        target = target,
    })
end)

m:OnNet('stopCharacterInventorySearch', function(playerId)
    endSearch(playerId, false)
end)

m:OnNet('leaveCharacterSearch', function(playerId)
    local searcherId = S.searchedBy[playerId]

    if searcherId then
        endSearch(searcherId, true)
    end
end)

m:OnNet('pullSearchedPlayer', function(playerId, x, y, z, heading, isAtWall, isGrabbed)
    local session = sessionOf(playerId)
    local searcher = SEED.GetPlayer(playerId)

    if not session or not searcher then
        return
    end

    x, y, z, heading = tonumber(x), tonumber(y), tonumber(z), tonumber(heading)

    if not x or not y or not z or not heading then
        return
    end

    local spot = vector3(x, y, z)
    local target = SEED.GetPlayer(session.target)

    if #(spot - searcher:GetCoords()) > 5.0 or (target and #(spot - target:GetCoords()) > 5.0) then
        return
    end

    m:EmitClient('characterSearchPulled', session.target,
        x, y, z, heading,
        isAtWall == true,
        isGrabbed == true
    )
end)

m:OnNet('setSearchedPose', function(playerId, isAtWall)
    local session = sessionOf(playerId)

    if not session then
        return
    end

    m:EmitClient('characterSearchPose', session.target, isAtWall == true)
end)

local function targetInventoryOf(session, inventoryId)
    local target = SEED.GetPlayer(session.target)

    if not target then
        return nil
    end

    local body = S.characterInventory(target)

    if not body then
        return nil
    end

    if inventoryId == nil then
        return body
    end

    if not S.inTree(body, inventoryId) then
        return nil
    end

    return S.getInventory(inventoryId)
end

local function searcherInventoryOf(player, inventoryId)
    local body = S.characterInventory(player)

    if not body then
        return nil
    end

    if inventoryId == nil then
        return body
    end

    if not S.inTree(body, inventoryId) then
        return nil
    end

    return S.getInventory(inventoryId)
end

m:OnNet('getTargetItem', function(playerId, targetId, itemUid, amount, fromInventoryId, toInventoryId, appendToLast, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local session = sessionOf(playerId)

    if not player or not session or session.target ~= (tonumber(targetId) or -1) then
        return
    end

    local targetPlayer = SEED.GetPlayer(session.target)

    if not targetPlayer or distance(player, targetPlayer) > SEARCH_MAX_DISTANCE + 1.5 then
        return
    end

    local from = targetInventoryOf(session, fromInventoryId)

    if not from then
        return
    end

    local record = S.findRecord(from, itemUid)

    if not record then
        return
    end

    local to = searcherInventoryOf(player, toInventoryId)

    if not to then
        return
    end

    if not S.containerAccepts(to, record.name) then
        notify(playerId, i18n('generic_error'))
        return
    end

    local def = SEED.GetItem(record.name)
    local requested = tonumber(amount)
    local takeAmount = def and def.isUnique and 1 or (requested and math.tointeger(requested) or record.amount)
    takeAmount = math.min(takeAmount, record.amount)

    if takeAmount < 1 then
        return
    end

    local slot = tonumber(toSlot)
    local sourceSlot = tonumber(fromSlot)

    local ok, reason = S.transfer(from, record, to, takeAmount,
        slot and math.tointeger(slot) or nil,
        sourceSlot and math.tointeger(sourceSlot) or nil
    )

    if not ok then
        if type(reason) == 'string' then
            notify(playerId, reason)
        end

        return
    end

    m:EmitClient('receivedItem', playerId, takeAmount, record.label or record.name)
end)

m:OnNet('dropTargetItem', function(playerId, targetId, itemUid, amount, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local session = sessionOf(playerId)

    if not player or not session or session.target ~= (tonumber(targetId) or -1) then
        return
    end

    local from = targetInventoryOf(session, nil)

    if not from then
        return
    end

    local record = S.findRecord(from, itemUid)

    if not record then
        return
    end

    local def = SEED.GetItem(record.name)
    local requested = tonumber(amount)
    local dropAmount = def and def.isUnique and 1 or (requested and math.tointeger(requested) or record.amount)
    dropAmount = math.min(dropAmount, record.amount)

    if dropAmount < 1 then
        return
    end

    local target = SEED.GetPlayer(session.target)

    if not target or distance(player, target) > SEARCH_MAX_DISTANCE + 1.0 then
        return
    end

    local coords = target:GetCoords()

    local item = S.clientItem(record, from)
    item.amount = dropAmount
    item.piles = nil
    item.inventory = nil
    item.containerInventoryId = record.containerInventoryId

    if item.extra and item.extra.e then
        local extra = {}
        for key, value in pairs(item.extra) do
            if key ~= 'e' then
                extra[key] = value
            end
        end
        item.extra = extra
    end

    local fromSlotNumber = tonumber(fromSlot)
    S.removeAmount(from, record, dropAmount, fromSlotNumber and math.tointeger(fromSlotNumber) or nil)
    S.createLoot(item, coords + vector3(0.0, 0.0, 0.2), { objectModel = def and def.objectModel })

    writeLog('inventory.search.drop', '${actor} dropped ${amount} ${item} of ${target}', {
        actor = player,
        target = target,
        amount = dropAmount,
        item = record.name,
    })
end)

m:OnNet('putTargetLoot', function(playerId, targetId, lootId, toSlot)
    local player = SEED.GetPlayer(playerId)
    local session = sessionOf(playerId)

    if not player or not session or session.target ~= (tonumber(targetId) or -1) then
        return
    end

    local target = SEED.GetPlayer(session.target)
    local destination = target and S.characterInventory(target)

    if not target or not destination then
        return
    end

    local loot = S.getLoot(lootId)

    if not loot then
        return
    end

    if #(loot.coords - target:GetCoords()) > PICKUP_MAX_DISTANCE + 1.0 then
        return
    end

    if not S.containerAccepts(destination, loot.item.name) then
        return
    end

    local slotNumber = tonumber(toSlot)
    local slot = slotNumber and math.tointeger(slotNumber) or nil

    local ok, reason = S.canHold(destination, loot.item.name, loot.item.amount, loot.item.extra, slot)

    if not ok then
        if type(reason) == 'string' then
            notify(playerId, reason)
        end

        return
    end

    local item = loot.item
    local template = {
        name = item.name,
        uniqueId = item.uniqueId,
        stackKey = item.stackKey,
        label = item.label,
        extra = item.extra,
        containerInventoryId = item.containerInventoryId,
    }

    local record, err = S.addItem(destination, item.name, item.amount, item.extra, nil, slot, template)

    if not record then
        if type(err) == 'string' then
            notify(playerId, err)
        end

        return
    end

    S.removeLoot(loot.id)
end)

SEED.On('player:characterUnloaded', function(player)
    endAllSearches(player.source)
end)

SEED.On('player:dropped', function(player)
    endAllSearches(player.source)
end)
