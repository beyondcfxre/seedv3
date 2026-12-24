--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local CASHIER_REACH <const> = 4.0
local MAX_CHIPS_OPERATION <const> = 1000000

local function chipPrice()
    local eco = Modules.Get('economy')
    return eco and eco.SA and eco.SA(CFG.CasinoChipPrice or 50, eco.AT.MIXED, true) or (CFG.CasinoChipPrice or 50)
end

local function nearCashier(player, casinoId)
    local casino = m.GetCasinoValues(casinoId)
    local coords = casino and m.ToVec3(casino.chipsPedCoords)

    return coords ~= nil and m.IsNear(player, coords, CASHIER_REACH)
end

local busy = {}

m:OnNetCb('buyChips', function(playerId, reply, casinoId, paymentMethod, amount)
    local player = SEED.GetPlayer(playerId)
    amount = math.tointeger(tonumber(amount))

    if not player or not amount or amount < 1 or amount > MAX_CHIPS_OPERATION or busy[playerId] then
        return reply(m.ERR.GENERIC)
    end

    if not nearCashier(player, casinoId) then
        return reply(m.ERR.GENERIC)
    end

    local price = math.ceil(chipPrice() * amount)
    local payment = Modules.Get('payment-gateway-gta5')

    busy[playerId] = true

    if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'casino_chips' })) then
        busy[playerId] = nil
        return reply(m.ERR.MONEY)
    end

    m.GiveChips(player, amount, 'casino_buy')
    busy[playerId] = nil

    reply(nil)
end)

local function trade(player, amount)
    if amount < 1 or not m.TakeChips(player, amount, 'casino_trade') then
        return false
    end

    player:AddCurrency('cash', math.floor(chipPrice() * amount), 'casino_trade')

    return true
end

m:OnNetCb('tradeChips', function(playerId, reply, casinoId, amount)
    local player = SEED.GetPlayer(playerId)
    amount = math.tointeger(tonumber(amount))

    if not player or not amount or amount < 1 or amount > MAX_CHIPS_OPERATION or not nearCashier(player, casinoId) then
        return reply(m.ERR.GENERIC)
    end

    if m.PlayerSeats[playerId] then
        return reply(m.ERR.GENERIC)
    end

    reply(trade(player, amount) and nil or m.ERR.CHIPS)
end)

m:OnNetCb('tradeAllChips', function(playerId, reply, casinoId)
    local player = SEED.GetPlayer(playerId)

    if not player or not nearCashier(player, casinoId) or m.PlayerSeats[playerId] then
        return reply(m.ERR.GENERIC)
    end

    local amount = m.GetChips(player)

    if amount < 1 then
        return reply(m.ERR.CHIPS)
    end

    if not trade(player, amount) then
        return reply(m.ERR.CHIPS)
    end

    reply(nil, amount)
end)

AddEventHandler('playerDropped', function()
    busy[source] = nil
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(4000)

        local count = 0

        for _ in pairs(m.GetEditorRecords('casinos')) do
            count = count + 1
        end

        IO.Debug(('casino-gta5: %d casino(s) in the world editor'):format(count))
    end)
end)
