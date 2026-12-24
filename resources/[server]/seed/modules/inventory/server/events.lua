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

local CFG = m:CFG()

GlobalCFG.MaxWeight = GlobalCFG.MaxWeight or 30.0
GlobalCFG.BodySlots = GlobalCFG.BodySlots or 40
GlobalCFG.OverloadLightWeight = GlobalCFG.OverloadLightWeight or 2.0
GlobalCFG.OverloadHeavyWeight = GlobalCFG.OverloadHeavyWeight or 2.0

local DEFAULT_SLOTS <const> = CFG.DefaultSlots or 40
local DEFAULT_MAX_WEIGHT <const> = CFG.DefaultMaxWeight or 30.0
local SEARCH_MAX_DISTANCE <const> = CFG.SearchMaxDistance or 3.0
local GIVE_MAX_DISTANCE <const> = CFG.GiveMaxDistance or 3.5
local PICKUP_MAX_DISTANCE <const> = CFG.PickupMaxDistance or 3.0
local PLACE_MAX_DISTANCE <const> = CFG.PlaceMaxDistance or 6.0
local LOOT_LIFETIME <const> = CFG.LootLifetimeSeconds or (24 * 60 * 60)
local MAX_LOOTS <const> = CFG.MaxLootCount or 500
local THROW_TIMEOUT <const> = CFG.ThrowTimeoutMs or (10 * 1000)
local CONTAINER_MAX_WEIGHT <const> = CFG.DefaultContainerMaxWeight or 20.0
local CONTAINER_SLOTS <const> = CFG.DefaultContainerSlots or 10
local MAX_TREE_DEPTH <const> = CFG.MaxTreeDepth or 4

local S = {}
m.Internal = S

local sendToViewers

local inventories = {}
m.inventories = inventories

local viewers = {}

local searches = {}
S.searches = searches

local searchedBy = {}
S.searchedBy = searchedBy

local pendingThrows = {}

local function asInteger(value)
    if math.type(value) == 'integer' then
        return value
    end

    local number = tonumber(value)

    return number and math.tointeger(number) or nil
end

local function playerCoords(player)
    return player:GetCoords()
end

local function playerDistance(playerA, playerB)
    return #(playerCoords(playerA) - playerCoords(playerB))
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
S.notify = notify

local function writeLog(category, template, data)
    local logs = Modules.Get('logs')

    if logs and logs.Write then
        local ok, err = pcall(logs.Write, logs, category, template, data)
        if not ok then
            IO.Warn(('inventory log failed: %s'):format(tostring(err)))
        end
    end
end

local function definition(itemName)
    return SEED.GetItem(itemName)
end

local function recordUid(record)
    local suffix = record.uniqueId or record.stackKey
    return suffix and ('%s.%s'):format(record.name, suffix) or record.name
end
S.recordUid = recordUid

local function parseUid(uid)
    if type(uid) ~= 'string' or uid == '' then
        return nil
    end

    local name, suffix = uid:match('^([^.]+)%.(.+)$')

    if name then
        return name, suffix
    end

    return uid, nil
end
S.parseUid = parseUid

local function gridItem(itemName, isUnique, isIllegal)
    return { name = itemName, isUnique = isUnique, isIllegal = isIllegal }
end

local function gridItemOf(record)
    local def = definition(record.name)
    return gridItem(record.name, def and def.isUnique == true, def and def.isIllegal == true)
end

function S.getWeight(inv, seen)
    seen = seen or {}
    if seen[inv] then
        return 0.0
    end
    seen[inv] = true

    local total = 0.0

    for i = 1, #inv.items do
        local record = inv.items[i]
        local def = definition(record.name)
        local unitWeight = def and tonumber(def.weight) or 1.0

        total = total + unitWeight * record.amount

        if record.containerInventoryId and not (record.extra and record.extra.e) then
            local sub = S.getInventory(record.containerInventoryId)
            if sub then
                total = total + S.getWeight(sub, seen)
            end
        end
    end

    return total
end

local function maxWeightOf(inv)
    if inv.characterId then
        return inv.maxWeight + (GlobalCFG.OverloadLightWeight or 0) + (GlobalCFG.OverloadHeavyWeight or 0)
    end

    return inv.maxWeight
end

local function decodePiles(raw)
    if type(raw) ~= 'table' then
        return nil
    end

    local plain = {}

    for i = 1, #raw do
        local entry = raw[i]

        if type(entry) == 'table' then
            local slot = entry.slot or entry[1]
            local amount = entry.amount or entry[2]

            slot, amount = asInteger(slot), asInteger(amount)

            if slot and amount then
                plain[#plain + 1] = { slot, amount }
            end
        end
    end

    return SlotGrid.Decode(plain)
end

local function serializeInventory(inv)
    local items = {}

    for i = 1, #inv.items do
        local record = inv.items[i]
        local piles = inv.grid and inv.grid:Snapshot(recordUid(record)) or {}

        items[i] = {
            id = record.id,
            name = record.name,
            amount = record.amount,
            uniqueId = record.uniqueId,
            stackKey = record.stackKey,
            label = record.label,
            extra = record.extra,
            metadata = record.metadata,
            containerInventoryId = record.containerInventoryId,
            piles = piles and SlotGrid.Encode(piles) or nil,
        }
    end

    return {
        id = inv.id,
        name = inv.name,
        maxWeight = inv.maxWeight,
        slots = inv.slots,
        illegalSlots = inv.illegalSlots,
        ownerType = inv.ownerType,
        ownerId = inv.ownerId,
        items = items,
    }
end
S.serializeInventory = serializeInventory

local function hydrateInventory(data, id)
    local inv = {
        id = id or data.id,
        name = data.name or 'Inventory',
        maxWeight = tonumber(data.maxWeight) or DEFAULT_MAX_WEIGHT,
        slots = data.slots and asInteger(data.slots) or nil,
        illegalSlots = data.illegalSlots and asInteger(data.illegalSlots) or nil,
        items = {},
        viewerIds = {},
        ownerType = data.ownerType,
        ownerId = data.ownerId,
        characterId = data.characterId,
        container = data.container,
    }

    if inv.illegalSlots ~= nil and inv.illegalSlots <= 0 then
        inv.illegalSlots = nil
    end

    local capacity = inv.slots or 1000
    inv.grid = SlotGrid.New(capacity, inv.illegalSlots)

    for i = 1, #(data.items or {}) do
        local raw = data.items[i]

        if type(raw) == 'table' and type(raw.name) == 'string' then
            local amount = asInteger(raw.amount) or 0

            if amount > 0 then
                local record = {
                    id = raw.id or DB.GenerateId(),
                    name = raw.name,
                    amount = amount,
                    uniqueId = raw.uniqueId,
                    stackKey = raw.stackKey,
                    label = raw.label,
                    extra = raw.extra or {},
                    metadata = raw.metadata,
                    containerInventoryId = raw.containerInventoryId,
                }

                local uid = recordUid(record)
                local saved = decodePiles(raw.piles)
                local loaded = false

                if saved and #saved == 0 then
                    inv.grid:Release(uid)
                    loaded = true
                elseif saved then
                    loaded = inv.grid:Load(uid, gridItemOf(record), amount, saved)
                end

                if not loaded then
                    inv.grid:Put(uid, gridItemOf(record), amount)
                end

                record.piles = inv.grid:Snapshot(uid) or {}
                inv.items[#inv.items + 1] = record
            end
        end
    end

    return inv
end

local function persistExternal(inv)
    if inv.persist == false or inv.characterId or inv.id:find('^body:') then
        return
    end

    DB.Set('inventories', inv.id, serializeInventory(inv))
end

function S.save(inv)
    if S.syncExtraChanges then
        S.syncExtraChanges(inv)
    end

    if inv.characterId then
        local player = SEED.GetPlayerByCharacterId(inv.characterId)
        local character = inv.characterDoc or SEED.GetCharacter(inv.characterId)

        if not character and player and player:GetCharacterId() == inv.characterId then
            character = player:GetCharacter()
        end

        if character then
            inv.characterDoc = character
            character.inventory = serializeInventory(inv)
            SEED.SaveCharacter(character)
        end

        if player and player:GetCharacterId() == inv.characterId then
            player.inventory = inv
        end

        return
    end

    if inv.onSave then
        pcall(inv.onSave, inv)
    end

    persistExternal(inv)
end

function S.getInventory(id)
    if type(id) ~= 'string' then
        return nil
    end

    local inv = inventories[id]

    if inv then
        return inv
    end

    local document = DB.Get('inventories', id)

    if not document then
        return nil
    end

    local hydrated = hydrateInventory(document, id)
    inventories[id] = hydrated

    return hydrated
end

local function registerInventory(inv)
    inventories[inv.id] = inv
    return inv
end

function S.createInventory(id, options)
    options = options or {}
    id = tostring(id)

    local inv = {
        id = id,
        name = options.name or 'Inventory',
        maxWeight = tonumber(options.maxWeight) or DEFAULT_MAX_WEIGHT,
        slots = options.slots ~= nil and asInteger(options.slots) or nil,
        illegalSlots = options.illegalSlots ~= nil and asInteger(options.illegalSlots) or nil,
        items = {},
        viewerIds = {},
        ownerType = options.ownerType,
        ownerId = options.ownerId,
        characterId = options.characterId,
        container = options.container,
        persist = options.persist ~= false,
    }

    if inv.illegalSlots ~= nil and inv.illegalSlots <= 0 then
        inv.illegalSlots = nil
    end

    inv.grid = SlotGrid.New(inv.slots or 1000, inv.illegalSlots)

    return registerInventory(inv)
end

function S.removeInventory(id)
    local inv = inventories[id]

    if not inv then
        return
    end

    for playerId in pairs(inv.viewerIds or {}) do
        SEED.EmitClient('inventory:removed', playerId, id)
    end

    if inv.onRemove then
        pcall(inv.onRemove, inv)
    end

    if not inv.characterId and inv.persist ~= false then
        DB.Delete('inventories', id)
    end

    inventories[id] = nil
end

local function addViewer(playerId, inv)
    if not inv.viewerIds then
        inv.viewerIds = {}
    end

    inv.viewerIds[playerId] = true

    local ids = viewers[playerId]
    if not ids then
        ids = {}
        viewers[playerId] = ids
    end

    ids[inv.id] = true
end

function S.removeViewer(playerId, inv)
    if inv and inv.viewerIds then
        inv.viewerIds[playerId] = nil
    end

    local ids = viewers[playerId]
    if ids then
        ids[inv.id] = nil
    end
end

function S.syncExtraChanges(inv)
    inv.__extraSnapshots = inv.__extraSnapshots or {}

    for i = 1, #inv.items do
        local record = inv.items[i]
        local key = record.uid or record.id
        local snap = inv.__extraSnapshots[key]
        local extra = record.extra or {}

        if not snap then
            snap = {}
            for field, value in pairs(extra) do
                snap[field] = value
            end
            inv.__extraSnapshots[key] = snap
        else
            for field, value in pairs(extra) do
                if snap[field] ~= value then
                    sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, recordUid(record), field, {
                        new = value,
                        old = snap[field],
                    })
                    snap[field] = value
                end
            end

            for field, value in pairs(snap) do
                if extra[field] == nil then
                    sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, recordUid(record), field, {
                        new = nil,
                        old = value,
                    })
                    snap[field] = nil
                end
            end
        end
    end
end

sendToViewers = function(inv, eventName, ...)
    if not inv.viewerIds then
        return
    end

    for playerId in pairs(inv.viewerIds) do
        SEED.EmitClient(eventName, playerId, ...)
    end
end

local function addTreeViewer(playerId, inv, depth)
    if depth > MAX_TREE_DEPTH then
        return
    end

    addViewer(playerId, inv)

    for i = 1, #inv.items do
        local subId = inv.items[i].containerInventoryId
        local sub = subId and S.getInventory(subId)

        if sub then
            addTreeViewer(playerId, sub, depth + 1)
        end
    end
end

function S.syncInit(playerId, inv)
    addTreeViewer(playerId, inv, 0)

    SEED.EmitClient('inventory:init', playerId, S.getClientInventory(inv, 0, playerId))
end

function S.allowInventory(playerId, inv)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local allowed = player:GetSession('allowedInventories')

    if not allowed then
        allowed = {}
        player:SetSession('allowedInventories', allowed)
    end

    local function allowTree(target, depth)
        if depth > MAX_TREE_DEPTH then
            return
        end

        allowed[target.id] = true

        for item = 1, #target.items do
            local record = target.items[item]
            local sub = record.containerInventoryId and S.getInventory(record.containerInventoryId)

            if sub then
                allowTree(sub, depth + 1)
            end
        end
    end

    allowTree(inv, 0)
end

local function clientItem(record, inv, depth)
    depth = depth or 0

    local def = definition(record.name)
    local piles = inv and inv.grid and inv.grid:Snapshot(recordUid(record)) or record.piles or {}

    if piles and #piles == 0 then
        piles = nil
    end

    local data = {
        id = record.id,
        name = record.name,
        label = record.label or (def and def.label) or record.name,
        amount = record.amount,
        weight = def and tonumber(def.weight) or 1.0,
        uniqueId = record.uniqueId,
        stackKey = record.stackKey,
        extra = record.extra or {},
        piles = piles,
        category = def and def.category,
        isIllegal = def and def.isIllegal == true,
        icon = def and def.icon,
        description = def and def.description,
        canRemove = def == nil or def.canRemove ~= false,
        weaponRepair = def and def.weaponRepair,
        container = def and def.container and {
            accepts = def.container.accepts,
            acceptsCategories = def.container.acceptsCategories,
            sealed = def.container.sealed,
        } or nil,
    }

    if def then
        local clientData = def:GetClientData()

        data.actions = clientData.actions

        if def.GetClientActionsFor then
            data.actions = def:GetClientActionsFor(record, data.actions)
        end

        data.preset = clientData.preset
        data.statuses = clientData.statuses
        data.healthCooldown = clientData.healthCooldown
        data.consumableAnimPreset = clientData.consumableAnimPreset
    end

    if record.containerInventoryId and depth < MAX_TREE_DEPTH then
        local sub = S.getInventory(record.containerInventoryId)

        if sub then
            data.inventory = S.getClientInventory(sub, depth + 1, nil)
        end
    end

    return data
end
S.clientItem = clientItem

function S.getClientInventory(inv, depth, playerId)
    local items = {}

    for i = 1, #inv.items do
        items[i] = clientItem(inv.items[i], inv, depth)
    end

    if playerId then
        addViewer(playerId, inv)
    end

    return {
        identifier = inv.id,
        name = inv.name,
        maxWeight = inv.maxWeight,
        slots = inv.slots,
        illegalSlots = inv.illegalSlots,
        items = items,
    }
end

local function fireItemAdded(inv, record, amount)
    if not inv.characterId then
        return
    end

    local player = SEED.GetPlayerByCharacterId(inv.characterId)

    if player then
        SEED.Emit('player:itemAdded', player, record, record.name, amount)
    end
end

local function fireItemRemoved(inv, name, amount)
    if not inv.characterId then
        return
    end

    local player = SEED.GetPlayerByCharacterId(inv.characterId)

    if player then
        SEED.Emit('player:itemRemoved', player, name, amount)
    end
end

local function syncAdded(inv, record)
    if record.containerInventoryId then
        local sub = S.getInventory(record.containerInventoryId)

        if sub then
            for playerId in pairs(inv.viewerIds or {}) do
                S.syncInit(playerId, sub)
            end
        end
    end

    sendToViewers(inv, 'inventory:itemAdded', inv.id, clientItem(record, inv))
end

local function syncRemoved(inv, uid)
    sendToViewers(inv, 'inventory:itemRemoved', inv.id, uid)
end

local function syncAmount(inv, uid, amount, oldAmount, piles)
    sendToViewers(inv, 'inventory:item:amountUpdated', inv.id, uid, amount, oldAmount, piles)
end

local function syncPiles(inv, uid, piles)
    sendToViewers(inv, 'inventory:item:pilesUpdated', inv.id, uid, piles)
end

local function syncPilesMany(inv, uids)
    local updates = {}

    for i = 1, #uids do
        local uid = uids[i]
        updates[#updates + 1] = {
            uid = uid,
            piles = inv.grid:Snapshot(uid) or {},
        }
    end

    if #updates > 0 then
        sendToViewers(inv, 'inventory:items:pilesUpdated', inv.id, updates)
    end
end

local function syncSlots(inv, oldSlots, oldIllegal)
    sendToViewers(inv, 'inventory:slotsUpdated', inv.id, inv.slots, inv.illegalSlots)
end

local function syncMaxWeight(inv, oldMaxWeight)
    sendToViewers(inv, 'inventory:maxWeightUpdated', inv.id, inv.maxWeight, oldMaxWeight)
end

local function syncNested(inv, uid)
    local record = S.findRecord(inv, uid)

    if not record or not record.containerInventoryId then
        return
    end

    local sub = inventories[record.containerInventoryId]

    if sub then
        sendToViewers(inv, 'inventory:item:inventoryLinked', inv.id, uid, S.getClientInventory(sub, 1, nil))
    end
end

local applyingCurrency = false

local function ensureCurrencyItem(currencyName)
    local def = definition(currencyName)

    if def then
        return def
    end

    if not GlobalCFG.Currencies then
        return nil
    end

    local currency = SEED.GetCurrency(currencyName)

    if not currency then
        return nil
    end

    local itemInfo = currency.item or {}

    return SEED.RegisterItem(currencyName, currency.label or currencyName, {
        category = 'liquidity',
        icon = itemInfo.icon,
        weight = itemInfo.weight or 0.00001,
        description = itemInfo.description,
        objectModel = itemInfo.objectModel,
        canRemove = true,
    })
end
S.ensureCurrencyItem = ensureCurrencyItem

local function countCurrency(inv, currencyName, seen)
    seen = seen or {}
    if seen[inv] then
        return 0
    end
    seen[inv] = true

    local total = 0

    for i = 1, #inv.items do
        local record = inv.items[i]

        if record.name == currencyName then
            total = total + record.amount
        end

        if record.containerInventoryId then
            local sub = inventories[record.containerInventoryId]
            if sub then
                total = total + countCurrency(sub, currencyName, seen)
            end
        end
    end

    return total
end

function S.pushCurrencyTotals(inv)
    if applyingCurrency or not inv.characterId then
        return
    end

    local player = SEED.GetPlayerByCharacterId(inv.characterId)

    if not player then
        return
    end

    local character = player:GetCharacter()

    if not character or not character.currencies then
        return
    end

    applyingCurrency = true

    for currencyName, data in pairs(character.currencies) do
        local total = countCurrency(inv, currencyName)

        if data.amount ~= total then
            data.amount = total
            SEED.EmitClient('gm:data', player.source, 'currency', { name = currencyName, amount = total })
        end
    end

    applyingCurrency = false
end

SEED.On('player:currencyUpdated', function(player, currencyName, amount)
    if applyingCurrency then
        return
    end

    local inv = S.characterInventory(player)

    if not inv then
        return
    end

    local def = ensureCurrencyItem(currencyName)

    if not def then
        return
    end

    applyingCurrency = true

    local record = S.findRecord(inv, currencyName)
    local value = math.max(0, math.floor(tonumber(amount) or 0))

    if value <= 0 then
        if record then
            S.dropRecord(inv, record)
            syncRemoved(inv, currencyName)
        end
    elseif record then
        local old = record.amount

        if old ~= value then
            S.setAmount(inv, record, value, nil)
            syncAmount(inv, currencyName, value, old, inv.grid:Snapshot(currencyName))
        end
    else
        S.addItem(inv, currencyName, value, nil, nil, nil)
    end

    applyingCurrency = false

    S.save(inv)
end)

function S.findRecord(inv, uid)
    local name, suffix = parseUid(uid)

    if not name then
        return nil
    end

    for i = 1, #inv.items do
        local record = inv.items[i]

        if record.name == name and (not suffix or (record.uniqueId or record.stackKey) == suffix) then
            return record
        end
    end

    return nil
end

local function countByName(inv, name, seen)
    seen = seen or {}
    if seen[inv] then
        return 0
    end
    seen[inv] = true

    local total = 0

    for i = 1, #inv.items do
        local record = inv.items[i]

        if record.name == name then
            total = total + record.amount
        end
    end

    return total
end

function S.setAmount(inv, record, amount, slot)
    local oldAmount = record.amount
    local uid = recordUid(record)

    if amount <= 0 then
        local removed = record.amount

        S.dropRecord(inv, record)
        syncRemoved(inv, uid)
        fireItemRemoved(inv, record.name, removed)
        return
    end

    if amount > oldAmount then
        inv.grid:Grow(uid, gridItemOf(record), amount - oldAmount, slot)
    elseif amount < oldAmount then
        inv.grid:Shrink(uid, oldAmount - amount, slot)
    end

    record.amount = amount
    record.piles = inv.grid:Snapshot(uid) or {}

    return oldAmount
end

function S.notifyHandTaken(inv, uid)
    if not inv.characterId then
        return
    end

    local player = SEED.GetPlayerByCharacterId(inv.characterId)

    if not player then
        return
    end

    local held = player:GetSession('heldItem')

    if not held or held.inventoryId ~= inv.id then
        return
    end

    if uid and held.uid ~= uid then
        return
    end

    local record = S.findRecord(inv, held.uid)

    if not record or record.amount < held.amount then
        player:ClearSession('heldItem')
        m:EmitClient('handTaken', player.source, 'item')
    end
end

function S.dropRecord(inv, record)
    local uid = recordUid(record)

    inv.grid:Drop(uid)

    for i = 1, #inv.items do
        if inv.items[i] == record then
            table.remove(inv.items, i)
            break
        end
    end

    S.notifyHandTaken(inv, uid)
end

local function newRecord(name, amount, extra, metadata, template)
    local def = definition(name)
    local identity = template or {}

    local record = {
        id = DB.GenerateId(),
        name = name,
        amount = amount,
        extra = identity.extra or extra or {},
        metadata = identity.metadata or metadata,
        label = identity.label,
        uniqueId = identity.uniqueId,
        stackKey = identity.stackKey,
        containerInventoryId = identity.containerInventoryId,
    }

    if def and def.isUnique and not record.uniqueId then
        record.uniqueId = DB.GenerateId()
    end

    if def and def.stackBy and not record.stackKey and not def.isUnique then
        local ok, stackKey = pcall(def.GetStackKey, def, record.extra)
        if ok and stackKey then
            record.stackKey = stackKey
        end
    end

    return record
end
S.newRecord = newRecord

local function ensureContainerInventory(inv, record, def)
    if not def.container then
        return nil
    end

    local sub = record.containerInventoryId and S.getInventory(record.containerInventoryId)

    if sub then
        sub.container = def.container
        return sub
    end

    local subId = record.containerInventoryId or ('container:%s'):format(record.id)

    sub = S.createInventory(subId, {
        name = record.label or def.label or record.name,
        maxWeight = tonumber(def.container.maxWeight) or CONTAINER_MAX_WEIGHT,
        slots = def.container.slots or CONTAINER_SLOTS,
        illegalSlots = def.container.illegalSlots,
        ownerType = 'container',
        ownerId = inv.id,
        container = def.container,
    })

    record.containerInventoryId = sub.id
    persistExternal(sub)

    return sub
end

function S.canHold(inv, name, amount, extra, toSlot, template)
    local def = definition(name)

    if not def then
        return false, i18n('generic_error')
    end

    if amount <= 0 then
        return false, i18n('layouts.words.invalid_amount')
    end

    if inv.container and not S.containerAccepts(inv, name) then
        return false, i18n('generic_error')
    end

    local uid

    if template then
        uid = recordUid(template)
    else
        local probe = newRecord(name, amount, extra, nil, nil)
        uid = recordUid(probe)
    end

    local existing = S.findRecord(inv, uid)

    if template and def.isUnique and existing then
        return false, i18n('generic_error')
    end

    local needsSlot = inv.slots ~= nil and (not existing or #(inv.grid:PilesOf(uid) or {}) == 0)

    if needsSlot and inv.characterId then
        local owner = SEED.GetPlayerByCharacterId(inv.characterId)
        local wearing = owner and owner:GetSession('clothes:wearOnArrival')

        if type(wearing) == 'table' and wearing.name == name and GetGameTimer() <= (wearing.untilMs or 0) then
            needsSlot = false
        end
    end

    if needsSlot and inv.grid:CountFree(def.isIllegal) < 1 then
        return false, i18n('not_enough_space')
    end

    if def.limit and countByName(inv, name) + amount > def.limit then
        return false, i18n('not_enough_space')
    end

    local unitWeight = tonumber(def.weight) or 1.0

    if S.getWeight(inv) + unitWeight * amount > maxWeightOf(inv) then
        return false, i18n('not_enough_space')
    end

    if def.canAdd and inv.characterId then
        local player = SEED.GetPlayerByCharacterId(inv.characterId)

        if player then
            local ok, allowed = pcall(def.canAdd, player, inv, name, amount, template)

            if ok and allowed == false then
                return false, i18n('not_enough_space')
            end
        end
    end

    return true
end

function S.addItem(inv, name, amount, extra, metadata, slotHint, template)
    amount = asInteger(amount)

    if not amount or amount < 1 then
        return nil, i18n('layouts.words.invalid_amount')
    end

    local ok, reason = S.canHold(inv, name, amount, extra, slotHint, template)

    if not ok then
        return nil, reason
    end

    local def = definition(name)
    local uid
    local existing

    if template then
        uid = recordUid(template)
        existing = S.findRecord(inv, uid)
    else
        local probe = newRecord(name, amount, extra, metadata, nil)
        uid = recordUid(probe)
        existing = S.findRecord(inv, uid)
    end

    if existing then
        if def and def.isUnique then
            return nil, i18n('generic_error')
        end

        local oldAmount = existing.amount
        existing.amount = oldAmount + amount
        inv.grid:Grow(uid, gridItemOf(existing), amount, slotHint)
        existing.piles = inv.grid:Snapshot(uid) or {}

        syncAmount(inv, uid, existing.amount, oldAmount, existing.piles)
        fireItemAdded(inv, existing, amount)

        S.save(inv)
        S.pushCurrencyTotals(inv)

        return existing
    end

    local record = newRecord(name, amount, extra, metadata, template)

    if slotHint then
        inv.grid:Put(recordUid(record), gridItemOf(record), amount, slotHint)
    else
        inv.grid:Put(recordUid(record), gridItemOf(record), amount)
    end

    record.piles = inv.grid:Snapshot(recordUid(record)) or {}
    inv.items[#inv.items + 1] = record

    if def and def.container then
        ensureContainerInventory(inv, record, def)
    end

    S.notifyHandTaken(inv, nil)
    syncAdded(inv, record)
    fireItemAdded(inv, record, amount)

    S.save(inv)
    S.pushCurrencyTotals(inv)

    return record
end

function S.removeAmount(inv, record, amount, slot)
    amount = math.min(asInteger(amount) or 0, record.amount)

    if amount < 1 then
        return 0
    end

    local uid = recordUid(record)
    local oldAmount = record.amount

    inv.grid:Shrink(uid, amount, slot)

    if amount == oldAmount then
        S.dropRecord(inv, record)
        syncRemoved(inv, uid)
    else
        record.amount = oldAmount - amount
        record.piles = inv.grid:Snapshot(uid) or {}
        syncAmount(inv, uid, record.amount, oldAmount, record.piles)
        S.notifyHandTaken(inv, uid)
    end

    fireItemRemoved(inv, record.name, amount)

    S.save(inv)
    S.pushCurrencyTotals(inv)

    return amount
end

local function isSealed(inv)
    return inv.container ~= nil and inv.container.sealed == true
end

function S.transfer(inv, record, toInv, amount, toSlot, fromSlot)
    amount = math.min(asInteger(amount) or 0, record.amount)

    if amount < 1 then
        return false, i18n('layouts.words.invalid_amount')
    end

    if inv.container and inv.container.sealed then
        return false, i18n('generic_error')
    end

    if not S.containerAccepts(toInv, record.name) then
        return false, i18n('generic_error')
    end

    if record.containerInventoryId then
        local own = S.getInventory(record.containerInventoryId)

        if own and S.inTree(own, toInv.id) then
            return false, i18n('generic_error')
        end
    end

    local ok, reason = S.canHold(toInv, record.name, amount, record.extra, toSlot, record)

    if not ok then
        return false, reason
    end

    local def = definition(record.name)

    if def and def.isUnique and S.findRecord(toInv, recordUid(record)) then
        return false, i18n('generic_error')
    end

    local template = {
        id = record.id,
        name = record.name,
        amount = record.amount,
        uniqueId = record.uniqueId,
        stackKey = record.stackKey,
        label = record.label,
        extra = record.extra,
        metadata = record.metadata,
        containerInventoryId = record.containerInventoryId,
    }

    S.removeAmount(inv, record, amount, fromSlot)

    local added, reason = S.addItem(toInv, record.name, amount, record.extra, record.metadata, toSlot, template)

    if not added then
        S.addItem(inv, record.name, amount, record.extra, record.metadata, nil, template)
        return false, reason
    end

    return true
end

function S.containerAccepts(inv, name)
    local container = inv.container

    if not container then
        return true
    end

    if container.sealed then
        return false, i18n('generic_error')
    end

    if container.accepts then
        local found = false

        for i = 1, #container.accepts do
            if container.accepts[i] == name then
                found = true
                break
            end
        end

        if not found then
            return false, i18n('generic_error')
        end
    end

    if container.acceptsCategories then
        local def = definition(name)
        local category = def and def.category
        local found = false

        for i = 1, #container.acceptsCategories do
            if container.acceptsCategories[i] == category then
                found = true
                break
            end
        end

        if not found then
            return false, i18n('generic_error')
        end
    end

    return true
end

local function sortInventory(inv, by, descending)
    local function labelOf(uid)
        local record = S.findRecord(inv, uid)
        local def = record and definition(record.name)
        return (record and (record.label or (def and def.label) or record.name) or uid):lower()
    end

    local function weightOf(pile)
        local record = S.findRecord(inv, pile.uid)
        local def = record and definition(record.name)
        return (def and tonumber(def.weight) or 1.0) * pile.amount
    end

    local function before(a, b)
        if by == 'weight' then
            local weightA, weightB = weightOf(a), weightOf(b)

            if weightA ~= weightB then
                return descending and weightA > weightB or weightA < weightB
            end
        end

        local labelA, labelB = labelOf(a.uid), labelOf(b.uid)

        if labelA ~= labelB then
            return descending and labelA > labelB or labelA < labelB
        end

        return descending and a.amount > b.amount or a.amount < b.amount
    end

    return inv.grid:Sort(before, 0)
end

local nextLootId = 0

m.loots = {}

local function packItemBlob(item)
    if msgpack then
        local packer = msgpack.pack or msgpack.pack_args

        if packer then
            local ok, blob = pcall(packer, item)

            if ok and type(blob) == 'string' then
                return blob
            end
        end
    end

    IO.Warn('inventory: msgpack is unavailable, the ground loot cannot carry its item')
    return '{}'
end

local function lootRecord(loot)
    return {
        coords = loot.coords,
        objectModel = loot.objectModel or 0,
        thrownBy = loot.thrownBy or 0,
        hasPose = loot.pose ~= nil,
        poseFwd = loot.pose and loot.pose.forward or vector3(0.0, 0.0, 0.0),
        poseUp = loot.pose and loot.pose.up or vector3(0.0, 0.0, 0.0),
        itemBlob = packItemBlob(loot.item),
    }
end

local function syncLoot(id, record)
    local channel = m.DroppedLootsSync

    if not channel then
        return
    end

    local upsert = channel.Upsert or channel.upsert or channel.Set or channel.Put

    if upsert then
        pcall(upsert, channel, id, record)
    end

    if channel.Flush then
        pcall(channel.Flush, channel)
    end
end

local function unsyncLoot(id)
    local channel = m.DroppedLootsSync

    if not channel then
        return
    end

    local remove = channel.Remove or channel.remove or channel.Delete or channel.Drop

    if remove then
        pcall(remove, channel, id)
    end

    if channel.Flush then
        pcall(channel.Flush, channel)
    end
end

function S.createLoot(item, coords, options)
    options = options or {}

    if next(m.loots) ~= nil and (function()
        local count = 0
        for _ in pairs(m.loots) do
            count = count + 1
            if count >= MAX_LOOTS then
                return true
            end
        end
        return false
    end)() then
        local oldestId, oldestAt = nil, math.huge

        for id, loot in pairs(m.loots) do
            if (loot.createdAt or 0) < oldestAt then
                oldestId, oldestAt = id, loot.createdAt or 0
            end
        end

        if oldestId then
            S.removeLoot(oldestId)
        end
    end

    nextLootId = nextLootId + 1
    local id = nextLootId

    local loot = {
        id = id,
        item = item,
        name = item.name,
        coords = vector3(coords.x, coords.y, coords.z),
        objectModel = options.objectModel or item.objectModel or 0,
        thrownBy = options.thrownBy,
        pose = options.pose,
        throwId = options.throwId,
        createdAt = os.time(),
        expiresAt = os.time() + LOOT_LIFETIME,
    }

    m.loots[id] = loot
    syncLoot(id, lootRecord(loot))

    SEED.Emit('inventory:lootCreated', loot)

    return loot
end

function S.getLoot(id)
    return m.loots[asInteger(id) or -1]
end

function S.removeLoot(id)
    local loot = m.loots[id]

    if not loot then
        return
    end

    m.loots[id] = nil
    unsyncLoot(id)

    SEED.Emit('inventory:lootRemoved', loot)
end

CreateThread(function()
    while true do
        Wait(60 * 1000)

        local now = os.time()

        for id, loot in pairs(m.loots) do
            if (loot.expiresAt or 0) <= now then
                S.removeLoot(id)
            end
        end
    end
end)

function S.characterInventoryId(player)
    local character = player:GetCharacter()

    if not character then
        return nil
    end

    return character.inventoryId
end

function S.characterInventory(player)
    local id = S.characterInventoryId(player) or player:GetSession('characterInventoryId')
    return id and inventories[tostring(id)] or nil
end

function S.detachCharacterInventory(player)
    local id = player:GetSession('characterInventoryId')

    if not id then
        local character = player:GetCharacter()
        id = character and character.inventoryId
    end

    if not id then
        return
    end

    id = tostring(id)

    local inv = inventories[id]

    if inv then
        S.save(inv)

        for viewerId in pairs(inv.viewerIds or {}) do
            S.removeViewer(viewerId, inv)
        end

        inventories[id] = nil
    end

    player.inventory = nil
    player:ClearSession('characterInventoryId')
    player:ClearSession('heldItem')
    player:ClearSession('allowedInventories')
end

function S.accessibleInventory(player, invId)
    if type(invId) ~= 'string' then
        return nil
    end

    local ownId = player:GetSession('characterInventoryId')

    if invId == ownId then
        return inventories[invId]
    end

    local allowed = player:GetSession('allowedInventories')

    if allowed and allowed[invId] then
        return inventories[invId] or S.getInventory(invId)
    end

    local body = S.characterInventory(player)

    if body then
        local seen = {}

        local function walk(inv, depth)
            if depth > MAX_TREE_DEPTH or seen[inv] then
                return false
            end
            seen[inv] = true

            for i = 1, #inv.items do
                local subId = inv.items[i].containerInventoryId

                if subId then
                    if subId == invId then
                        return true
                    end

                    local sub = S.getInventory(subId)

                    if sub and walk(sub, depth + 1) then
                        return true
                    end
                end
            end

            return false
        end

        if walk(body, 0) then
            return inventories[invId]
        end
    end

    return nil
end

function S.inTree(rootInv, invId)
    if rootInv.id == invId then
        return true
    end

    local seen = {}

    local function walk(inv, depth)
        if depth > MAX_TREE_DEPTH or seen[inv] then
            return false
        end
        seen[inv] = true

        for i = 1, #inv.items do
            local subId = inv.items[i].containerInventoryId

            if subId then
                if subId == invId then
                    return true
                end

                local sub = S.getInventory(subId)

                if sub and walk(sub, depth + 1) then
                    return true
                end
            end
        end

        return false
    end

    return walk(rootInv, 0)
end

function S.ensureCurrencyItems(player, inv)
    local character = player:GetCharacter()

    if not character or not GlobalCFG.Currencies then
        return
    end

    for currencyName, currencyData in pairs(character.currencies or {}) do
        local amount = asInteger(currencyData.amount) or 0

        if amount > 0 and ensureCurrencyItem(currencyName) then
            local record = S.findRecord(inv, currencyName)

            if record then
                if record.amount ~= amount then
                    record.amount = amount
                    inv.grid:Release(currencyName)
                    inv.grid:Put(currencyName, gridItemOf(record), amount)
                    record.piles = inv.grid:Snapshot(currencyName) or {}
                end
            else
                S.addItem(inv, currencyName, amount, nil, nil, nil)
            end
        end
    end
end

function S.ensureCharacterInventory(player)
    local character = player:GetCharacter()

    if not character then
        return nil
    end

    local id = character.inventoryId and tostring(character.inventoryId)

    if not id then
        id = ('body:%s'):format(character.id)
        character.inventoryId = id
    end

    local existing = inventories[id]

    if existing then
        existing.characterId = character.id
        existing.viewerIds = existing.viewerIds or {}
        player.inventory = existing
        player:SetSession('characterInventoryId', id)
        return existing
    end

    local inv

    if character.inventory and type(character.inventory.items) == 'table' then
        inv = hydrateInventory(character.inventory, id)
    else
        inv = S.createInventory(id, {
            name = ('%s %s'):format(character.firstname or '', character.lastname or ''):gsub('^%s+', ''):gsub('%s+$', ''),
            maxWeight = GlobalCFG.MaxWeight or DEFAULT_MAX_WEIGHT,
            slots = GlobalCFG.BodySlots or DEFAULT_SLOTS,
            ownerType = 'character',
            ownerId = character.id,
            characterId = character.id,
        })
    end

    inv.characterId = character.id
    inv.characterDoc = character
    inv.name = inv.name or 'Inventory'
    inv.maxWeight = inv.maxWeight or (GlobalCFG.MaxWeight or DEFAULT_MAX_WEIGHT)
    inv.slots = inv.slots or (GlobalCFG.BodySlots or DEFAULT_SLOTS)

    if not inv.grid then
        inv.grid = SlotGrid.New(inv.slots or 1000, inv.illegalSlots)
    end

    registerInventory(inv)

    player.inventory = inv
    player:SetSession('characterInventoryId', id)

    applyingCurrency = true

    if not character.inventory then
        GlobalCFG.DefaultCharacterItems = GlobalCFG.DefaultCharacterItems or {}

        local currencies = GlobalCFG.Currencies or {}

        for itemName, entry in pairs(GlobalCFG.DefaultCharacterItems) do
            if not currencies[itemName] and SEED.GetItem(itemName) then
                S.addItem(inv, itemName, asInteger(entry.amount) or 1, entry.extra, entry.metadata, nil)
            end
        end
    end

    S.ensureCurrencyItems(player, inv)

    applyingCurrency = false

    character.inventory = serializeInventory(inv)
    player:SaveCharacter()

    return inv
end

SEED.On('player:characterChanged', function(player, character)
    local previousId = player:GetSession('characterInventoryId')

    if not character then
        if previousId then
            S.detachCharacterInventory(player)
        end

        return
    end

    if not character.inventoryId then
        character.inventoryId = ('body:%s'):format(character.id)
    end

    if previousId and previousId ~= tostring(character.inventoryId) then
        if S.endAllSearches then
            S.endAllSearches(player.source)
        end

        S.detachCharacterInventory(player)
    end
end)

SEED.On('player:characterSelected', function(player, character)
    local inv = S.ensureCharacterInventory(player)

    if not inv then
        return
    end

    applyingCurrency = true
    S.ensureCurrencyItems(player, inv)
    applyingCurrency = false

    S.syncInit(player.source, inv)
end)

local lastInitRequest = {}

m:OnNet('requestInit', function(playerId)
    local now = GetGameTimer()

    if lastInitRequest[playerId] and now - lastInitRequest[playerId] < 3000 then
        return
    end

    lastInitRequest[playerId] = now

    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local ok, err = pcall(function()
        local inv = S.ensureCharacterInventory(player)

        if not inv then
            return
        end

        applyingCurrency = true
        S.ensureCurrencyItems(player, inv)
        applyingCurrency = false

        S.syncInit(player.source, inv)
    end)

    applyingCurrency = false

    if not ok then
        IO.Error(('[inventory] requestInit failed for %s: %s'):format(tostring(playerId), tostring(err)))
    end
end)

AddEventHandler('playerDropped', function()
    lastInitRequest[source] = nil
end)

SEED.On('player:characterUnloaded', function(player)
    if S.endAllSearches then
        S.endAllSearches(player.source)
    end

    S.detachCharacterInventory(player)

    player:ClearSession('heldItem')
    player:ClearSession('vehicleContainerInventoryId')
    player:ClearSession('vehicleContainerType')
end)

SEED.On('player:dropped', function(player)
    if S.endSearch then
        if searches[player.source] then
            S.endSearch(player.source, false)
        end

        local searcherId = searchedBy[player.source]
        if searcherId then
            S.endSearch(searcherId, true)
        end
    end

    S.detachCharacterInventory(player)
    viewers[player.source] = nil
end)

function S.characterInventoryOrNotify(player)
    local inv = S.characterInventory(player)

    if not inv then
        notify(player.source, i18n('generic_error'))
        return nil
    end

    return inv
end

local PlayerClass = SEED.Classes and SEED.Classes.Player

if PlayerClass then
    function PlayerClass:AddItem(name, amount, extra, metadata)
        local inv = S.characterInventory(self)

        if not inv then
            return nil
        end

        local record = S.addItem(inv, name, amount, extra, metadata, nil)

        return record
    end

    function PlayerClass:RemoveItem(name, amount, metadataMatch)
        local inv = S.characterInventory(self)

        if not inv then
            return false
        end

        local remaining = asInteger(amount) or 1
        local index = #inv.items

        while index >= 1 and remaining > 0 do
            local record = inv.items[index]

            if record.name == name and (not metadataMatch or metadataMatch(record)) then
                local taken = math.min(record.amount, remaining)
                S.removeAmount(inv, record, taken, nil)
                remaining = remaining - taken
            end

            index = index - 1
        end

        return remaining <= 0
    end

    function PlayerClass:GetItemCount(name)
        local inv = S.characterInventory(self)

        if not inv then
            return 0
        end

        return countByName(inv, name)
    end

    local coreSaveCharacter = PlayerClass.SaveCharacter

    if coreSaveCharacter then
        function PlayerClass:SaveCharacter()
            local character = self:GetCharacter()
            local inv = S.characterInventory(self)

            if inv and character and character.id == inv.characterId then
                if S.syncExtraChanges then
                    S.syncExtraChanges(inv)
                end

                character.inventory = serializeInventory(inv)
            end

            return coreSaveCharacter(self)
        end
    end
end

function SEED.ApplyInventorySlots()
    local slots = GlobalCFG.BodySlots or DEFAULT_SLOTS

    for _, player in pairs(SEED.GetPlayers()) do
        local inv = S.characterInventory(player)

        if inv and inv.slots ~= slots then
            local oldSlots, oldIllegal = inv.slots, inv.illegalSlots

            inv.slots = slots
            inv.grid.capacity = slots

            local changed = inv.grid:Normalize(false)

            for i = 1, #changed do
                local record = S.findRecord(inv, changed[i])
                if record then
                    record.piles = inv.grid:Snapshot(changed[i]) or {}
                end
            end

            syncSlots(inv, oldSlots, oldIllegal)
            syncPilesMany(inv, changed)
            S.save(inv)
        end
    end
end

function SEED.ApplyCurrenciesToDefaultCharacterItems()
    GlobalCFG.DefaultCharacterItems = GlobalCFG.DefaultCharacterItems or {}

    for currencyName, currency in pairs(GlobalCFG.Currencies or {}) do
        if not GlobalCFG.DefaultCharacterItems[currencyName] then
            GlobalCFG.DefaultCharacterItems[currencyName] = { amount = currency.start or 0 }
        end
    end
end

local function heldItem(player)
    return player:GetSession('heldItem')
end

local function setHeld(player, uid, inventoryId)
    if not uid then
        player:ClearSession('heldItem')
        return
    end

    local inv = S.accessibleInventory(player, inventoryId) or S.characterInventory(player)
    local record = inv and S.findRecord(inv, uid)

    if not inv or not record then
        return
    end

    player:SetSession('heldItem', {
        uid = recordUid(record),
        name = record.name,
        amount = 1,
        inventoryId = inv.id,
    })

    local def = definition(record.name)
    local model = def and def.objectModel or 0
    local weaponHash = 0

    local weapons = Modules.Get('weapons')
    if weapons and weapons.GetWeapon then
        local ok, weapon = pcall(weapons.GetWeapon, weapons, record.name)
        if ok and weapon then
            weaponHash = weapon.hash or 0
        end
    end

    m:EmitClient('handItemModel', player.source, model, weaponHash)
end

local function eventInventory(player, inventoryId)
    if inventoryId == nil then
        return S.characterInventory(player)
    end

    return S.accessibleInventory(player, inventoryId)
end

m:OnNet('moveItem', function(playerId, fromInventoryId, fromSlot, itemUid, toInventoryId, toSlot, amount)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local from = eventInventory(player, fromInventoryId)
    local to = eventInventory(player, toInventoryId)

    if not from or not to or isSealed(from) then
        notify(playerId, i18n('generic_error'))
        return
    end

    local record = S.findRecord(from, itemUid)

    if not record then
        return
    end

    local okContainer = S.containerAccepts(to, record.name)

    if not okContainer then
        notify(playerId, i18n('generic_error'))
        return
    end

    local isUnique = definition(record.name) and definition(record.name).isUnique == true
    local moveAmount = asInteger(amount)

    if isUnique then
        moveAmount = 1
    elseif not moveAmount then
        local slot = asInteger(fromSlot)
        local piles = from.grid:Snapshot(recordUid(record)) or {}
        moveAmount = record.amount

        for i = 1, #piles do
            if piles[i].slot == slot then
                moveAmount = piles[i].amount
                break
            end
        end
    end

    if from.id == to.id then
        if not asInteger(toSlot) then
            return
        end

        local operation, reason = from.grid:Move(asInteger(fromSlot), asInteger(toSlot), moveAmount)

        if not operation then
            syncPilesMany(from, { recordUid(record) })
            return
        end

        syncPilesMany(from, operation.uids)
        S.save(from)
        return
    end

    local ok, reason = S.transfer(from, record, to, moveAmount, asInteger(toSlot), asInteger(fromSlot))

    if not ok then
        if type(reason) == 'string' then
            notify(playerId, reason)
        end
    end
end)

m:OnNet('moveSlot', function(playerId, inventoryId, from, to, amount)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or isSealed(inv) then
        return
    end

    local operation, reason = inv.grid:Move(asInteger(from), asInteger(to), asInteger(amount))

    if not operation then
        syncPilesMany(inv, {})
        return
    end

    syncPilesMany(inv, operation.uids)
    S.save(inv)
end)

m:OnNet('gatherSlots', function(playerId, inventoryId, slot)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or isSealed(inv) then
        return
    end

    local uid = inv.grid:Gather(asInteger(slot))

    if uid then
        syncPiles(inv, uid, inv.grid:Snapshot(uid) or {})
        S.save(inv)
    end
end)

m:OnNet('sortSlots', function(playerId, inventoryId, by, descending)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or isSealed(inv) then
        return
    end

    if by ~= 'name' and by ~= 'weight' then
        return
    end

    local changed = sortInventory(inv, by, descending == true)

    syncPilesMany(inv, changed)
    S.save(inv)
end)

m:OnNet('holdItem', function(playerId, itemUid, inventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if itemUid == nil then
        player:ClearSession('heldItem')
        return
    end

    setHeld(player, itemUid, inventoryId)
end)

m:OnNet('clearHand', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('heldItem')
    end
end)

SEED.On('inventory:handTaken', function(player, by)
    if not player then
        return
    end

    player:ClearSession('heldItem')
    m:EmitClient('handTaken', player.source, by or 'item')
end)

m:OnNet('giveItem', function(playerId, targetId, itemUid, amount, slot, inventoryId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(asInteger(targetId) or -1)

    if not player or not target or not target:GetCharacter() then
        return
    end

    if target.source == playerId then
        return
    end

    if playerDistance(player, target) > GIVE_MAX_DISTANCE then
        notify(playerId, i18n('no_players_nearby'))
        return
    end

    local from = eventInventory(player, inventoryId)

    if not from then
        return
    end

    local record = S.findRecord(from, itemUid)

    if not record then
        return
    end

    local def = definition(record.name)

    if def and def.canRemove == false then
        notify(playerId, i18nU('not_droppable', record.label or record.name))
        return
    end

    local giveAmount = definition(record.name) and definition(record.name).isUnique and 1 or math.min(asInteger(amount) or record.amount, record.amount)
    local to = S.characterInventory(target)

    if giveAmount < 1 then
        return
    end

    if not to then
        return
    end

    local ok, reason = S.transfer(from, record, to, giveAmount, nil, asInteger(slot))

    if not ok then
        if type(reason) == 'string' then
            notify(playerId, reason)
        end

        return
    end

    player:ClearSession('heldItem')
    m:EmitClient('receivedItem', target.source, giveAmount, record.label or record.name)

    writeLog('inventory.give', '${actor} gave ${amount} ${item} to ${target}', {
        actor = player,
        target = target,
        amount = giveAmount,
        item = record.name,
    })
end)

local function getDropCoords(player, offset)
    local coords = playerCoords(player)
    local heading = player:GetHeading()
    local radians = math.rad(heading)
    local forward = vector3(-math.sin(radians), math.cos(radians), 0.0)
    local right = vector3(math.cos(radians), math.sin(radians), 0.0)

    if type(offset) == 'table' and (offset.x or offset[1]) then
        local x = math.max(-3.0, math.min(3.0, tonumber(offset.x or offset[1]) or 0.0))
        local y = tonumber(offset.y or offset[2]) or 0.0

        return coords + right * x + forward * (y > 0.0 and math.min(y, 3.0) or 1.0) + vector3(0.0, 0.0, 0.2)
    end

    return coords + forward * 0.8 + vector3(0.0, 0.0, 0.2)
end

local function dropRecordToGround(player, inv, record, amount, coords, options)
    local item = clientItem(record, inv)

    item.amount = amount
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

    S.removeAmount(inv, record, amount, options and options.slot or nil)

    local def = definition(record.name)

    return S.createLoot(item, coords, {
        objectModel = def and def.objectModel,
        thrownBy = options and options.thrownBy or nil,
        pose = options and options.pose or nil,
        throwId = options and options.throwId or nil,
    })
end

m:OnNet('dropItem', function(playerId, itemUid, amount, windowOffset, slot, inventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or (inv.container and inv.container.sealed) then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record then
        return
    end

    local def = definition(record.name)

    if def and def.canRemove == false then
        notify(playerId, i18nU('not_droppable', record.label or record.name))
        return
    end

    local dropAmount = def and def.isUnique and 1 or math.min(asInteger(amount) or record.amount, record.amount)

    if dropAmount < 1 then
        return
    end

    player:ClearSession('heldItem')
    dropRecordToGround(player, inv, record, dropAmount, getDropCoords(player, windowOffset), { slot = asInteger(slot) })

    writeLog('inventory.drop', '${actor} dropped ${amount} ${item}', {
        actor = player,
        amount = dropAmount,
        item = record.name,
    })
end)

m:OnNet('placeItem', function(playerId, itemUid, amount, coords, forward, up, slot, inventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or isSealed(inv) then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record then
        return
    end

    local def = definition(record.name)

    if def and def.canRemove == false then
        return
    end

    if type(coords) ~= 'vector3' or #(coords - playerCoords(player)) > PLACE_MAX_DISTANCE then
        return
    end

    local placeAmount = def and def.isUnique and 1 or math.min(asInteger(amount) or record.amount, record.amount)

    if placeAmount < 1 then
        return
    end

    local pose = nil

    if type(forward) == 'vector3' and type(up) == 'vector3' then
        pose = { forward = forward, up = up }
    end

    player:ClearSession('heldItem')
    dropRecordToGround(player, inv, record, placeAmount, coords, { slot = asInteger(slot), pose = pose })
end)

local nextThrowId = 0

m:OnNet('throwItem', function(playerId, itemUid, amount, start, velocity, slot, inventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv or isSealed(inv) then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record then
        return
    end

    local def = definition(record.name)

    if def and def.canRemove == false then
        return
    end

    if type(start) ~= 'vector3' or type(velocity) ~= 'vector3' then
        return
    end

    if #(start - playerCoords(player)) > 2.5 or #velocity > 50.0 then
        return
    end

    local throwAmount = def and def.isUnique and 1 or math.min(asInteger(amount) or record.amount, record.amount)

    if throwAmount < 1 then
        return
    end

    local item = clientItem(record, inv)
    item.amount = throwAmount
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

    nextThrowId = nextThrowId + 1
    local throwId = nextThrowId

    pendingThrows[throwId] = {
        id = throwId,
        item = item,
        coords = start,
        velocity = velocity,
        at = GetGameTimer(),
        thrower = playerId,
        inventoryId = inv.id,
        record = record,
        slot = asInteger(slot),
        objectModel = def and def.objectModel or 0,
    }

    player:ClearSession('heldItem')
    S.removeAmount(inv, record, throwAmount, asInteger(slot))

    local model = def and def.objectModel or 0

    local nearby = ServerPlayer.GetNearby(start, 100.0)

    for i = 1, #nearby do
        m:EmitClient('handItemThrown', nearby[i].source, throwId, playerId, record.name, start, velocity, model, 0)
    end
end)

m:OnNet('thrownItemLanded', function(playerId, throwId, coords, forward, up)
    local throw = pendingThrows[asInteger(throwId) or -1]

    if not throw or throw.thrower ~= playerId then
        return
    end

    throwId = asInteger(throwId)
    pendingThrows[throwId] = nil

    if type(coords) ~= 'vector3' then
        return
    end

    if #(coords - throw.coords) > 80.0 then
        coords = throw.coords
    end

    local pose = type(forward) == 'vector3' and type(up) == 'vector3'
        and { forward = forward, up = up } or nil

    local loot = S.createLoot(throw.item, coords, {
        objectModel = throw.objectModel,
        thrownBy = playerId,
        pose = pose,
        throwId = throwId,
    })

    local nearby = ServerPlayer.GetNearby(coords, 100.0)

    for i = 1, #nearby do
        m:EmitClient('handItemLanded', nearby[i].source, throwId, loot.id)
    end

    writeLog('inventory.throw', '${actor} threw ${amount} ${item}', {
        actor = playerId,
        amount = throw.item.amount,
        item = throw.item.name,
    })
end)

CreateThread(function()
    while true do
        Wait(1000)

        local now = GetGameTimer()

        for throwId, throw in pairs(pendingThrows) do
            if now - throw.at > THROW_TIMEOUT then
                pendingThrows[throwId] = nil

                local loot = S.createLoot(throw.item, throw.coords, {
                    objectModel = throw.objectModel,
                    thrownBy = throw.thrower,
                    throwId = throwId,
                })

                local nearby = ServerPlayer.GetNearby(throw.coords, 100.0)

                for i = 1, #nearby do
                    m:EmitClient('handItemLanded', nearby[i].source, throwId, loot.id)
                end
            end
        end
    end
end)

m:OnNetCb('pickupLoot', function(playerId, reply, lootId, toSlot, toInventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply(i18n('generic_error'))
    end

    local loot = S.getLoot(lootId)

    if not loot then
        return reply(i18n('generic_error'))
    end

    if #(loot.coords - playerCoords(player)) > (CFG.PickupRadius or 2.0) + 1.0 then
        return reply(i18n('generic_error'))
    end

    local destination = toInventoryId and S.accessibleInventory(player, toInventoryId) or S.characterInventory(player)

    if not destination then
        return reply(i18n('generic_error'))
    end

    if not S.containerAccepts(destination, loot.item.name) then
        return reply(i18n('generic_error'))
    end

    local ok, reason = S.canHold(destination, loot.item.name, loot.item.amount, loot.item.extra, asInteger(toSlot))

    if not ok then
        return reply(reason or i18n('not_enough_space'))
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

    local record, err = S.addItem(destination, item.name, item.amount, item.extra, nil, asInteger(toSlot), template)

    if not record then
        return reply(err or i18n('not_enough_space'))
    end

    S.removeLoot(loot.id)

    reply(nil)
end)

m:OnNet('deleteLoot', function(playerId, lootId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('delete_items') then
        return
    end

    local loot = S.getLoot(lootId)

    if not loot then
        return
    end

    if #(loot.coords - playerCoords(player)) > 10.0 then
        return
    end

    S.removeLoot(loot.id)

    writeLog('inventory.loot.deleted', '${actor} deleted the loot ${item}', {
        actor = player,
        item = loot.item.name,
    })
end)

m:OnNet('deleteItem', function(playerId, itemUid, amount, slot, inventoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('delete_items') then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record then
        return
    end

    local def = definition(record.name)
    local deleteAmount = def and def.isUnique and 1 or math.min(asInteger(amount) or record.amount, record.amount)

    if deleteAmount < 1 then
        return
    end

    local containerId = record.containerInventoryId
    local itemName = record.name
    local uid = recordUid(record)

    S.removeAmount(inv, record, deleteAmount, asInteger(slot))

    if containerId and not S.findRecord(inv, uid) then
        S.removeInventory(containerId)
    end

    writeLog('inventory.item.deleted', '${actor} deleted ${amount} ${item}', {
        actor = player,
        amount = deleteAmount,
        item = itemName,
    })
end)

m:OnNet('renameItem', function(playerId, itemUid, label)
    local player = SEED.GetPlayer(playerId)
    local inv = player and S.characterInventory(player)

    if not inv then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record or not record.uniqueId then
        return
    end

    label = Utils.String.Trim(type(label) == 'string' and label or '')

    if label == '' or #label > 30 then
        return
    end

    local oldLabel = record.label or (definition(record.name) and definition(record.name).label) or record.name

    record.label = label

    sendToViewers(inv, 'inventory:item:renamed', inv.id, recordUid(record), label, oldLabel)

    S.save(inv)
end)

m:OnNet('item:action', function(playerId, actionId, itemUid, inventoryId, data)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local inv = eventInventory(player, inventoryId)

    if not inv then
        return
    end

    local record = S.findRecord(inv, itemUid)

    if not record then
        return
    end

    if actionId == 'delete' then
        if not player:HasPermission('delete_items') then
            return
        end

        local def = definition(record.name)
        local amount = def and def.isUnique and 1 or record.amount

        S.removeAmount(inv, record, amount, nil)
        return
    end

    if actionId ~= 'delete' and isSealed(inv) then
        return
    end

    local def = definition(record.name)

    if not def then
        return
    end

    local action = def:GetAction(actionId)

    if action and action.fn then
        local ok, err = pcall(action.fn, player, record, inv, data)

        if not ok then
            IO.Error(('inventory action %s/%s failed: %s'):format(record.name, actionId, tostring(err)))
        end
    end
end)

function m.CreateInventory(optionsOrId, maybeOptions)
    local options = optionsOrId

    if type(optionsOrId) == 'string' then
        options = maybeOptions or {}
        options.id = optionsOrId
    end

    local id = options.id or ('inventory:%s'):format(DB.GenerateId())
    local inv = S.createInventory(id, options)

    if options.persist ~= false then
        persistExternal(inv)
    end

    return inv
end

function m.RegisterInventory(id, options)
    local existing = S.getInventory(id)

    if existing then
        return existing
    end

    local inv = S.createInventory(id, options)
    persistExternal(inv)

    return inv
end

function m.UnregisterInventory(inventoryId)
    S.removeInventory(inventoryId)
end

function m.GetInventoryById(id)
    return S.getInventory(id)
end

function m.GetItem(inventoryId, itemUid)
    local inv = S.getInventory(inventoryId)
    return inv and S.findRecord(inv, itemUid) or nil
end

function m.GetItemCount(inventoryId, itemName)
    local inv = S.getInventory(inventoryId)

    if not inv then
        return 0
    end

    local count = 0

    for i = 1, #inv.items do
        if inv.items[i].name == itemName then
            count = count + inv.items[i].amount
        end
    end

    return count
end

function m.HasItem(inventoryId, itemName, amount)
    return m.GetItemCount(inventoryId, itemName) >= (amount or 1)
end

function m.SetItemExtra(inventoryId, itemUid, key, value)
    local inv = S.getInventory(inventoryId)
    local record = inv and S.findRecord(inv, itemUid)

    if not record then
        return false
    end

    record.extra = record.extra or {}
    local oldValue = record.extra[key]
    record.extra[key] = value

    sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, itemUid, key, { new = value, old = oldValue })
    S.save(inv)

    return true
end

function m.SetItemAmount(inventoryId, itemUid, amount)
    local inv = S.getInventory(inventoryId)
    local record = inv and S.findRecord(inv, itemUid)

    if not record then
        return false
    end

    amount = asInteger(amount)

    if not amount or amount < 0 then
        return false
    end

    local oldAmount = record.amount

    if amount == oldAmount then
        return true
    end

    if amount > oldAmount then
        local ok = S.canHold(inv, record.name, amount - oldAmount, record.extra, nil, record)

        if not ok then
            return false
        end
    end

    S.setAmount(inv, record, amount, nil)

    if amount > 0 then
        syncAmount(inv, recordUid(record), amount, oldAmount, inv.grid:Snapshot(recordUid(record)))
    end

    S.save(inv)
    S.pushCurrencyTotals(inv)

    return true
end

function m.SetItemLabel(inventoryId, itemUid, label)
    local inv = S.getInventory(inventoryId)
    local record = inv and S.findRecord(inv, itemUid)

    if not record then
        return false
    end

    label = Utils.String.Trim(type(label) == 'string' and label or '')

    if label == '' or #label > 30 then
        return false
    end

    local oldLabel = record.label or (definition(record.name) and definition(record.name).label) or record.name
    record.label = label

    sendToViewers(inv, 'inventory:item:renamed', inv.id, itemUid, label, oldLabel)
    S.save(inv)

    return true
end

function m.AddItemToInventory(inventoryId, itemName, amount, extra, metadata)
    local inv = S.getInventory(inventoryId)

    if not inv then
        return nil
    end

    return S.addItem(inv, itemName, amount, extra, metadata, nil)
end

function m.RemoveItemFromInventory(inventoryId, itemName, amount)
    local inv = S.getInventory(inventoryId)

    if not inv then
        return false
    end

    local record = S.findRecord(inv, itemName)

    if not record then
        return false
    end

    local wanted = amount == nil and record.amount or math.tointeger(tonumber(amount))

    if not wanted or wanted < 1 or record.amount < wanted then
        return false
    end

    return S.removeAmount(inv, record, wanted, nil) == wanted
end

function m.AddItemToCharacter(player, itemName, amount, extra, metadata)
    local inv = S.characterInventory(player)

    if not inv then
        return nil
    end

    return S.addItem(inv, itemName, amount, extra, metadata, nil)
end

function m.RemoveItemFromCharacter(player, itemName, amount)
    local inv = S.characterInventory(player)

    if not inv then
        return false
    end

    local record = S.findRecord(inv, itemName)

    if not record then
        return false
    end

    local wanted = amount == nil and record.amount or math.tointeger(tonumber(amount))

    if not wanted or wanted < 1 or record.amount < wanted then
        return false
    end

    return S.removeAmount(inv, record, wanted, nil) == wanted
end

function m.OpenInventoryFor(playerId, inventory)
    local inv = type(inventory) == 'string' and S.getInventory(inventory) or inventory

    if not inv then
        return
    end

    S.allowInventory(playerId, inv)
    S.syncInit(playerId, inv)
end

function m.OnVehicleContainerOpened(player, vehicle, containerType, container, inventoryId)
    if not player or not container or not inventoryId then
        return
    end

    if inventories[inventoryId] then
        S.removeInventory(inventoryId)
    end

    local items = {}

    for i = 1, #(container.items or {}) do
        local raw = container.items[i]
        local amount = asInteger(raw.amount) or 0

        if amount > 0 and type(raw.name) == 'string' then
            local piles = raw.piles

            if not piles and raw.slot then
                local slot = asInteger(raw.slot)
                if slot and slot >= 1 then
                    piles = { { slot = slot, amount = amount } }
                end
            end

            items[#items + 1] = {
                id = DB.GenerateId(),
                name = raw.name,
                amount = amount,
                uniqueId = raw.uniqueId,
                stackKey = raw.stackKey,
                label = raw.label,
                extra = raw.extra or {},
                metadata = raw.metadata,
                piles = piles,
            }
        end
    end

    local data = {
        id = inventoryId,
        name = containerType == 'glovebox' and i18n('glovebox') or i18n('trunk'),
        maxWeight = 1000.0,
        slots = container.slots or 40,
        illegalSlots = (container.illegalSlots and container.illegalSlots > 0) and container.illegalSlots or nil,
        items = items,
        ownerType = 'vehicle',
        ownerId = vehicle and vehicle.id or nil,
    }

    local inv = hydrateInventory(data, inventoryId)

    inv.persist = false
    inv.vehicle = {
        vehicle = vehicle,
        containerType = containerType,
        container = container,
    }

    inv.onSave = function(target)
        container.items = {}

        for i = 1, #target.items do
            local record = target.items[i]
            local pile = record.piles and record.piles[1]

            container.items[#container.items + 1] = {
                name = record.name,
                amount = record.amount,
                slot = pile and pile.slot or i,
                uniqueId = record.uniqueId,
                stackKey = record.stackKey,
                label = record.label,
                extra = record.extra,
                metadata = record.metadata,
            }
        end

        local vehicleModule = Modules.Get('vehicle')

        if vehicleModule and vehicleModule.Repository and vehicleModule.Repository.Save then
            pcall(vehicleModule.Repository.Save, vehicle)
        end
    end

    registerInventory(inv)

    player:SetSession('vehicleContainerInventoryId', inventoryId)
    player:SetSession('vehicleContainerType', containerType)

    S.allowInventory(player.source, inv)
    S.syncInit(player.source, inv)
end

function m.AddItem(player, name, amount, extra, metadata)
    local inv = player and S.characterInventory(player)

    if not inv then
        return nil
    end

    return S.addItem(inv, name, amount, extra, metadata, nil)
end

function m.GetDroppedLootCoords(lootId)
    local loot = S.getLoot(lootId)
    return loot and loot.coords or nil
end

function m.HoldItem(player, invItem)
    local inv = player and S.characterInventory(player)

    if not inv or type(invItem) ~= 'table' then
        return
    end

    local uid = invItem.uid or (invItem.name and recordUid(invItem))
    local record = uid and S.findRecord(inv, uid)

    if record then
        setHeld(player, recordUid(record), inv.id)
    end
end

function m.UseInHand(player, invItem, contextId, ...)
    local inv = player and S.characterInventory(player)

    if not inv or type(invItem) ~= 'table' or not contextId then
        return
    end

    local uid = invItem.uid or (invItem.name and recordUid(invItem))
    if not uid then
        return
    end

    m:EmitClient('startHandContext', player.source, uid, inv.id, contextId, ...)
end

function m.ToggleEquip(player, invItem)
    local inv = player and S.characterInventory(player)

    if not inv or type(invItem) ~= 'table' then
        return false
    end

    local uid = invItem.uid or (invItem.name and recordUid(invItem))
    local record = uid and S.findRecord(inv, uid)

    if not record then
        return false
    end

    record.extra = record.extra or {}

    local equipped = record.extra.e == true
    local name = record.name

    if not equipped then
        for i = 1, #inv.items do
            local other = inv.items[i]

            if other ~= record and other.name == name and other.extra and other.extra.e == true then
                other.extra.e = nil

                local otherUid = recordUid(other)
                if #(inv.grid:Snapshot(otherUid) or {}) == 0 then
                    inv.grid:Put(otherUid, gridItemOf(other), other.amount)
                end

                other.piles = inv.grid:Snapshot(otherUid) or {}
                sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, otherUid, 'e', { new = nil, old = true })
                sendToViewers(inv, 'inventory:item:pilesUpdated', inv.id, otherUid, other.piles)
            end
        end
    end

    if equipped then
        record.extra.e = nil
        inv.grid:Put(uid, gridItemOf(record), record.amount)
    else
        record.extra.e = true
        inv.grid:Release(uid)
    end

    record.piles = inv.grid:Snapshot(uid) or {}

    sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, uid, 'e', { new = record.extra.e, old = equipped or nil })
    sendToViewers(inv, 'inventory:item:pilesUpdated', inv.id, uid, record.piles)

    S.save(inv)
    SEED.Emit('equipables:changed', player, name, not equipped, record)

    return true
end

SEED.On('inventory:dropFromVehicle', function(player, identifier, name, amount, coords)
    local def = definition(name)
    amount = asInteger(amount) or 0

    if not def or amount < 1 or type(coords) ~= 'vector3' then
        return
    end

    local item = {
        name = name,
        label = def.label or name,
        category = def.category,
        isIllegal = def.isIllegal == true,
        icon = def.icon,
        description = def.description,
        weight = tonumber(def.weight) or 1.0,
        amount = amount,
        extra = {},
    }

    S.createLoot(item, coords, { objectModel = def.objectModel })
end)

SEED.On('inventory:pickupLootToVehicle', function(player, identifier, lootId, container)
    if not container or not player then
        return
    end

    local loot = S.getLoot(lootId)

    if not loot then
        return
    end

    if #(loot.coords - player:GetCoords()) > PICKUP_MAX_DISTANCE + 1.0 then
        return
    end

    for _, inv in pairs(inventories) do
        if inv.vehicle and inv.vehicle.container == container then
            local record = S.findRecord(inv, loot.item.name)
            local template = {
                name = loot.item.name,
                uniqueId = loot.item.uniqueId,
                stackKey = loot.item.stackKey,
                label = loot.item.label,
                extra = loot.item.extra,
                containerInventoryId = loot.item.containerInventoryId,
            }

            local added = S.addItem(inv, loot.item.name, loot.item.amount, loot.item.extra, nil, nil, template)

            if added then
                S.removeLoot(loot.id)
            end

            return
        end
    end

    container.items = container.items or {}

    if #container.items >= (container.slots or 40) then
        return
    end

    container.items[#container.items + 1] = {
        name = loot.item.name,
        amount = loot.item.amount,
        slot = #container.items + 1,
        uniqueId = loot.item.uniqueId,
        stackKey = loot.item.stackKey,
        label = loot.item.label,
        extra = loot.item.extra,
        containerInventoryId = loot.item.containerInventoryId,
    }

    S.removeLoot(loot.id)
end)

SEED.On('vehicle:containerClosed', function(player, _, containerType)
    local inventoryId = player:GetSession('vehicleContainerInventoryId')

    if not inventoryId then
        return
    end

    if containerType and player:GetSession('vehicleContainerType') ~= containerType then
        return
    end

    local inv = inventories[inventoryId]

    if inv then
        S.removeViewer(player.source, inv)

        local allowed = player:GetSession('allowedInventories')
        if allowed then
            allowed[inventoryId] = nil
        end
    end

    player:ClearSession('vehicleContainerInventoryId')
    player:ClearSession('vehicleContainerType')
end)

SEED.On('vehicle:containerChanged', function(player, vehicle, containerType, container)
    if not player or not container then
        return
    end

    for id, inv in pairs(inventories) do
        if inv.vehicle and inv.vehicle.container == container then
            m.OnVehicleContainerOpened(player, vehicle, containerType, container, id)
            return
        end
    end
end)

SEED.On('equipables:changed', function(player, name, equipped, item)
    if not player or not name then
        return
    end

    local inv = S.characterInventory(player)

    if not inv then
        return
    end

    local preferred = type(item) == 'table' and item.name and S.findRecord(inv, recordUid(item)) or nil

    for i = 1, #inv.items do
        local record = inv.items[i]

        if record.name == name
            and (not preferred or record == preferred)
            and (record.extra and record.extra.e == true) == (equipped == true)
        then
            local uid = recordUid(record)
            local piles = inv.grid:Snapshot(uid) or {}

            sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, uid, 'e', {
                new = record.extra and record.extra.e or nil,
                old = (not equipped) or nil,
            })

            if equipped == true and #piles > 0 then
                inv.grid:Release(uid)
                record.piles = {}
                sendToViewers(inv, 'inventory:item:pilesUpdated', inv.id, uid, record.piles)
                S.save(inv)
            elseif equipped ~= true and #piles == 0 then
                inv.grid:Put(uid, gridItemOf(record), record.amount)
                record.piles = inv.grid:Snapshot(uid) or {}
                sendToViewers(inv, 'inventory:item:pilesUpdated', inv.id, uid, record.piles)
                S.save(inv)
            end

            return
        end
    end
end)

function m.CloseInventoryFor(playerId, inventory)
    local inv = type(inventory) == 'string' and inventories[inventory] or inventory

    if inv then
        S.removeViewer(playerId, inv)

        local player = SEED.GetPlayer(playerId)
        local allowed = player and player:GetSession('allowedInventories')

        if allowed then
            allowed[inv.id] = nil
        end
    end
end

function m.GetInventory(inventoryId)
    return S.getInventory(inventoryId)
end

function m.GetInternal()
    return S
end

function m.FindRecord(inventoryId, name, uniqueId)
    local inv = S.getInventory(inventoryId)

    if not inv or type(name) ~= 'string' then
        return nil
    end

    for i = 1, #inv.items do
        local record = inv.items[i]

        if record.name == name then
            if uniqueId == nil or uniqueId == ''
                or record.uniqueId == uniqueId
                or record.stackKey == uniqueId
                or recordUid(record) == uniqueId then
                return record
            end
        end
    end

    return nil
end

function m.GetCharacterInventoryId(player)
    local inv = player and S.characterInventory(player)
    return inv and inv.id or nil
end

function m.TransferItem(fromInventoryId, toInventoryId, name, amount, uniqueId, toSlot, fromSlot)
    local fromInv = S.getInventory(fromInventoryId)
    local toInv = S.getInventory(toInventoryId)

    if not fromInv or not toInv or fromInv == toInv then
        return false, i18n('generic_error')
    end

    if amount ~= nil and (math.type(amount) ~= 'integer' or amount < 1) then
        return false, i18n('layouts.words.invalid_amount')
    end

    local record = m.FindRecord(fromInventoryId, name, uniqueId)

    if not record then
        return false, i18n('generic_error')
    end

    return S.transfer(fromInv, record, toInv, amount or record.amount, toSlot, fromSlot)
end

function m.TransferFromCharacter(player, toInventoryId, name, amount, uniqueId, toSlot, fromSlot)
    local fromId = m.GetCharacterInventoryId(player)

    if not fromId then
        return false, i18n('generic_error')
    end

    return m.TransferItem(fromId, toInventoryId, name, amount, uniqueId, toSlot, fromSlot)
end

function m.TransferToCharacter(player, fromInventoryId, name, amount, uniqueId, toSlot, fromSlot)
    local toId = m.GetCharacterInventoryId(player)

    if not toId then
        return false, i18n('generic_error')
    end

    return m.TransferItem(fromInventoryId, toId, name, amount, uniqueId, toSlot, fromSlot)
end

local BAG_ITEM <const> = 'bag'
local BAG_MAX_CAPACITY <const> = 1000.0

local function findBag(inv)
    local first = nil

    for i = 1, #(inv.items or {}) do
        local record = inv.items[i]

        if record.name == BAG_ITEM then
            if record.extra and record.extra.e then
                return record, true
            end

            first = first or record
        end
    end

    return first, false
end

function m.RefreshBagWeight(player)
    local inv = player and S.characterInventory(player)

    if not inv then
        return
    end

    local bag, worn = findBag(inv)
    local bonus = worn and tonumber(bag.extra.w) or 0
    local maxWeight = (GlobalCFG.MaxWeight or DEFAULT_MAX_WEIGHT) + math.max(bonus, 0)
    local old = inv.maxWeight

    if old ~= maxWeight then
        inv.maxWeight = maxWeight
        syncMaxWeight(inv, old)
        S.save(inv)
    end
end

local function refreshLater(player)
    if not player or not player.source then
        return
    end

    local playerId = player.source

    SetTimeout(250, function()
        local current = SEED.GetPlayer(playerId)

        if current then
            m.RefreshBagWeight(current)
        end
    end)
end

SEED.On('clothes:equipped', refreshLater)
SEED.On('clothes:unequipped', refreshLater)
SEED.On('equipables:changed', refreshLater)
SEED.On('player:characterSelected', refreshLater)

SEED.On('player:itemAdded', function(player, _, name)
    if name == BAG_ITEM then
        refreshLater(player)
    end
end)

SEED.On('player:itemRemoved', function(player, name)
    if name == BAG_ITEM then
        refreshLater(player)
    end
end)

RegisterCommand('bagweight', function(source, args)
    local caller = source ~= 0 and SEED.GetPlayer(source) or nil

    local function answer(text)
        if caller then
            caller:Notify(text)
        else
            print(text)
        end
    end

    if source ~= 0 and not (caller and (caller:HasPermission('owner') or caller:HasPermission('access_admin_menu') or caller:HasPermission('give_items'))) then
        return
    end

    local capacity = tonumber(args[1])
    local targetId = tonumber(args[2]) or source
    local target = targetId and targetId ~= 0 and SEED.GetPlayer(targetId) or nil

    if not capacity or capacity < 0 or capacity > BAG_MAX_CAPACITY or not target then
        return answer(('Usage : /bagweight <kg 0-%d> [id joueur]'):format(BAG_MAX_CAPACITY))
    end

    local inv = S.characterInventory(target)
    local bag, worn = inv and findBag(inv)

    if not bag then
        return answer('~r~Aucun sac~s~ dans l\'inventaire du joueur.')
    end

    bag.extra = bag.extra or {}

    local old = bag.extra.w
    bag.extra.w = capacity + 0.0

    sendToViewers(inv, 'inventory:item:extraUpdated', inv.id, recordUid(bag), 'w', { new = bag.extra.w, old = old })
    S.save(inv)
    m.RefreshBagWeight(target)

    answer(('Sac réglé à ~g~%.1f kg~s~%s.'):format(capacity, worn and '' or ' (non porté : il comptera une fois mis)'))
end, false)