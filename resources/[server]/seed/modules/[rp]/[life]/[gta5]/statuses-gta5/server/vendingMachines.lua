--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')

local CFG = m:CFG()

local MACHINE_BUSY_MS <const> = 15000

local drinking = {}
local machineBusyUntil = {}

local function sodaPrice()
    local price = tonumber(CFG.VendingMachineSodaPrice) or 400
    local eco = Modules.Get('economy')

    if eco and eco.SA and eco.AT then
        return math.floor(eco.SA(price, eco.AT.LIFE_COSTS))
    end

    return math.floor(price)
end

m:OnNetCb('canUseVendingMachine', function(playerId, reply, paymentMethod, machineId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply(false)
    end

    if drinking[playerId] or machineId ~= nil and type(machineId) ~= 'number' and (type(machineId) ~= 'string' or #machineId > 64) then
        return reply(false)
    end

    local now = GetGameTimer()

    if machineId ~= nil and machineBusyUntil[machineId] and now < machineBusyUntil[machineId] then
        return reply(false, 'wait_before_doing_action_again')
    end

    local payment = Modules.Get('payment-gateway-gta5')
    local methods = payment and payment.Methods or {}
    local method = tonumber(paymentMethod) or methods.CASH or 1

    if method == methods.SOCIETY_ACCOUNT then
        method = methods.CASH or 1
    end

    local price = sodaPrice()
    local paid

    drinking[playerId] = { at = now, machineId = machineId, pending = true }

    if payment and payment.Charge then
        paid = payment.Charge(player, price, method, { reason = 'vending_machine', label = 'Distributeur' })
    else
        paid = player:RemoveCurrency('cash', price, 'vending_machine')
    end

    if not paid then
        drinking[playerId] = nil
        return reply(false, 'not_enough_money')
    end

    if not drinking[playerId] then
        return reply(false)
    end

    drinking[playerId].pending = nil

    if machineId ~= nil then
        machineBusyUntil[machineId] = now + MACHINE_BUSY_MS
    end

    reply(true)
end)

m:OnNet('doneUsingVendingMachine', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local usage = drinking[playerId]

    if not player or not usage or usage.pending then
        return
    end

    drinking[playerId] = nil

    if usage.machineId ~= nil then
        machineBusyUntil[usage.machineId] = nil
    end

    SEED.AddStatus(player, 'thirst', tonumber(CFG.VendingMachineSodaThirst) or 40)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local usage = drinking[playerId]

    if usage and usage.machineId ~= nil then
        machineBusyUntil[usage.machineId] = nil
    end

    drinking[playerId] = nil
end)
