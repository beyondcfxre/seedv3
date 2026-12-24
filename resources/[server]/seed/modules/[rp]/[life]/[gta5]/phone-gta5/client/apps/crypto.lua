--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local crypto <const> = m:CFG().Crypto
if not (crypto and crypto.Enabled) then return end

local coins = {}
local busy = false

local function find(id)
    for _, coin in ipairs(coins) do
        if coin.id == id then
            return coin
        end
    end
end

function m.impl.FetchCryptoCoins()
    m.TriggerCallback('crypto:get', function(map)
        if type(map) ~= 'table' then
            return
        end

        coins = {}
        for _, coin in pairs(map) do
            coins[#coins + 1] = coin
        end

        m.UI.Send('crypto:updateCoins', coins)
    end)
end

local function spend(coinId, amount)
    local coin = find(coinId)

    if coin and coin.owned and coin.invested then
        coin.invested = coin.invested - amount * coin.current_price
        coin.owned = coin.owned - amount
    end
end

local trades <const> = {
    buy = function(data)
        local result = m.AwaitCallback('crypto:buy', data.coin, data.amount)
        local coin = type(result) == 'table' and result.success and find(data.coin)
        local dollars = tonumber(data.amount)

        if coin and dollars then
            coin.owned = (coin.owned or 0) + dollars / coin.current_price
            coin.invested = (coin.invested or 0) + dollars
        end

        return result
    end,
    sell = function(data)
        local result = m.AwaitCallback('crypto:sell', data.coin, data.amount)

        if type(result) == 'table' and result.success and tonumber(data.amount) then
            spend(data.coin, tonumber(data.amount))
        end

        return result
    end,
    transfer = function(data)
        local result = m.AwaitCallback('crypto:transfer', data.coin, data.amount, data.number)

        if type(result) == 'table' and result.success and tonumber(data.amount) then
            spend(data.coin, tonumber(data.amount))
        end

        return result
    end,
}

m.UI.On('Crypto', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action
    local trade = trades[action]

    if trade then
        if busy then
            return cb({ success = false, msg = 'BUSY' })
        end

        busy = true
        local result = trade(data)
        busy = false

        return cb(result or { success = false, msg = 'ERROR' })
    end

    if action == 'get' then
        m:EmitServer('phone:crypto:fetchCoins')
        return cb(coins)
    elseif action == 'openedApp' or action == 'closedApp' then
        m:EmitServer('phone:crypto:setAppOpen', action == 'openedApp')
    end

    cb('ok')
end)

m:OnNet('phone:crypto:updateCoins', function(map)
    if type(map) ~= 'table' then
        return
    end

    for _, coin in ipairs(coins) do
        local fresh = map[coin.id]
        if fresh then
            coin.current_price = fresh.current_price
            coin.change_24h = fresh.change_24h
            coin.prices = fresh.prices
        end
    end

    for id, coin in pairs(map) do
        if not find(id) then
            coins[#coins + 1] = coin
        end
    end

    m.UI.Send('crypto:updateCoins', coins)
end)

m:OnNet('phone:crypto:changeOwnedAmount', function(coinId, amount)
    local coin = find(coinId)

    if coin and tonumber(amount) then
        coin.owned = (coin.owned or 0) + amount
        m.UI.Send('crypto:updateCoins', coins)
    end
end)
