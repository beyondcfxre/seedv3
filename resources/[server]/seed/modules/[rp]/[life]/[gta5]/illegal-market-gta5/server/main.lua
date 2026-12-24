local m = Modules.Get('illegal-market-gta5')

if not m then
    return
end

local CFG <const> = m:CFG() or {}

local DRONE <const> = CFG.Drone or {}
local PROCESSING_DELAY <const> = DRONE.processingDelay or 60 * 1000
local APPROACH <const> = DRONE.approachDuration or 90 * 1000
local VISIBLE_APPROACH <const> = DRONE.visibleApproachDuration or 30 * 1000
local HOVER <const> = DRONE.hoverDuration or 1500
local PACKAGE_EXPIRATION <const> = DRONE.packageExpiration or 3 * 60 * 1000
local MAX_WEIGHT <const> = CFG.MaxOrderWeight or 40.0
local DROP_ZONE_RADIUS <const> = CFG.DropZoneRadius or 40.0
local CLAIM_RADIUS <const> = ((CFG.ClaimAnim and CFG.ClaimAnim.radius) or 2.0) + 4.0

local netEvents = Modules.Get('net-event')

local orders = {}
local zoneEvents = {}

local function now()
    return GetGameTimer()
end

local function worldEditor()
    return Modules.Get('world-editor')
end

local function inventoryMod()
    return Modules.Get('inventory')
end

local function deliveryInventoryId(playerId)
    return ('illegal_market_delivery_%s'):format(playerId)
end

local function refreshDropZones()
    if not netEvents or not netEvents.NetEvent then
        return
    end

    local editor = worldEditor()
    local seen = {}

    for _, node in ipairs(editor and editor.GetNodesOfType('illegal-market-drop-zones') or {}) do
        if node.coords and node.startPos and not node.nodeDisabled then
            local id = m.DropZoneNetEventId(node.nodeId)
            local coords = vector3(node.coords.x, node.coords.y, node.coords.z)
            local existing = zoneEvents[node.nodeId]

            if existing and not existing.destroyed and #(existing.coords - coords) < 0.1 then
                existing.syncDistance = DROP_ZONE_RADIUS
            else
                if existing then
                    existing:Destroy()
                end

                zoneEvents[node.nodeId] = netEvents.NetEvent(id, coords, 0, {}, DROP_ZONE_RADIUS)
            end

            seen[node.nodeId] = true
        end
    end

    for nodeId, netEvent in pairs(zoneEvents) do
        if not seen[nodeId] then
            netEvent:Destroy()
            zoneEvents[nodeId] = nil
        end
    end
end

local function pickDropZone()
    local editor = worldEditor()
    local candidates = {}

    for _, node in ipairs(editor and editor.GetNodesOfType('illegal-market-drop-zones') or {}) do
        if node.coords and node.startPos and not node.nodeDisabled then
            local busy = false

            for _, order in pairs(orders) do
                if order.zoneId == node.nodeId then
                    busy = true
                    break
                end
            end

            if not busy then
                candidates[#candidates + 1] = node
            end
        end
    end

    if #candidates == 0 then
        return nil
    end

    return candidates[math.random(#candidates)]
end

local function getProduct(productId)
    local editor = worldEditor()
    local node = editor and type(productId) == 'string' and editor.GetNode(productId)

    if not node or node.nodeType ~= 'illegal-market-products' or node.nodeDisabled then
        return nil
    end

    if type(node.itemId) ~= 'string' or not SEED.GetItem(node.itemId) then
        return nil
    end

    return node
end

local function balance(player)
    return player:GetCurrency('black_cash') + player:GetCurrency('cash')
end

local function pay(player, amount)
    if balance(player) < amount then
        return false
    end

    local dirty = math.min(player:GetCurrency('black_cash'), amount)

    if dirty > 0 and not player:RemoveCurrency('black_cash', dirty, 'illegal_market') then
        return false
    end

    local rest = amount - dirty

    if rest > 0 and not player:RemoveCurrency('cash', rest, 'illegal_market') then
        player:AddCurrency('black_cash', dirty, 'illegal_market_refund')
        return false
    end

    return true
end

local function zoneEventOf(order)
    return zoneEvents[order.zoneId]
end

local function sendToZone(order, eventName, ...)
    local netEvent = zoneEventOf(order)
    if not netEvent or not netEvents then
        return
    end

    local ids = netEvent:getSubscribersServerIds()
    for i = 1, #ids do
        netEvents:EmitClient(eventName, ids[i], ...)
    end
end

local function clearOrder(ownerId)
    local order = orders[ownerId]
    if not order then
        return
    end

    orders[ownerId] = nil

    if order.inventoryId then
        local inventory = inventoryMod()
        if inventory then
            inventory.UnregisterInventory(order.inventoryId)
        end
    end
end

local function landedAt(order)
    return order.placedAt + PROCESSING_DELAY + APPROACH + VISIBLE_APPROACH
end

m:OnNetCb('getCashAmount', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    reply(player and balance(player) or 0)
end)

m:OnNetCb('placeOrder', function(playerId, reply, items)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply({ success = false, error = 'unknown' })
    end

    if orders[playerId] then
        return reply({ success = false, error = 'already_ordering' })
    end

    if type(items) ~= 'table' or #items == 0 then
        return reply({ success = false, error = 'empty_cart' })
    end

    local lines, total, weight = {}, 0, 0.0

    for i = 1, math.min(#items, 50) do
        local entry = items[i]
        local product = type(entry) == 'table' and getProduct(entry.id)
        local qty = type(entry) == 'table' and math.floor(tonumber(entry.qty) or 0) or 0

        if not product or qty < 1 or qty > 1000 then
            return reply({ success = false, error = 'invalid_product' })
        end

        local item = SEED.GetItem(product.itemId)
        total = total + math.max(1, math.floor(tonumber(product.price) or 1)) * qty
        weight = weight + (tonumber(item and item.weight) or 0.0) * qty
        lines[#lines + 1] = { name = product.itemId, amount = qty }
    end

    if weight > MAX_WEIGHT then
        return reply({ success = false, error = 'too_heavy' })
    end

    local zone = pickDropZone()
    if not zone then
        return reply({ success = false, error = 'no_drop_zone' })
    end

    if not pay(player, total) then
        return reply({ success = false, error = 'not_enough_money' })
    end

    orders[playerId] = {
        ownerId = playerId,
        zoneId = zone.nodeId,
        zoneCoords = vector3(zone.coords.x, zone.coords.y, zone.coords.z),
        items = lines,
        placedAt = now(),
        dispatched = false,
        claimed = false,
        informed = {},
    }

    IO.Info(('illegal-market: %s ordered %d item line(s) for $%d'):format(player:GetName(), #lines, total))

    reply({ success = true, coords = { x = zone.coords.x, y = zone.coords.y, z = zone.coords.z } })
end)

m:OnNet('claimOrder', function(playerId)
    local order = orders[playerId]
    if not order or order.claimed then
        return
    end

    if now() < landedAt(order) then
        return
    end

    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or #(GetEntityCoords(ped) - order.zoneCoords) > CLAIM_RADIUS + 10.0 then
        return
    end

    local inventory = inventoryMod()
    if not inventory then
        return
    end

    if not order.inventoryId then
        local inventoryId = deliveryInventoryId(playerId)
        inventory.UnregisterInventory(inventoryId)
        inventory.CreateInventory(inventoryId, {
            name = 'Colis de livraison',
            maxWeight = MAX_WEIGHT * 2,
            persist = false,
        })

        for _, line in ipairs(order.items) do
            inventory.AddItemToInventory(inventoryId, line.name, line.amount)
        end

        order.inventoryId = inventoryId
    end

    inventory.OpenInventoryFor(playerId, order.inventoryId)
end)

local function isEmpty(order)
    local inventory = inventoryMod()
    local inv = inventory and order.inventoryId and inventory.GetInventory(order.inventoryId)
    return inv ~= nil and #inv.items == 0
end

local function finishClaim(order)
    order.claimed = true
    sendToZone(order, 'illegalMarket:droneClaimed', order.ownerId)

    local player = SEED.GetPlayer(order.ownerId)
    if player then
        netEvents:EmitClient('illegalMarket:droneClaimed', order.ownerId, order.ownerId)
    end

    clearOrder(order.ownerId)
end

m:OnNet('getOrderInventoryItem', function(playerId, name, amount, uniqueId, toSlot, fromSlot)
    local order = orders[playerId]
    local player = SEED.GetPlayer(playerId)
    local inventory = inventoryMod()

    if not order or not order.inventoryId or not player or not inventory then
        return
    end

    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then
        return
    end

    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or #(GetEntityCoords(ped) - order.zoneCoords) > CLAIM_RADIUS + 10.0 then
        return
    end

    local ok, reason = inventory.TransferToCharacter(player, order.inventoryId, name, amount, uniqueId, toSlot, fromSlot)
    if not ok then
        if reason then
            player:Notify(reason)
        end
        return
    end

    if isEmpty(order) then
        finishClaim(order)
    end
end)

m:OnNet('closeOrderInventory', function(playerId)
    local order = orders[playerId]
    local inventory = inventoryMod()

    if order and order.inventoryId and inventory then
        inventory.CloseInventoryFor(playerId, order.inventoryId)

        if isEmpty(order) then
            finishClaim(order)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(1000)

        local t = now()

        for ownerId, order in pairs(orders) do
            local droneStart = order.placedAt + PROCESSING_DELAY

            if not SEED.GetPlayer(ownerId) then
                sendToZone(order, 'illegalMarket:droneClear')
                clearOrder(ownerId)
            elseif t >= droneStart then
                if not order.dispatched then
                    order.dispatched = true
                    m:EmitClient('drone:dispatched', ownerId)
                end

                if t >= landedAt(order) + HOVER + PACKAGE_EXPIRATION then
                    sendToZone(order, 'illegalMarket:droneClear')
                    m:EmitClient('delivery:expired', ownerId)
                    clearOrder(ownerId)
                else
                    local netEvent = zoneEventOf(order)
                    local ids = netEvent and netEvent:getSubscribersServerIds() or {}
                    local current = {}

                    for i = 1, #ids do
                        local id = ids[i]
                        current[id] = true

                        if not order.informed[id] then
                            order.informed[id] = true
                            netEvents:EmitClient('illegalMarket:droneState', id, t - droneStart, ownerId)
                        end
                    end

                    for id in pairs(order.informed) do
                        if not current[id] then
                            order.informed[id] = nil
                        end
                    end
                end
            end
        end
    end
end)

SEED.On('player:dropped', function(player)
    local order = orders[player.source]
    if order then
        sendToZone(order, 'illegalMarket:droneClear')
        clearOrder(player.source)
    end
end)

m:On('settingsInit', refreshDropZones)
m:On('settingsChanged', refreshDropZones)

local editor = worldEditor()
if editor and editor.On then
    pcall(editor.On, editor, 'nodesChanged', refreshDropZones)
end

m:OnStart(function()
    SetTimeout(5000, refreshDropZones)

    CreateThread(function()
        while true do
            Wait(60 * 1000)
            refreshDropZones()
        end
    end)

    IO.Debug('illegal-market-gta5: server ready')
end)
