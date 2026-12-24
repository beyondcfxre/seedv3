--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cayo-perico')

local CFG = m:CFG()

local ERR_GENERIC <const> = 0x1
local ERR_MONEY <const> = 0x2
local OFFICE_REACH <const> = 10.0
local MAX_EXCHANGE <const> = 10000000

local lastAction = {}

local function getNode(nodeType, id)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode and editor.GetNode(id)

    if node and not node.nodeDisabled and (node.nodeType == nil or node.nodeType == nodeType) then
        return node
    end

    return nil
end

local function npcCoords(node)
    local npc = node.npc

    if type(npc) == 'string' then
        local editor = Modules.Get('world-editor')
        npc = editor and editor.GetNode and editor.GetNode(npc)
    end

    local c = type(npc) == 'table' and npc.coords

    return c and c.x and vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0) or nil
end

local function isNear(playerId, node)
    local coords = npcCoords(node)
    local ped = GetPlayerPed(playerId)

    return not coords or (ped ~= 0 and #(GetEntityCoords(ped) - coords) <= OFFICE_REACH)
end

local function throttled(playerId)
    local nowMs = GetGameTimer()

    if nowMs - (lastAction[playerId] or -1e9) < 1000 then
        return true
    end

    lastAction[playerId] = nowMs
    return false
end

m:OnNet('exchange', function(playerId, officeId, exchangeIdx, amount)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('currency-exchanges', officeId)
    local exchange = node and type(node.exchanges) == 'table' and node.exchanges[tonumber(exchangeIdx) or -1]

    amount = math.floor(tonumber(amount) or 0)

    if not exchange or amount <= 0 or amount > MAX_EXCHANGE or throttled(playerId) then
        return
    end

    if not isNear(playerId, node) then
        return player:Notify(i18n('too_far'))
    end

    local currencies = GlobalCFG and GlobalCFG.Currencies or {}

    if not currencies[exchange.from] or not currencies[exchange.to] or exchange.from == exchange.to then
        return player:Notify(i18n('generic_error'))
    end

    local converted = math.floor(amount * (1 - (CFG.TaxPercentage or 0)) * m.ExchangeRate(exchange.from, exchange.to))

    if converted <= 0 then
        return player:Notify(i18n('cayo_invalid_amount'))
    end

    if not player:RemoveCurrency(exchange.from, amount, 'cayo_exchange') then
        return player:Notify(i18n('not_enough_money'))
    end

    player:AddCurrency(exchange.to, converted, 'cayo_exchange')
    player:Notify(('%s → %s'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(amount, exchange.from, true) or amount,
        SEED.LocalizeCurrency and SEED.LocalizeCurrency(converted, exchange.to, true) or converted))
end)

m:OnNetCb('tryToTravel', function(playerId, reply, flightId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('flights', flightId)

    if not node or throttled(playerId) then
        return reply(ERR_GENERIC)
    end

    if not isNear(playerId, node) then
        return reply(ERR_GENERIC)
    end

    local eco = Modules.Get('economy')
    local price = math.floor(tonumber(node.price) or 0)

    if eco and eco.SA then
        price = math.floor(eco.SA(price, eco.AT.LIFE_COSTS))
    end

    local payment = Modules.Get('payment-gateway-gta5')

    if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'flight' })) then
        return reply(ERR_MONEY)
    end

    reply(nil)
end)

AddEventHandler('playerDropped', function()
    lastAction[source] = nil
end)
