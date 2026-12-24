--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local CFG = m:CFG()

local netEventMod = Modules.Get('net-event')

local SHOP_DISTANCE <const> = 6.0

local groceries = {}

m.Groceries = groceries

local function toVec3(v)
    if type(v) == 'vector3' or type(v) == 'vector4' then
        return vector3(v.x, v.y, v.z)
    end

    if type(v) == 'table' and v.x then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

local function defaultData()
    return {
        clerkState = m.ClerkStates.IDLE,
        stolenProps = {},
        isTillBroken = false,
        isTillEmpty = false,
    }
end

local function addGrocery(node)
    local id = node.nodeId or node.id
    local coords = node.npc and toVec3(node.npc.coords)

    if not id or not coords or node.nodeDisabled then
        return
    end

    local grocery = groceries[id]

    if grocery then
        grocery.coords = coords
        grocery.heading = tonumber(node.npc.heading) or 0.0
        grocery.netEvent.coords = coords
        return
    end

    local netEvent = netEventMod.NetEvent(m.GroceryNetEventId(id), coords, 0, defaultData(), m.GrocerySyncDistance)

    groceries[id] = {
        id = id,
        coords = coords,
        heading = tonumber(node.npc.heading) or 0.0,
        netEvent = netEvent,
    }
end

local function refreshGroceries()
    local editor = Modules.Get('world-editor')

    if not editor or not editor.GetNodesOfType then
        return
    end

    for _, node in ipairs(editor.GetNodesOfType('groceries') or {}) do
        local ok, err = pcall(addGrocery, node)

        if not ok then
            IO.Warn(('groceries-gta5: store %s: %s'):format(tostring(node.nodeId), tostring(err)))
        end
    end
end

function m.GetServerGrocery(id)
    if type(id) ~= 'string' then
        return nil
    end

    if not groceries[id] then
        refreshGroceries()
    end

    return groceries[id]
end

function m.GetClosestGrocery(coords, maxDistance)
    local best, bestDistance

    for _, grocery in pairs(groceries) do
        local distance = #(coords - grocery.coords)

        if distance <= maxDistance and (not bestDistance or distance < bestDistance) then
            best, bestDistance = grocery, distance
        end
    end

    return best
end

function m.IsNear(player, grocery, maxDistance)
    return player ~= nil and #(player:GetCoords() - grocery.coords) <= maxDistance
end

function m.SendStoreEvent(grocery, eventName, ...)
    grocery.netEvent:SendEvent(eventName, grocery.id, ...)
end

function m.SetClerkState(grocery, state, robberSrc, weapon)
    local data = grocery.netEvent.data

    data.clerkState = state
    data.robber = robberSrc
    data.weapon = weapon

    m.SendStoreEvent(grocery, 'groceries:setClerkState', state, robberSrc, weapon)
end

function m.ResetStore(grocery)
    grocery.robbery = nil
    grocery.resetAt = nil

    local data = grocery.netEvent.data

    data.stolenProps = {}
    data.isTillBroken = false
    data.isTillEmpty = false
    data.smasher = nil
    data.alarmUntil = nil

    m.SetClerkState(grocery, m.ClerkStates.IDLE)
end

CreateThread(function()
    while not DB.IsReady() do
        Wait(1000)
    end

    Wait(5000)

    refreshGroceries()

    local count = 0

    for _ in pairs(groceries) do
        count = count + 1
    end

    IO.Debug(('groceries-gta5: %d store(s) ready'):format(count))

    while true do
        refreshGroceries()

        local now = GetGameTimer()

        for _, grocery in pairs(groceries) do
            if grocery.resetAt and now >= grocery.resetAt then
                m.ResetStore(grocery)
            end
        end

        Wait(15000)
    end
end)

local eco = Modules.Get('economy')

m:OnNetCb('getItemsData', function(_, reply)
    local data = {}

    for _, itemCfg in ipairs(CFG.Items or {}) do
        local item = SEED.GetItem(itemCfg.name)

        if item then
            data[itemCfg.name] = {
                label = item.label,
                description = item.description,
                weight = item.weight,
                category = item.category,
                icon = item.icon,
                effects = item.effects,
            }
        else
            data[itemCfg.name] = { label = itemCfg.label }
        end
    end

    reply(data)
end)

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function lifeCost(price)
    if eco and eco.SA and eco.AT then
        return math.floor(eco.SA(price, eco.AT.LIFE_COSTS))
    end

    return math.floor(price)
end

m:OnNetCb('buyItem', function(playerId, reply, paymentMethod, bankAccountId, itemId, quantity)
    local player = SEED.GetPlayer(playerId)
    local itemCfg = CFG.Items and CFG.Items[tonumber(itemId) or 0]

    quantity = math.floor(tonumber(quantity) or 0)

    if not player or not player:GetCharacter() or not itemCfg or quantity < 1 or quantity > 100 then
        return reply('generic_error')
    end

    if itemCfg.isUnique then
        quantity = 1
    end

    local grocery = m.GetClosestGrocery(player:GetCoords(), SHOP_DISTANCE)
    local state = grocery and grocery.netEvent.data.clerkState

    if not grocery or state ~= m.ClerkStates.IDLE then
        return reply('robbery_in_progress')
    end

    if not SEED.GetItem(itemCfg.name) then
        IO.Warn(('groceries-gta5: unknown item "%s" in the shop'):format(itemCfg.name))
        return reply('generic_error')
    end

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    if not inv then
        return reply('generic_error')
    end

    if not S.canHold(inv, itemCfg.name, quantity, nil, nil, nil) then
        return reply('inventory_full')
    end

    local payment = Modules.Get('payment-gateway-gta5')
    local method = tonumber(paymentMethod) or (payment and payment.Methods.CASH) or 1
    local total = lifeCost(itemCfg.price) * quantity
    local options = { reason = 'grocery', label = 'Supérette' }

    if payment and method == payment.Methods.SOCIETY_ACCOUNT then
        local banking = Modules.Get('banking-gta5')
        local account = banking and bankAccountId and banking.GetAccount(bankAccountId)

        if not account or not account.ownerId then
            return reply('billing_error_not_enough_money')
        end

        options.societyId = account.ownerId
    end

    if total > 0 then
        local paid, err

        if payment and payment.Charge then
            paid, err = payment.Charge(player, total, method, options)
        else
            paid = player:RemoveCurrency('cash', total, 'grocery')
        end

        if not paid then
            return reply(type(err) == 'string' and err or 'not_enough_money')
        end
    end

    if itemCfg.isUnique then
        S.addItem(inv, itemCfg.name, 1, nil, nil, nil)
    else
        S.addItem(inv, itemCfg.name, quantity, nil, nil, nil)
    end

    reply(nil)
end)

local DEFAULT_STORES <const> = {
    { label = '24/7 Innocence Blvd', clerk = vector4(24.47, -1346.62, 29.50, 271.7) },
    { label = '24/7 Clinton Avenue', clerk = vector4(372.66, 326.98, 103.57, 253.7) },
    { label = '24/7 Palomino Freeway', clerk = vector4(2557.44, 380.64, 108.62, 355.3) },
    { label = '24/7 Barbareno Road', clerk = vector4(-3242.32, 1000.00, 12.83, 357.6) },
    { label = '24/7 Ineseno Road', clerk = vector4(-3040.72, 584.00, 7.91, 19.3) },
    { label = '24/7 Route 68 (Harmony)', clerk = vector4(549.24, 2670.53, 42.16, 99.0) },
    { label = '24/7 Sandy Shores', clerk = vector4(1959.82, 3740.48, 32.34, 301.6) },
    { label = '24/7 Senora Freeway', clerk = vector4(2677.47, 3279.76, 55.24, 335.1) },
    { label = '24/7 Paleto Bay', clerk = vector4(1727.68, 6415.32, 35.04, 243.0) },
    { label = 'LTD Grove Street', clerk = vector4(-46.25, -1757.67, 29.42, 48.2) },
    { label = 'LTD Mirror Park', clerk = vector4(1164.94, -323.80, 69.21, 100.0) },
    { label = 'LTD Little Seoul', clerk = vector4(-706.06, -914.53, 19.22, 88.0) },
    { label = 'LTD Richman Glen', clerk = vector4(-1819.96, 794.06, 138.08, 130.0) },
    { label = 'LTD Grapeseed', clerk = vector4(1697.87, 4922.96, 42.06, 324.7) },
    { label = "Rob's Liquor Prosperity Street", clerk = vector4(-1486.65, -377.51, 40.16, 135.0) },
    { label = "Rob's Liquor San Andreas Avenue", clerk = vector4(-1221.42, -908.08, 12.33, 31.0) },
    { label = "Rob's Liquor El Rancho", clerk = vector4(1134.25, -983.12, 46.42, 277.2) },
    { label = "Rob's Liquor Route 68", clerk = vector4(1165.92, 2710.79, 38.16, 178.0) },
    { label = "Rob's Liquor Great Ocean Highway", clerk = vector4(-2966.40, 391.70, 15.04, 85.0) },
}

local function buildDefaultStores()
    local list = {}

    for _, store in ipairs(DEFAULT_STORES) do
        local c = store.clerk
        local isLiquor = store.label:find("Rob's", 1, true) ~= nil

        list[#list + 1] = {
            label = store.label,
            values = {
                npc = {
                    model = 'mp_m_shopkeep_01',
                    name = 'Caissier',
                    props = {},
                    coords = { x = c.x, y = c.y, z = c.z - 1.0, w = c.w },
                },
                blip = {
                    coords = { x = c.x, y = c.y, z = c.z },
                    sprite = isLiquor and 93 or 52,
                    label = isLiquor and 'Magasin d\'alcool' or 'Épicerie',
                    scale = 0.7,
                    colour = isLiquor and 1 or 2,
                    alpha = 255,
                    display = 4,
                    shortRange = true,
                },
            },
        }
    end

    return list
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000
    local heists = Modules.Get('heists-handler-gta5')

    while (not heists or not heists.SeedEditorNodes) and GetGameTimer() < deadline do
        Wait(500)
        heists = Modules.Get('heists-handler-gta5')
    end

    if heists and heists.SeedEditorNodes then
        heists.SeedEditorNodes('groceries_default_v1', 'Épiceries', 'groceries', buildDefaultStores)
    else
        IO.Warn('groceries-gta5: default stores not added (heists-handler-gta5 missing)')
    end
end)