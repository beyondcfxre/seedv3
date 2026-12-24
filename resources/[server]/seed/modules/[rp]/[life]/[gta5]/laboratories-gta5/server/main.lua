local m = Modules.Get('laboratories-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local STATES <const> = m.DeliveryStates or {
    PREPARING = 0, READY_TO_DELIVER = 1, IN_PROGRESS = 2, COMPLETED = 3, EXPIRED = 4, CANCELLED = 5,
}

local COMPUTER_POS <const> = vector3(908.932, -3207.991, -97.385)
local COMPUTER_DISTANCE <const> = 4.0
local ZONE_RADIUS <const> = 8.0
local ARRIVAL_DISTANCE <const> = 12.0
local PAY_DISTANCE <const> = 4.0
local BOX_DISTANCE <const> = 5.0
local WEEK <const> = 7 * 24 * 60 * 60
local COLLECTION <const> = 'lab_deliveries'

local function societyMod() return Modules.Get('society') end
local function inventoryMod() return Modules.Get('inventory') end

local deliveries = {}

local function crewOf(player)
    local character = player and player:GetCharacter()
    local societies = societyMod()

    if not character or not societies then
        return nil
    end

    for _, entry in ipairs(character.societies or {}) do
        if type(entry.type) == 'string' and entry.type:find('crew') then
            return societies.GetSociety(entry.id)
        end
    end

    return nil
end

local function toCrew(crewId, eventName, ...)
    local societies = societyMod()
    if not societies then
        return
    end

    for _, member in ipairs(societies.GetOnlineMembers(crewId)) do
        m:EmitClient(eventName, member.source, ...)
    end
end

local function save(delivery)
    DB.Set(COLLECTION, delivery.crewId, {
        id = delivery.id,
        crewId = delivery.crewId,
        state = delivery.state,
        materials = delivery.materials,
        price = delivery.price,
        remaining = delivery.remaining,
        createdAt = delivery.createdAt,
        readyAt = delivery.readyAt,
    })
end

local function forget(delivery)
    deliveries[delivery.crewId] = nil
    DB.Delete(COLLECTION, delivery.crewId)
end

local function paths()
    local list = {}
    local editor = Modules.Get('world-editor')

    for _, node in ipairs(editor and editor.GetNodesOfType('laboratories-delivery-paths') or {}) do
        if node.from and node.to and node.zone and not node.nodeDisabled then
            list[#list + 1] = node
        end
    end

    if #list == 0 then
        for _, path in ipairs(CFG.DeliveryPath or {}) do
            list[#list + 1] = path
        end
    end

    return list
end

local function v3(value)
    return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
end

local function v4(value)
    return vector4(value.x + 0.0, value.y + 0.0, value.z + 0.0, (value.w or 0.0) + 0.0)
end

local function pick(list)
    return list[math.random(#list)]
end

local function hashOf(model)
    return type(model) == 'string' and GetHashKey(model) or math.floor(tonumber(model) or 0)
end

local function weeklyOrdered(crewId)
    local quota = DB.Get('lab_quotas', crewId)

    if not quota or (os.time() - (quota.since or 0)) >= WEEK then
        quota = { since = os.time(), ordered = {} }
        DB.Set('lab_quotas', crewId, quota)
    end

    return quota.ordered, quota
end

local function menuData(delivery)
    local now = os.time()

    return {
        id = delivery.id,
        state = delivery.state,
        materials = delivery.materials,
        readyAt = math.max(0, delivery.readyAt - now),
        expireAt = delivery.expireAt and math.max(0, delivery.expireAt - now) or nil,
        path = delivery.path and { zone = v3(delivery.path.zone) } or nil,
    }
end

local function deleteEntities(delivery)
    for _, entity in ipairs({ delivery.ped, delivery.vehicle }) do
        if entity and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end

    delivery.ped = nil
    delivery.vehicle = nil
end

local function removeBox(delivery)
    if delivery.inventoryId then
        toCrew(delivery.crewId, 'removeDeliveryBox', delivery.inventoryId)

        local inventory = inventoryMod()
        if inventory then
            inventory.UnregisterInventory(delivery.inventoryId)
        end

        delivery.inventoryId = nil
    end
end

local function finish(delivery, state)
    delivery.state = state
    toCrew(delivery.crewId, 'removeDeliveryZone')
    removeBox(delivery)

    local ped, vehicle = delivery.ped, delivery.vehicle
    delivery.ped, delivery.vehicle = nil, nil

    SetTimeout(60 * 1000, function()
        for _, entity in ipairs({ ped, vehicle }) do
            if entity and DoesEntityExist(entity) then
                DeleteEntity(entity)
            end
        end
    end)

    forget(delivery)
end

local function setPedState(ped, value)
    if ped and DoesEntityExist(ped) then
        Entity(ped).state:set('delivery', value, true)
    end
end

local function setSupplierState(delivery, state, extra)
    local value = {
        state = state,
        vehicle = delivery.vehicle and NetworkGetNetworkIdFromEntity(delivery.vehicle) or nil,
        vehicleNetId = delivery.vehicle and NetworkGetNetworkIdFromEntity(delivery.vehicle) or nil,
        deliveryPath = delivery.path and { from = v4(delivery.path.from), to = v4(delivery.path.to), zone = v3(delivery.path.zone) } or nil,
        remainingAmount = delivery.remaining,
    }

    for key, val in pairs(extra or {}) do
        value[key] = val
    end

    delivery.supplierState = state
    setPedState(delivery.ped, value)
end

m:OnNetCb('getDeliveryMenuData', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)

    if not crew then
        if player then
            player:Notify('Il faut faire partie d\'un crew pour commander des matériaux.')
        end
        return reply(nil)
    end

    local delivery = deliveries[crew.id]
    reply(delivery and menuData(delivery) or nil)
end)

m:OnNetCb('createDelivery', function(playerId, reply, request)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)

    if not crew or deliveries[crew.id] then
        return reply(nil)
    end

    if #(player:GetCoords() - COMPUTER_POS) > COMPUTER_DISTANCE then
        return reply(nil)
    end

    if type(request) ~= 'table' then
        return reply(nil)
    end

    local ordered, quota = weeklyOrdered(crew.id)
    local materials, hasOne = {}, false

    for itemName, amount in pairs(request) do
        local material = m.GetMaterial(itemName)
        amount = math.floor(tonumber(amount) or 0)

        if not material or amount < 0 then
            return reply(nil)
        end

        if amount > 0 then
            if (material.maxDelivery or 0) > 0 and amount > material.maxDelivery then
                player:Notify(('Stock insuffisant pour %s.'):format(material.name))
                return reply(nil)
            end

            if (material.maxPerWeek or 0) > 0 and (ordered[itemName] or 0) + amount > material.maxPerWeek then
                player:Notify(('Limite hebdomadaire atteinte pour %s.'):format(material.name))
                return reply(nil)
            end

            materials[itemName] = amount
            hasOne = true
        end
    end

    if not hasOne then
        return reply(nil)
    end

    if CFG.AllowedHoursToStartDelivery then
        local hour = tonumber(os.date('%H'))
        local range = CFG.AllowedHoursToStartDelivery
        local allowed = range.start <= range.stop and (hour >= range.start and hour < range.stop)
            or (range.start > range.stop and (hour >= range.start or hour < range.stop))

        if not allowed then
            player:Notify(('Les commandes ne sont possibles qu\'entre %dh et %dh.'):format(range.start, range.stop))
            return reply(nil)
        end
    end

    for itemName, amount in pairs(materials) do
        ordered[itemName] = (ordered[itemName] or 0) + amount
    end

    DB.Set('lab_quotas', crew.id, quota)

    local price = math.max(1, math.floor(m.CalculateDeliveryPrice(materials)))
    local now = os.time()

    local delivery = {
        id = DB.GenerateId(),
        crewId = crew.id,
        state = STATES.PREPARING,
        materials = materials,
        price = price,
        remaining = price,
        createdAt = now,
        readyAt = now + (CFG.PreparationTimeSecs or 3600),
    }

    deliveries[crew.id] = delivery
    save(delivery)

    reply(menuData(delivery))
end)

m:OnNet('cancelDelivery', function(playerId, deliveryId)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]

    if not delivery or delivery.id ~= deliveryId or delivery.state == STATES.IN_PROGRESS then
        return
    end

    local ordered, quota = weeklyOrdered(crew.id)
    for itemName, amount in pairs(delivery.materials) do
        ordered[itemName] = math.max(0, (ordered[itemName] or 0) - amount)
    end
    DB.Set('lab_quotas', crew.id, quota)

    forget(delivery)
    player:Notify('Commande annulée.')
end)

m:OnNetCb('launchDelivery', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]

    if not delivery or delivery.state == STATES.IN_PROGRESS then
        return reply(false)
    end

    if os.time() < delivery.readyAt then
        return reply(false)
    end

    local list = paths()
    if #list == 0 then
        player:Notify('Aucun point de livraison n\'est configuré.')
        return reply(false)
    end

    delivery.state = STATES.IN_PROGRESS
    delivery.path = pick(list)
    delivery.expireAt = os.time() + (CFG.AllowedTimeToRetrieveDeliverySecs or 7200)
    save(delivery)

    toCrew(crew.id, 'addDeliveryZone', v3(delivery.path.zone))
    reply(true)
end)

m:OnNet('startDelivery', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]

    if not delivery or delivery.state ~= STATES.IN_PROGRESS or delivery.ped or delivery.inventoryId or delivery.spawning then
        return
    end

    if #(player:GetCoords() - v3(delivery.path.zone)) > ZONE_RADIUS then
        return
    end

    delivery.spawning = true
    toCrew(crew.id, 'removeDeliveryZone')

    local from = v4(delivery.path.from)
    local vehicle = CreateVehicle(hashOf(pick(CFG.DeliveryVehicleModels or { 'rumpo' })), from.x, from.y, from.z, from.w, true, true)
    local ped = CreatePed(4, hashOf(pick(CFG.DeliveryPedModels or { `g_m_m_chicold_01` })), from.x + 2.0, from.y, from.z, from.w, true, true)

    local timeout = GetGameTimer() + 5000
    while (not DoesEntityExist(vehicle) or not DoesEntityExist(ped)) and GetGameTimer() < timeout do
        Wait(50)
    end

    delivery.spawning = nil

    if deliveries[crew.id] ~= delivery or not DoesEntityExist(vehicle) or not DoesEntityExist(ped) then
        for _, entity in ipairs({ vehicle, ped }) do
            if DoesEntityExist(entity) then
                DeleteEntity(entity)
            end
        end

        if deliveries[crew.id] ~= delivery then
            return
        end

        IO.Warn('laboratories: the supplier could not be spawned')
        toCrew(crew.id, 'addDeliveryZone', v3(delivery.path.zone))
        return
    end

    SetEntityDistanceCullingRadius(vehicle, 5000.0)
    SetEntityDistanceCullingRadius(ped, 5000.0)

    delivery.vehicle = vehicle
    delivery.ped = ped

    setSupplierState(delivery, 0)
    player:Notify('Le fournisseur arrive, restez dans la zone.')
end)

local function deliveryOfPed(pedNetId)
    local ped = NetworkGetEntityFromNetworkId(tonumber(pedNetId) or 0)

    for _, delivery in pairs(deliveries) do
        if delivery.ped and delivery.ped == ped then
            return delivery
        end
    end

    return nil
end

local function dropBox(delivery, offset)
    local inventory = inventoryMod()
    if not inventory then
        return
    end

    local inventoryId = ('lab_delivery_%s'):format(delivery.id)
    inventory.UnregisterInventory(inventoryId)
    inventory.CreateInventory(inventoryId, {
        name = 'Cargaison',
        maxWeight = 10000.0,
        persist = false,
    })

    for itemName, amount in pairs(delivery.materials) do
        inventory.AddItemToInventory(inventoryId, itemName, amount)
    end

    local vehicleCoords = GetEntityCoords(delivery.vehicle)
    local coords = offset and vector3(offset.x, offset.y, offset.z) or (vehicleCoords + vector3(0.0, -4.0, 0.0))

    if #(coords - vehicleCoords) > 15.0 then
        coords = vehicleCoords
    end

    delivery.inventoryId = inventoryId
    delivery.boxCoords = coords
    delivery.boxHeading = GetEntityHeading(delivery.vehicle)
    delivery.boxModel = pick(CFG.DeliveryBoxModels or { `hei_prop_carrier_cargo_04b` })

    toCrew(delivery.crewId, 'spawnDeliveryBox', coords, delivery.boxHeading, inventoryId, delivery.boxModel, false, delivery.crewId)
end

m:OnNet('nextDeliveryState', function(playerId, pedNetId, state, userData)
    local delivery = deliveryOfPed(pedNetId)
    state = tonumber(state)

    if not delivery or state ~= delivery.supplierState then
        return
    end

    if NetworkGetEntityOwner(delivery.ped) ~= playerId then
        return
    end

    if state == 0 then
        setSupplierState(delivery, 1)
    elseif state == 2 then
        setSupplierState(delivery, 3)
    elseif state == 4 then
        local offset = type(userData) == 'table' and type(userData.offset) == 'table' and userData.offset
        local ox, oy, oz = offset and tonumber(offset.x), offset and tonumber(offset.y), offset and tonumber(offset.z)
        dropBox(delivery, ox and oy and oz and vector3(ox, oy, oz) or nil)
        setSupplierState(delivery, 6)
    elseif state == 6 then
        setSupplierState(delivery, 7)

        local ped, vehicle = delivery.ped, delivery.vehicle
        delivery.ped, delivery.vehicle = nil, nil

        SetTimeout(60 * 1000, function()
            for _, entity in ipairs({ ped, vehicle }) do
                if entity and DoesEntityExist(entity) then
                    DeleteEntity(entity)
                end
            end
        end)
    end
end)

m:OnNet('payDelivery', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]

    if not delivery or not delivery.ped or delivery.supplierState ~= 3 or delivery.remaining <= 0 then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(delivery.ped)) > PAY_DISTANCE then
        return
    end

    local paid = 0

    for _, currency in ipairs({ 'black_cash', 'cash' }) do
        local due = delivery.remaining - paid
        local amount = math.min(due, player:GetCurrency(currency))

        if amount > 0 and player:RemoveCurrency(currency, amount, 'lab_delivery') then
            paid = paid + amount

            if CFG.PayWithOneCurrencyAtATime then
                break
            end
        end

        if paid >= delivery.remaining then
            break
        end
    end

    if paid <= 0 then
        player:Notify('Vous n\'avez pas d\'argent liquide sur vous.')
        return
    end

    delivery.remaining = delivery.remaining - paid
    save(delivery)

    if delivery.remaining > 0 then
        player:Notify(('Il reste $%s à payer.'):format(delivery.remaining))
        setSupplierState(delivery, 3)
    else
        setSupplierState(delivery, 4)
    end
end)

local function crateOf(player)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]

    if not delivery or not delivery.inventoryId or not delivery.boxCoords then
        return nil
    end

    if #(player:GetCoords() - delivery.boxCoords) > BOX_DISTANCE then
        return nil
    end

    return delivery
end

m:OnNet('openInventory', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local delivery = crateOf(player)
    local inventory = inventoryMod()

    if not delivery or not inventory then
        return
    end

    inventory.OpenInventoryFor(playerId, delivery.inventoryId)

    if not delivery.boxOpened then
        delivery.boxOpened = true
        toCrew(delivery.crewId, 'updateBoxOpenedState', delivery.inventoryId)
    end
end)

m:OnNet('getInventoryItem', function(playerId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local delivery = crateOf(player)
    local inventory = inventoryMod()

    if not delivery or not inventory then
        return
    end

    local ok, reason = inventory.TransferToCharacter(player, delivery.inventoryId, name, math.floor(tonumber(amount) or 0), uniqueId, toSlot, fromSlot)
    if not ok then
        if reason then
            player:Notify(reason)
        end
        return
    end

    local inv = inventory.GetInventory(delivery.inventoryId)
    if inv and #inv.items == 0 then
        finish(delivery, STATES.COMPLETED)
    end
end)

m:OnNet('closeInventory', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local crew = crewOf(player)
    local delivery = crew and deliveries[crew.id]
    local inventory = inventoryMod()

    if delivery and delivery.inventoryId and inventory then
        inventory.CloseInventoryFor(playerId, delivery.inventoryId)
    end
end)

CreateThread(function()
    while true do
        Wait(2000)

        local now = os.time()

        for _, delivery in pairs(deliveries) do
            if delivery.state == STATES.IN_PROGRESS then
                if delivery.expireAt and now >= delivery.expireAt then
                    toCrew(delivery.crewId, 'deliveryExpired')
                    deleteEntities(delivery)
                    finish(delivery, STATES.EXPIRED)
                elseif delivery.supplierState == 1 and delivery.vehicle and DoesEntityExist(delivery.vehicle) then
                    local to = v3(delivery.path.to)

                    if #(GetEntityCoords(delivery.vehicle) - to) <= ARRIVAL_DISTANCE then
                        setSupplierState(delivery, 2)
                    end
                elseif delivery.ped and not DoesEntityExist(delivery.ped) then
                    deleteEntities(delivery)
                    delivery.supplierState = nil
                    toCrew(delivery.crewId, 'addDeliveryZone', v3(delivery.path.zone))
                end
            elseif delivery.state == STATES.PREPARING and now >= delivery.readyAt then
                delivery.state = STATES.READY_TO_DELIVER
                save(delivery)
            end
        end
    end
end)

SEED.On('player:characterSelected', function(player)
    SetTimeout(3000, function()
        local crew = crewOf(player)
        local delivery = crew and deliveries[crew.id]

        if not delivery or delivery.state ~= STATES.IN_PROGRESS then
            return
        end

        if delivery.inventoryId and delivery.boxCoords then
            m:EmitClient('spawnDeliveryBox', player.source, delivery.boxCoords, delivery.boxHeading or 0.0, delivery.inventoryId, delivery.boxModel, delivery.boxOpened == true, delivery.crewId)
        elseif not delivery.ped then
            m:EmitClient('addDeliveryZone', player.source, v3(delivery.path.zone))
        end
    end)
end)

m:OnStart(function()
    for key, saved in pairs(DB.All(COLLECTION) or {}) do
        local crewId = type(saved) == 'table' and saved.crewId or key

        if type(saved) == 'table' and saved.materials and type(crewId) == 'string' then
            local state = saved.state
            if state == STATES.IN_PROGRESS then
                state = STATES.READY_TO_DELIVER
            end

            deliveries[crewId] = {
                id = saved.id or DB.GenerateId(),
                crewId = crewId,
                state = state,
                materials = saved.materials,
                price = saved.price or 0,
                remaining = saved.remaining or saved.price or 0,
                createdAt = saved.createdAt or os.time(),
                readyAt = saved.readyAt or os.time(),
            }
        end
    end

    IO.Debug('laboratories-gta5: server ready')
end)
