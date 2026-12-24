--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('car-rental-gta5')
local CFG = m:CFG()

local RENTAL_REACH <const> = 15.0
local LEAVE_GRACE_MS <const> = 5 * 60 * 1000
local SPAWN_TIMEOUT_MS <const> = 5000

local rentals = {}
local busy = {}

local function rentalOf(id)
    local editor = Modules.Get('world-editor')

    for nodeId, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == 'car-rentals' and not record.disabled and tostring(record.id or nodeId) == tostring(id) then
            local v = record.values or {}
            local out = v.outCoords

            return {
                out = out and vector4(out.x + 0.0, out.y + 0.0, out.z + 0.0, (out.w or 0.0) + 0.0),
                vehicles = type(v.vehicles) == 'table' and v.vehicles or {}
            }
        end
    end

    local index = tonumber(tostring(id):match('^zone:(%d+)$'))
    local zone = index and CFG.Zones and CFG.Zones[index]

    if zone then
        return {
            out = vector4(zone.out.coords.x, zone.out.coords.y, zone.out.coords.z, zone.out.heading or 0.0),
            vehicles = zone.vehicles or {}
        }
    end

    return nil
end

local function removeRental(playerId)
    local entity = rentals[playerId]
    rentals[playerId] = nil

    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function plateFor(playerId)
    return ('LOC%05d'):format((playerId * 7919 + os.time()) % 100000)
end

m:OnNetCb('rent', function(playerId, reply, paymentMethod, rentalId, vehicleIndex)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local rental = rentalOf(rentalId)
    local entry = rental and rental.vehicles[tonumber(vehicleIndex) or -1]

    if not character or not rental or not rental.out or not entry or not entry.model then
        return reply('generic_error')
    end

    if busy[playerId] then
        return reply('generic_error')
    end

    local at = player:GetCoords()

    if not at or #(at - rental.out.xyz) > RENTAL_REACH + 30.0 then
        return reply('generic_error')
    end

    local eco = Modules.Get('economy')
    local price = math.floor((eco and eco.SA and eco.SA(tonumber(entry.price) or 0, eco.AT.LIFE_COSTS) or tonumber(entry.price) or 0) + 0.5)

    busy[playerId] = true

    local payment = Modules.Get('payment-gateway-gta5')

    if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'car_rental' })) then
        busy[playerId] = nil
        return reply('not_enough_money_for_operation')
    end

    removeRental(playerId)

    local hash = GetHashKey(entry.model)
    local entity = CreateVehicle(hash, rental.out.x, rental.out.y, rental.out.z, rental.out.w, true, true)
    local timeout = GetGameTimer() + SPAWN_TIMEOUT_MS

    while not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(entity) then
        busy[playerId] = nil

        if price > 0 then
            player:AddCurrency('cash', price, 'car_rental_refund')
        end

        return reply('generic_error')
    end

    SetVehicleNumberPlateText(entity, plateFor(playerId))

    local state = Entity(entity).state
    local tempKeys = {}

    if character.id then
        tempKeys[tostring(character.id)] = true
    end

    if character.identifier then
        tempKeys[tostring(character.identifier)] = true
    end

    state:set('tempKeys', tempKeys, true)
    state:set('locked', false, true)
    state:set('rentedBy', playerId, true)

    rentals[playerId] = entity
    busy[playerId] = nil

    reply(nil, NetworkGetNetworkIdFromEntity(entity), price)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local entity = rentals[playerId]

    busy[playerId] = nil

    if not entity then
        return
    end

    SetTimeout(LEAVE_GRACE_MS, function()
        if rentals[playerId] == entity then
            removeRental(playerId)
        end
    end)
end)

m:OnStop(function()
    for playerId in pairs(rentals) do
        removeRental(playerId)
    end
end)
