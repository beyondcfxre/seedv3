--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')

local LISTINGS <const> = 'vehicle_market_listings'
local DAY_SECONDS <const> = 24 * 60 * 60
local MAX_DAMAGE_RATIO <const> = 0.35

local markets = {}

local listings = {}

local function vehicleMod()
    return Modules.Get('vehicle')
end

local function netEventMod()
    return Modules.Get('net-event')
end

local function toVec3(v)
    if type(v) == 'vector3' then
        return v
    end

    if type(v) == 'vector4' then
        return v.xyz
    end

    if type(v) == 'table' and v.x then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

local function toVec4(v)
    if type(v) == 'vector4' then
        return v
    end

    if type(v) == 'table' and v.x then
        return vector4(v.x + 0.0, v.y + 0.0, v.z + 0.0, (v.w or 0.0) + 0.0)
    end

    return nil
end

local function publicListing(listing)
    return {
        slot = listing.slot,
        model = listing.model,
        props = listing.props,
        name = listing.name,
        price = listing.price,
        phoneNumber = listing.phoneNumber
    }
end

local function listingsOf(marketId)
    local list = {}

    for _, listing in pairs(listings) do
        if listing.marketId == marketId then
            list[#list + 1] = publicListing(listing)
        end
    end

    return list
end

local function marketData(market)
    return {
        parkingZone = market.parkingZone,
        slots = market.slots,
        pricePerDay = market.pricePerDay,
        maxDays = market.maxDays,
        maxPrice = market.maxPrice,
        listings = listingsOf(market.id)
    }
end

local function refreshData(market)
    market.netEvent.data = marketData(market)
end

local function loadMarkets()
    local editor = Modules.Get('world-editor')
    local ne = netEventMod()

    if not editor or not ne then
        return
    end

    for nodeId, record in pairs(editor.Store and editor.Store.nodes or {}) do
        local v = record.values

        if record.nodeType == 'vehicle-markets' and not record.disabled and type(v) == 'table' then
            local id = tostring(record.id or nodeId)
            local coords = toVec3(v.coords)
            local slots = {}

            for i, slot in ipairs(type(v.slots) == 'table' and v.slots or {}) do
                slots[i] = toVec4(slot)
            end

            if coords and #slots > 0 and not markets[id] then
                local zone = {}

                for i, point in ipairs(type(v.parkingZone) == 'table' and v.parkingZone or {}) do
                    zone[i] = toVec3(point)
                end

                local market = {
                    id = id,
                    type = tonumber(v.type) or m.MARKET_TYPES.CAR,
                    coords = coords,
                    parkingZone = zone,
                    slots = slots,
                    loadRadius = tonumber(v.loadRadius) or 120.0,
                    pricePerDay = tonumber(v.pricePerDay) or 500,
                    maxDays = math.max(1, math.floor(tonumber(v.maxDays) or 7)),
                    maxPrice = tonumber(v.maxPrice) or 5000000
                }

                market.netEvent = ne.NetEvent(m.GetMarketNetEventId(id, market.type), coords, 0, {}, market.loadRadius)
                markets[id] = market
                refreshData(market)
                market.netEvent:Replicate()
            end
        end
    end
end

local function freeSlot(market)
    local used = {}

    for _, listing in pairs(listings) do
        if listing.marketId == market.id then
            used[listing.slot] = true
        end
    end

    for i = 1, #market.slots do
        if not used[i] then
            return i
        end
    end

    return nil
end

local function removeListing(vehicleId, notify)
    local listing = listings[vehicleId]

    if not listing then
        return false
    end

    listings[vehicleId] = nil
    DB.Delete(LISTINGS, vehicleId)

    local vm = vehicleMod()
    local vehicle = vm and vm.Repository.Get(vehicleId)

    if vehicle and vehicle.extra then
        vehicle.extra.marketListing = nil
        vehicle.stored = true
        vm.Repository.Save(vehicle)
    end

    local market = markets[listing.marketId]

    if market then
        refreshData(market)
        market.netEvent:SendEvent('vehicle-market:listingRemoved', market.id, listing.slot)
    end

    if notify then
        local owner = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(listing.sellerCharacterId)

        if owner then
            owner:Notify(notify)
        end
    end

    return true
end

local function ownedVehicleOfEntity(netId)
    local vm = vehicleMod()
    local entity = vm and vm.GetEntityFromNetId(tonumber(netId) or 0)

    if not entity then
        return nil
    end

    local vehicleId = vm.ActiveVehicles and vm.ActiveVehicles[tonumber(netId)] or Entity(entity).state.identifier

    return vm.Repository.Get(vehicleId), entity
end

local function phoneNumberOf(player)
    local phone = Modules.Get('phone-gta5')
    return phone and phone.GetEquippedNumber and phone.GetEquippedNumber(player.source) or nil
end

local function checkListable(player, market, netId)
    local E = m.ERRORS

    if not market then
        return E.UNKNOWN
    end

    local vehicle, entity = ownedVehicleOfEntity(netId)

    if not vehicle or not entity then
        return E.NOT_OWNED
    end

    if GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(player.source) then
        return E.NOT_DRIVING
    end

    if listings[vehicle.id] then
        return E.NOT_OWNED
    end

    if vehicle.ownerSocietyId then
        return E.SOCIETY_VEHICLE
    end

    if not vehicle:IsOwnedByCharacter(player:GetCharacterId()) then
        return E.NOT_OWNED
    end

    local vm = vehicleMod()

    if vm.OwnedVehiclePurchaseOrigin and vehicle.purchaseOrigin == vm.OwnedVehiclePurchaseOrigin.IG_SHOP then
        return E.SHOP_VEHICLE
    end

    local isBoat = GetVehicleType(entity) == 'boat'

    if isBoat and market.type ~= m.MARKET_TYPES.BOAT then
        return E.BOAT_IN_CAR_MARKET
    elseif not isBoat and market.type == m.MARKET_TYPES.BOAT then
        return E.CAR_IN_BOAT_MARKET
    end

    if #(GetEntityCoords(entity) - market.coords) > market.loadRadius then
        return E.TOO_FAR
    end

    if GetVehicleBodyHealth(entity) < 1000.0 * (1.0 - MAX_DAMAGE_RATIO) or GetVehicleEngineHealth(entity) < 1000.0 * (1.0 - MAX_DAMAGE_RATIO) then
        return E.DAMAGED
    end

    if not freeSlot(market) then
        return E.NO_SLOT
    end

    if not phoneNumberOf(player) then
        return E.NO_PHONE
    end

    return nil, vehicle, entity
end

m:OnNetCb('canList', function(playerId, reply, marketId, netId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(m.ERRORS.UNKNOWN)
    end

    local err, vehicle = checkListable(player, markets[marketId], netId)

    if err then
        return reply(err)
    end

    reply(nil, { model = vehicle.model, name = vehicle.name })
end)

local busy = {}

m:OnNetCb('putVehicle', function(playerId, reply, marketId, netId, price, days, paymentMethod, damagesProps)
    local player = SEED.GetPlayer(playerId)
    local market = markets[marketId]

    if not player or not market or busy[playerId] then
        return reply(m.ERRORS.UNKNOWN)
    end

    price, days = tonumber(price), tonumber(days)

    if not m.IsValidPrice(market, price) then
        return reply(m.ERRORS.INVALID_PRICE)
    end

    if not m.IsValidDuration(market, days) then
        return reply(m.ERRORS.INVALID_DURATION)
    end

    local err, vehicle, entity = checkListable(player, market, netId)

    if err then
        return reply(err)
    end

    busy[playerId] = true

    local cost = m.GetListingCost(market, days)
    local payment = Modules.Get('payment-gateway-gta5')

    if cost > 0 and not (payment and payment.Charge(player, cost, tonumber(paymentMethod) or 1, { reason = 'vehicle_market' })) then
        busy[playerId] = nil
        return reply(m.ERRORS.NOT_ENOUGH_MONEY)
    end

    local slot = freeSlot(market)
    local props = vehicle.props or {}

    if type(damagesProps) == 'table' then
        props = table.clone and table.clone(props) or props
        props.damages = damagesProps
    end

    local listing = {
        vehicleId = vehicle.id,
        marketId = market.id,
        slot = slot,
        model = vehicle.model,
        props = props,
        name = vehicle.name,
        price = math.floor(price),
        phoneNumber = phoneNumberOf(player),
        sellerCharacterId = player:GetCharacterId(),
        expiresAt = os.time() + days * DAY_SECONDS
    }

    listings[vehicle.id] = listing
    DB.Set(LISTINGS, vehicle.id, listing)

    vehicle.extra = vehicle.extra or {}
    vehicle.extra.marketListing = market.id

    SetTimeout(2500, function()
        local vm = vehicleMod()
        local ok = pcall(vm.DeleteSpawnedVehicle, vehicle.id)

        if not ok and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end

        vehicle.stored = true
        vm.Repository.Save(vehicle)
    end)

    refreshData(market)
    market.netEvent:SendEvent('vehicle-market:listingAdded', market.id, publicListing(listing))

    busy[playerId] = nil
    reply(nil)
end)

m:OnNetCb('takeBackVehicle', function(playerId, reply, marketId, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local listing = listings[vehicleId]

    if not player or not listing or listing.marketId ~= marketId then
        return reply(m.ERRORS.UNKNOWN)
    end

    if listing.sellerCharacterId ~= player:GetCharacterId() then
        return reply(m.ERRORS.NOT_OWNED)
    end

    removeListing(vehicleId)
    player:Notify('Votre véhicule a été retiré de la vente : il vous attend au garage.')

    reply(nil)
end)

m:OnNetCb('staffRemoveListing', function(playerId, reply, marketId, slot)
    local player = SEED.GetPlayer(playerId)

    if not player or not (player:IsOwner() or player:HasPermission('delete_characters_vehicles')) then
        return reply(m.ERRORS.NO_PERMISSION)
    end

    for vehicleId, listing in pairs(listings) do
        if listing.marketId == marketId and listing.slot == tonumber(slot) then
            removeListing(vehicleId, 'Votre annonce de véhicule a été retirée par le staff : le véhicule est au garage.')
            return reply(nil)
        end
    end

    reply(m.ERRORS.UNKNOWN)
end)

SEED.On('vehicle:sold', function(vehicle)
    if vehicle and listings[vehicle.id] then
        removeListing(vehicle.id)
    end
end)

AddEventHandler('playerDropped', function()
    busy[source] = nil
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(5000)

        for vehicleId, listing in pairs(DB.All(LISTINGS) or {}) do
            if type(listing) == 'table' and listing.marketId then
                listings[tostring(vehicleId)] = listing
            end
        end

        loadMarkets()

        local count = 0

        for _ in pairs(markets) do
            count = count + 1
        end

        IO.Debug(('vehicle-market-gta5: %d market(s), listings loaded'):format(count))

        while true do
            local now = os.time()
            local vm = vehicleMod()

            for vehicleId, listing in pairs(listings) do
                local vehicle = vm and vm.Repository.Get(vehicleId)

                if not vehicle or not vehicle:IsOwnedByCharacter(listing.sellerCharacterId) then
                    removeListing(vehicleId)
                elseif listing.expiresAt and listing.expiresAt <= now then
                    removeListing(vehicleId, 'Votre annonce de véhicule a expiré : le véhicule est au garage.')
                elseif not markets[listing.marketId] then
                    removeListing(vehicleId)
                end
            end

            Wait(60000)
        end
    end)
end)

m:OnStop(function()
    for _, market in pairs(markets) do
        market.netEvent:Destroy()
    end
end)
