--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('carwash-gta5')

if not m then
    return
end

local CFG = m:CFG()
local PRICE <const> = CFG.Price or 0
local ZONE_MATCH_DISTANCE <const> = 75.0
local WASH_COOLDOWN_MS <const> = 90 * 1000

local function zoneDistance(coords, zoneCoords)
    local x = (tonumber(zoneCoords.x) or 0.0) - coords.x
    local y = (tonumber(zoneCoords.y) or 0.0) - coords.y
    local z = (tonumber(zoneCoords.z) or 0.0) - coords.z

    return math.sqrt(x * x + y * y + z * z)
end

local function isNearAZone(player)
    local coords = player:GetCoords()

    for _, zone in ipairs(CFG.Zones or {}) do
        if zone.coords and zoneDistance(coords, zone.coords) <= ZONE_MATCH_DISTANCE then
            return true
        end
    end

    return false
end

local function getPlayerVehicle(player)
    local vehicle = player:GetVehicle()

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return nil
    end

    return vehicle
end

local function isDriver(player)
    local vehicle = getPlayerVehicle(player)

    if not vehicle then
        return false
    end

    if not GetPedInVehicleSeat then
        return true
    end

    return GetPedInVehicleSeat(vehicle, -1) == player:GetPed()
end

m:OnNetCb('pay', function(playerId, reply, paymentMethod, interactive)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply('generic_error')
    end

    local character = player:GetCharacter()
    if not character then
        return reply('generic_error')
    end

    if not isDriver(player) then
        return reply('generic_error')
    end

    if not isNearAZone(player) then
        return reply('generic_error')
    end

    local lastPaidAt = player:GetSession('carwashPaidAt') or 0
    if GetGameTimer() - lastPaidAt < WASH_COOLDOWN_MS then
        return reply('vehicle_is_being_washed')
    end

    local economy = Modules.Get('economy')
    local price = PRICE

    if economy and economy.SA and economy.AT then
        price = economy.SA(PRICE, economy.AT.LIFE_COSTS)
    end

    price = math.max(0, math.floor(price + 0.5))

    local payment = Modules.Get('payment-gateway-gta5')
    local paid, paymentError

    if payment and payment.Charge then
        paid, paymentError = payment.Charge(player, price, paymentMethod, {
            reason = 'carwash',
        })
    else
        paid = player:RemoveCurrency('cash', price, 'carwash')
    end

    if not paid then
        return reply(paymentError or 'billing_error_not_enough_money')
    end

    player:SetSession('carwashPaidAt', GetGameTimer())
    player:SetSession('carwashInteractive', interactive == true)

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('carwash.paid', '${actor} a payé le lavage (${amount})', {
            actor = player,
            amount = price,
        })
    end

    reply(nil)
end)

m:OnNet('interactiveCarwashDone', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if not player:GetSession('carwashInteractive') then
        return
    end

    player:ClearSession('carwashInteractive')
    player:SetSession('carwashPaidAt', GetGameTimer())
end)

IO.Debug('carwash-gta5: server ready')
