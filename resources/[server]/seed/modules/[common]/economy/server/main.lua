--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('economy')

if not m then
    return
end

local COLLECTION <const> = 'economy_stocks'
local SAVE_INTERVAL <const> = 30 * 1000

local dirty = false

local function toDocument(stock)
    return {
        id = stock.id,
        utilityValue = stock.utilityValue,
        totalSupply = stock.totalSupply,
        maxSupply = stock.maxSupply,
        private = stock.private,
        updatedAt = os.time(),
    }
end

local function saveStocks()
    if not dirty then
        return
    end

    for id, stock in pairs(m.stocks) do
        DB.Set(COLLECTION, id, toDocument(stock))
    end

    dirty = false
end

local function watch(stock)
    stock:on('totalSupplyUpdated', function()
        dirty = true
    end)
end

function m.RegisterStockServer(id, options)
    if type(id) ~= 'string' or id == '' then
        error('economy.RegisterStockServer expects a non-empty id')
    end

    local existing = m.stocks[id]
    if existing then
        return existing
    end

    local saved = DB.Get(COLLECTION, id)

    if saved then
        options = options or {}
        options.utilityValue = saved.utilityValue or options.utilityValue
        options.maxSupply = saved.maxSupply or options.maxSupply
        options.private = saved.private or options.private
        options.totalSupply = saved.totalSupply or options.totalSupply
    end

    m.RegisterStock(id, options)

    local stock = m.stocks[id]
    watch(stock)

    return stock
end

function m.GetStock(id)
    return m.stocks[id]
end

function m.GetStocks()
    return m.stocks
end

function m.ConsumeStock(id, amount)
    local stock = m.stocks[id]
    amount = math.max(0, math.floor(amount or 1))

    if not stock or (stock.totalSupply or 0) < amount then
        return false
    end

    stock:DecreaseTotalSupply(amount)
    return true
end

function m.Restock(id, amount)
    local stock = m.stocks[id]
    if not stock then
        return 0
    end

    stock:IncreaseTotalSupply(math.max(0, math.floor(amount or 1)))
    return stock.totalSupply
end

function m.SetStockSupply(id, total)
    local stock = m.stocks[id]
    if not stock then
        return nil
    end

    stock:SetTotalSupply(math.floor(total))
    return stock.totalSupply
end

function m.GetStockPrice(id)
    local stock = m.stocks[id]
    return stock and stock:GetPrice() or nil
end

function m.GetStockRatio(id)
    local stock = m.stocks[id]
    if not stock or (stock.maxSupply or 0) <= 0 then
        return 0.0
    end

    return math.min(1.0, math.max(0.0, (stock.totalSupply or 0) / stock.maxSupply))
end

m:OnStart(function()
    for id, document in pairs(DB.All(COLLECTION)) do
        if not m.stocks[id] then
            m.RegisterStockServer(id, {
                utilityValue = document.utilityValue,
                totalSupply = document.totalSupply,
                maxSupply = document.maxSupply,
                private = document.private,
            })
        end
    end

    for _, stock in pairs(m.stocks) do
        watch(stock)
    end
end)

CreateThread(function()
    while true do
        Wait(SAVE_INTERVAL)
        saveStocks()
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == CURRENT_RESOURCE then
        saveStocks()
    end
end)

exports('getStock', m.GetStock)
exports('consumeStock', m.ConsumeStock)
exports('restock', m.Restock)
