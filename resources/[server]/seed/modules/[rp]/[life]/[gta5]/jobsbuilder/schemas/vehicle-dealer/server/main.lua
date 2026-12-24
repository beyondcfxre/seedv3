--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local STOCK_COLLECTION <const> = 'vehicle_dealer_stock'
local FIXED_COLLECTION <const> = 'vehicle_dealer_fixed'
local SCHEMA <const> = 'vehicle-dealer'
local MAX_SALE_PERCENTAGE <const> = 200
local SALE_TIMEOUT <const> = 60

local function vehicleMod()
    return Modules.Get('vehicle')
end

local function societyMod()
    return Modules.Get('society')
end

local function eco()
    return Modules.Get('economy')
end

local function dealerMember(playerId, societyId)
    local player = SEED.GetPlayer(playerId)
    if not player or type(societyId) ~= 'string' then
        return nil
    end

    local entry, society = m.CheckJob(player, societyId, SCHEMA)
    if not entry or not society then
        return nil
    end

    return player, entry, society
end

local function canManageVehicles(player, societyId)
    return m.HasJobPermission(player, societyId, E.SGPermissions.MANAGE_VEHICLES)
end

local function factoryPrice(model)
    local vehicles = vehicleMod()
    local price = vehicles and vehicles.GetVehiclePrice and vehicles.GetVehiclePrice(model)

    if type(price) ~= 'number' or price <= 0 then
        return nil
    end

    local economy = eco()
    if economy and economy.SA and economy.AT then
        return math.ceil(economy.SA(price, economy.AT.MIXED))
    end

    return math.ceil(price)
end

local function categoryOf(model)
    local vehicles = vehicleMod()
    return vehicles and vehicles.GetVehicleCategory and vehicles.GetVehicleCategory(model)
end

local function categoriesOf(societyId)
    local values = m.GetJobNodeValues(societyId)
    local categories = values and values.categories

    if type(categories) == 'table' and #categories > 0 then
        return categories
    end

    local all = {}
    local vehicles = vehicleMod()

    for name in pairs(vehicles and vehicles.VehicleCategories or {}) do
        all[#all + 1] = name
    end

    return all
end

local function sellsCategory(societyId, category)
    for _, name in ipairs(categoriesOf(societyId)) do
        if name == category then
            return true
        end
    end

    return false
end

local function salePercentageOf(society)
    return tonumber(society and society.extra and society.extra.salePercentage) or 0
end

m:OnNetCb('vehicle-dealer:getAvailableCategories', function(playerId, reply, societyId)
    reply(categoriesOf(societyId))
end)

m:OnNetCb('vehicle-dealer:getSocietySalePercentage', function(playerId, reply, societyId)
    reply(salePercentageOf(societyMod().GetSociety(societyId)))
end)

m:OnNet('vehicle-dealer:setSalePercentage', function(playerId, societyId, percentage)
    local player, _, society = dealerMember(playerId, societyId)
    percentage = math.tointeger(tonumber(percentage))

    if not player or not percentage or percentage < 0 then
        return
    end

    if not m.HasJobPermission(player, societyId, E.SGPG.VEHICLE_DEALER.SET_SALE_PERCENTAGE, 'VEHICLE_DEALER') then
        return player:Notify(i18n('no_permission'))
    end

    percentage = math.min(percentage, MAX_SALE_PERCENTAGE)

    society.extra = type(society.extra) == 'table' and society.extra or {}
    society.extra.salePercentage = percentage
    societyMod().SaveSociety(society)

    for _, member in ipairs(societyMod().GetOnlineMembers(societyId) or {}) do
        local target = type(member) == 'table' and (member.source or member.playerId) or member
        if target then
            m:EmitClient('vehicle-dealer:updateSocietySalePercentage', target, societyId, percentage)
        end
    end

    player:Notify(('Marge de vente : %d %%'):format(percentage))
end)

local function stockOf(societyId)
    local doc = DB.Get(STOCK_COLLECTION, societyId)
    return doc and doc.models or {}
end

local function saveStock(societyId, models)
    DB.Set(STOCK_COLLECTION, societyId, { id = societyId, models = models })
end

m:OnNetCb('vehicle-dealer:getVehicleStock', function(playerId, reply, societyId)
    if not dealerMember(playerId, societyId) then
        return reply({})
    end

    local list = {}

    for model, amount in pairs(stockOf(societyId)) do
        if amount > 0 then
            list[#list + 1] = { model = model, amount = amount }
        end
    end

    table.sort(list, function(a, b)
        return a.model < b.model
    end)

    reply(list)
end)

m:OnNet('vehicle-dealer:buyVehicle', function(playerId, model, societyId)
    local player = dealerMember(playerId, societyId)

    if not player or type(model) ~= 'string' then
        return
    end

    if not canManageVehicles(player, societyId) then
        return player:Notify(i18n('no_permission'))
    end

    local category = categoryOf(model)
    local price = factoryPrice(model)

    if not price or not category or not sellsCategory(societyId, category) then
        return player:Notify('Ce véhicule n\'est pas disponible chez ce concessionnaire.')
    end

    if not societyMod().RemoveTreasury(societyId, price, 'vehicle_dealer_order') then
        return player:Notify('Trésorerie de l\'entreprise insuffisante.')
    end

    local models = stockOf(societyId)
    models[model] = (models[model] or 0) + 1
    saveStock(societyId, models)

    player:Notify(('Véhicule commandé : il est dans le stock (%s).'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(price, 'cash', true) or (price .. ' $')))
end)

local pendingSales = {}

m:OnNetCb('vehicle-dealer:getPlayerNameAndSocieties', function(playerId, reply, targetId)
    local target = SEED.GetPlayer(tonumber(targetId))
    local character = target and target:GetCharacter()

    if not character then
        return reply('?', {})
    end

    local jobs = {}

    for _, society in ipairs(character.societies or {}) do
        local id = type(society) == 'table' and (society.id or society.societyId)
        local full = id and societyMod().GetSociety(id)

        if full then
            jobs[#jobs + 1] = { id = full.id, name = full.name }
        end
    end

    reply(m.FullName(target), jobs)
end)

m:OnNet('vehicle-dealer:sellVehicle', function(playerId, societyId, model, buyerId, buyerSocietyId, price, color)
    local seller, _, society = dealerMember(playerId, societyId)
    buyerId = tonumber(buyerId)
    local buyer = buyerId and SEED.GetPlayer(buyerId)

    if not seller or type(model) ~= 'string' then
        return
    end

    if not buyer or not buyer:GetCharacterId() then
        return seller:Notify('Client introuvable.')
    end

    if m.Distance(playerId, buyerId) > 15.0 then
        return seller:Notify('Le client est trop loin.')
    end

    if (stockOf(societyId)[model] or 0) < 1 then
        return seller:Notify('Ce véhicule n\'est plus en stock.')
    end

    if pendingSales[buyerId] then
        return seller:Notify('Ce client a déjà une proposition en attente.')
    end

    local base = factoryPrice(model) or 0
    price = math.floor(tonumber(price) or math.ceil(base + base * salePercentageOf(society) / 100))

    if not (price >= 0 and price <= 2000000000) then
        return
    end

    if buyerSocietyId ~= nil and (type(buyerSocietyId) ~= 'string' or not societyMod().Can(buyer, buyerSocietyId, E.SGPermissions.MANAGE_TREASURY)) then
        return seller:Notify('Le client ne peut pas acheter pour cette entreprise.')
    end

    local buyerSociety = buyerSocietyId and societyMod().GetSociety(buyerSocietyId)

    pendingSales[buyerId] = {
        sellerId = playerId,
        societyId = societyId,
        model = model,
        price = price,
        color = tonumber(color) or 0,
        buyerSocietyId = buyerSociety and buyerSociety.id or nil,
        at = os.time(),
    }

    m:EmitClient('vehicle-dealer:askForSale', buyerId, model, price, buyerSociety and buyerSociety.name or nil)
    seller:Notify('Proposition envoyée au client.')
end)

m:OnNet('vehicle-dealer:denySale', function(playerId)
    local sale = pendingSales[playerId]
    pendingSales[playerId] = nil

    local seller = sale and SEED.GetPlayer(sale.sellerId)
    if seller then
        seller:Notify('Le client a refusé la vente.')
    end
end)

m:OnNet('vehicle-dealer:acceptSale', function(playerId)
    local sale = pendingSales[playerId]
    pendingSales[playerId] = nil

    local buyer = SEED.GetPlayer(playerId)
    local seller = sale and SEED.GetPlayer(sale.sellerId)

    if not sale or not buyer then
        return
    end

    if os.time() - sale.at > SALE_TIMEOUT then
        return buyer:Notify('La proposition a expiré.')
    end

    local models = stockOf(sale.societyId)
    if (models[sale.model] or 0) < 1 then
        return buyer:Notify('Ce véhicule n\'est plus en stock.')
    end

    if sale.buyerSocietyId then
        if not societyMod().RemoveTreasury(sale.buyerSocietyId, sale.price, 'vehicle_purchase') then
            return buyer:Notify('Trésorerie de votre entreprise insuffisante.')
        end
    else
        if not buyer:HasEnoughCurrency('cash', sale.price) then
            if seller then
                seller:Notify('Le client n\'a pas assez d\'argent.')
            end

            return buyer:Notify(i18n('not_enough_money'))
        end

        buyer:RemoveCurrency('cash', sale.price, 'vehicle_purchase')
    end

    local vehicles = vehicleMod()
    local vehicle = vehicles.GiveOwnedVehicle(buyer, sale.model, { color1 = sale.color, color2 = sale.color }, {
        purchaseOrigin = vehicles.OwnedVehiclePurchaseOrigin and vehicles.OwnedVehiclePurchaseOrigin.VEHICLE_DEALER or nil,
        price = sale.price,
        societyId = sale.buyerSocietyId,
    })

    if not vehicle then
        if sale.buyerSocietyId then
            societyMod().AddTreasury(sale.buyerSocietyId, sale.price, 'vehicle_purchase_refund')
        else
            buyer:AddCurrency('cash', sale.price, 'vehicle_purchase_refund')
        end

        return buyer:Notify(i18n('generic_error'))
    end

    models[sale.model] = models[sale.model] - 1
    if models[sale.model] <= 0 then
        models[sale.model] = nil
    end
    saveStock(sale.societyId, models)

    societyMod().AddTreasury(sale.societyId, sale.price, 'vehicle_sale')

    buyer:Notify(('Achat effectué : %s (%s). Il vous attend au garage.'):format(sale.model, vehicle.plate))

    if seller then
        seller:Notify('Vente conclue, l\'argent est dans la trésorerie.')
    end
end)

SEED.On('player:dropped', function(player)
    if player and player.source then
        pendingSales[player.source] = nil
    end
end)

local function publishFixed()
    local value = {}

    for id, fixed in pairs(DB.All(FIXED_COLLECTION) or {}) do
        local key = fixed.id or id
        value[key] = {
            model = fixed.model,
            coords = vector3(fixed.coords.x, fixed.coords.y, fixed.coords.z),
            heading = fixed.heading or 0.0,
            props = fixed.props or {},
            societyId = fixed.societyId,
        }
    end

    GlobalState.FixedVehicles = value
end

CreateThread(function()
    while not DB.IsReady() do
        Wait(500)
    end

    publishFixed()
end)

m:OnNet('vehicle-dealer:fixVehicle', function(playerId, netId)
    local entity = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return
    end

    local societyId = Entity(entity).state.societyId
    local player = dealerMember(playerId, societyId)

    if not player or not canManageVehicles(player, societyId) then
        return
    end

    if #(GetEntityCoords(entity) - m.PlayerCoords(playerId)) > 10.0 then
        return
    end

    local coords = GetEntityCoords(entity)
    local primary, secondary = GetVehicleColours(entity)
    local id = DB.GenerateId and DB.GenerateId() or tostring(os.time()) .. tostring(math.random(1000, 9999))

    DB.Set(FIXED_COLLECTION, id, {
        id = id,
        model = Entity(entity).state.model or GetEntityModel(entity),
        coords = { x = coords.x, y = coords.y, z = coords.z },
        heading = GetEntityHeading(entity),
        props = { plate = GetVehicleNumberPlateText(entity), color1 = primary, color2 = secondary },
        societyId = societyId,
    })

    DeleteEntity(entity)
    publishFixed()
    player:Notify('Véhicule exposé.')
end)

m:OnNet('vehicle-dealer:unfixVehicle', function(playerId, id)
    local fixed = type(id) == 'string' and DB.Get(FIXED_COLLECTION, id)
    if not fixed then
        return
    end

    local player = dealerMember(playerId, fixed.societyId)
    if not player or not canManageVehicles(player, fixed.societyId) then
        return
    end

    DB.Delete(FIXED_COLLECTION, id)
    publishFixed()
    player:Notify('Véhicule retiré de l\'exposition.')
end)

m:OnNet('vehicle-dealer:setTurntableVehicle', function(playerId, societyId, index, model)
    local player = dealerMember(playerId, societyId)
    index = math.tointeger(tonumber(index))

    if not player or not index or not canManageVehicles(player, societyId) then
        return
    end

    local values, record = m.GetJobNodeValues(societyId)
    local turntable = values and type(values.turntables) == 'table' and values.turntables[index]

    if not turntable then
        return
    end

    if model ~= nil and model ~= '' then
        if type(model) ~= 'string' or not sellsCategory(societyId, categoryOf(model)) then
            return player:Notify('Ce véhicule n\'est pas disponible chez ce concessionnaire.')
        end

        turntable.model = model
    else
        turntable.model = nil
    end

    local editor = Modules.Get('world-editor')
    record.version = (record.version or 1) + 1
    editor.Store.SaveNode(record)

    if editor.Sync and editor.Sync.Nodes then
        editor.Sync.Nodes({ record }, nil, player)
    end
end)
