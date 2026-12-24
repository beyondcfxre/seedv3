--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-finder-gta5')
local CFG = m:CFG()
local STATES = m.VEHICLE_STATES

local ARRIVAL_RANGE <const> = 15.0
local DELIVERY_TIMEOUT_MS <const> = 6 * 60 * 1000
local DRIVER_CLEANUP_MS <const> = 20 * 1000

local deliveries = {}

local function vehicles()
    return Modules.Get('vehicle')
end

local function garages()
    return Modules.Get('garages-gta5')
end

local function stateOf(vehicle)
    local g = garages()
    local state = g and g.GetOwnedVehicleState and g.GetOwnedVehicleState(vehicle)

    if state == 'available' then
        return STATES.GARAGE
    elseif state == 'used' then
        return STATES.OUT
    elseif state == 'impound' then
        return STATES.IMPOUND
    end

    return STATES.UNKNOWN
end

local function closestGarage(coords)
    local editor = Modules.Get('world-editor')
    local g = garages()
    local best, bestCenter, bestDistance

    for _, node in ipairs(editor and editor.GetNodesOfType and editor.GetNodesOfType('garages') or {}) do
        local center = not node.nodeDisabled and (node.type == nil or node.type == 1) and g and g.GetGarageCenter(node)

        if center then
            local distance = #(center - coords)

            if not bestDistance or distance < bestDistance then
                best, bestCenter, bestDistance = node, center, distance
            end
        end
    end

    return best, bestCenter, bestDistance
end

local function modelPrice(vehicle)
    local price = tonumber(vehicle.price) or 0
    local repo = vehicles().Repository

    if price <= 0 and repo.GetFactoryPrice then
        price = tonumber(repo.GetFactoryPrice(vehicle.model)) or 0
    end

    return price
end

local function scaled(amount)
    local eco = Modules.Get('economy')
    return math.floor(eco and eco.SA and eco.SA(amount, eco.AT.LIFE_COSTS) or amount)
end

local function deliveryFee(vehicle, coords)
    local _, _, distance = closestGarage(coords)
    local km = (distance or 1000.0) / 1000.0

    return scaled(CFG.DeliveryBasePrice + CFG.DeliveryPricePerKm * km + modelPrice(vehicle) * CFG.DeliveryModelPricePercent)
end

local function repairFee(vehicle)
    local g = garages()

    if g and g.NeedsGarageRepair and g.NeedsGarageRepair(vehicle) then
        return scaled(Modules.Get('garages-gta5'):CFG().AutoRepairPrice or 5000)
    end

    return nil
end

local function ownVehicle(player, vehicleId)
    local vehicle = player and vehicles().Repository.Get(vehicleId)

    if vehicle and vehicle:IsOwnedByCharacter(player:GetCharacterId()) then
        return vehicle
    end

    return nil
end

m:OnNetCb('getVehicles', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local coords = player and GetEntityCoords(GetPlayerPed(playerId))

    if not player or not player:GetCharacterId() then
        return reply({ vehicles = {} })
    end

    local list = {}
    local pending = deliveries[playerId]

    for _, vehicle in ipairs(vehicles().Repository.ListByCharacter(player:GetCharacterId()) or {}) do
        local hidden = vehicle.extra and (vehicle.extra.propertyId or vehicle.extra.marketListing)

        if not hidden then
            local state = stateOf(vehicle)
            local garage = state == STATES.GARAGE and coords and closestGarage(coords)

            list[#list + 1] = {
                id = vehicle.id,
                model = vehicle.model,
                name = vehicle.name,
                plate = vehicle.plate,
                state = state,
                locationLabel = garage and (garage.label or garage.name) or nil,
                canLocate = state == STATES.GARAGE or state == STATES.OUT,
                canDeliver = state == STATES.GARAGE and not pending,
                deliveryFee = state == STATES.GARAGE and coords and deliveryFee(vehicle, coords) or nil,
                repairFee = state == STATES.GARAGE and repairFee(vehicle) or nil
            }
        end
    end

    reply({ vehicles = list, pendingVehicleId = pending and pending.vehicleId or nil })
end)

m:OnNetCb('locate', function(playerId, reply, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = ownVehicle(player, vehicleId)

    if not vehicle then
        return reply({ error = 'unknown_vehicle' })
    end

    local state = stateOf(vehicle)

    if state == STATES.OUT then
        local netId = vehicles().ActiveVehiclesByDoc[vehicle.id]
        local entity = netId and vehicles().GetEntityFromNetId(netId)

        if entity then
            local c = GetEntityCoords(entity)
            return reply({ coords = { x = c.x, y = c.y, z = c.z }, state = state })
        end
    elseif state == STATES.GARAGE then
        local garage, center = closestGarage(GetEntityCoords(GetPlayerPed(playerId)))

        if center then
            return reply({ coords = { x = center.x, y = center.y, z = center.z }, state = state, label = garage.label or garage.name })
        end
    end

    reply({ error = 'not_locatable' })
end)

local function charge(player, amount)
    local payment = Modules.Get('payment-gateway-gta5')

    if amount <= 0 then
        return true
    end

    if not payment then
        return false
    end

    return payment.Charge(player, amount, 1, { reason = 'vehicle_delivery' }) or payment.Charge(player, amount, 2, { reason = 'vehicle_delivery' })
end

local function endDelivery(playerId, arrived)
    local delivery = deliveries[playerId]
    deliveries[playerId] = nil

    if not delivery then
        return
    end

    if DoesEntityExist(delivery.driver) then
        Entity(delivery.driver).state:set('vehicleFinderDelivery', { vehicleNetId = NetworkGetNetworkIdFromEntity(delivery.vehicle) }, true)

        SetTimeout(DRIVER_CLEANUP_MS, function()
            if DoesEntityExist(delivery.driver) then
                DeleteEntity(delivery.driver)
            end
        end)
    end

    if GetPlayerName(playerId) then
        m:EmitClient('deliveryEnded', playerId, arrived)
    end
end

local starting = {}

local function startDelivery(playerId, reply, vehicleId, approach, approachHeading, drop)
    local player = SEED.GetPlayer(playerId)
    local vehicle = ownVehicle(player, vehicleId)
    local g = garages()

    if not vehicle then
        return reply({ error = 'unknown_vehicle' })
    end

    if deliveries[playerId] then
        return reply({ error = 'already_pending' })
    end

    if type(approach) ~= 'vector3' or type(drop) ~= 'vector3' then
        return reply({ error = 'no_drop_point' })
    end

    local ped = GetPlayerPed(playerId)
    local coords = GetEntityCoords(ped)

    if not (#(drop - coords) <= 60.0 and #(approach - coords) <= CFG.DeliveryMaxDistance + 150.0) then
        return reply({ error = 'no_drop_point' })
    end

    if stateOf(vehicle) ~= STATES.GARAGE then
        return reply({ error = stateOf(vehicle) == STATES.IMPOUND and 'not_locatable' or 'not_stored' })
    end

    if not g or not g.SpawnOwnedVehicle then
        return reply({ error = 'not_locatable' })
    end

    local repair = repairFee(vehicle) or 0

    if not charge(player, deliveryFee(vehicle, coords) + repair) then
        return reply({ error = 'not_enough_money' })
    end

    if repair > 0 then
        vehicle.props = vehicle.props or {}
        vehicle.props.engineHealth = 1000.0
        vehicle.props.bodyHealth = 1000.0
    end

    local netId = g.SpawnOwnedVehicle(player, vehicle, vector4(approach.x, approach.y, approach.z + 0.5, tonumber(approachHeading) or 0.0))
    local entity = netId and NetworkGetEntityFromNetworkId(netId) or 0

    if entity == 0 then
        return reply({ error = 'not_locatable' })
    end

    local driver = CreatePedInsideVehicle(entity, 26, joaat(CFG.DeliveryDriverModel), -1, true, true)
    local deadline = GetGameTimer() + 3000

    while not DoesEntityExist(driver) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not DoesEntityExist(driver) then
        return reply({ error = 'not_locatable' })
    end

    SetEntityRoutingBucket(driver, GetPlayerRoutingBucket(playerId))
    Entity(driver).state:set('vehicleFinderDelivery', { vehicleNetId = netId, destination = { x = drop.x, y = drop.y, z = drop.z } }, true)

    local delivery = { vehicleId = vehicle.id, driver = driver, vehicle = entity, drop = drop, startedAt = GetGameTimer() }
    deliveries[playerId] = delivery

    m:Thread(function()
        while deliveries[playerId] == delivery do
            Wait(1000)

            if not GetPlayerName(playerId) or not DoesEntityExist(entity) or not DoesEntityExist(driver) or GetEntityHealth(driver) <= 0 then
                endDelivery(playerId, false)
            elseif #(GetEntityCoords(entity) - drop) <= ARRIVAL_RANGE then
                endDelivery(playerId, true)
            elseif GetGameTimer() - delivery.startedAt > DELIVERY_TIMEOUT_MS then
                endDelivery(playerId, false)
            end
        end
    end)

    reply({ vehicleNetId = netId })
end

m:OnNetCb('requestDelivery', function(playerId, reply, ...)
    if starting[playerId] then
        return reply({ error = 'already_pending' })
    end

    starting[playerId] = true

    local ok, err = pcall(startDelivery, playerId, reply, ...)

    starting[playerId] = nil

    if not ok then
        error(err, 0)
    end
end)

AddEventHandler('playerDropped', function()
    starting[source] = nil
    endDelivery(source, false)
end)
