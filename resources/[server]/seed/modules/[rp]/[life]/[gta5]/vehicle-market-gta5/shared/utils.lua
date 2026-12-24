--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')

m:LoadConfigs({})

local NET_EVENT_PREFIX <const> = 'vehicle-market:'

local function checkType(value, expectedType)
    return value ~= nil and type(value) == expectedType
end

function m.GetMarketNetEventId(marketId, marketType)
    return ('%s%d:%s'):format(NET_EVENT_PREFIX, marketType or m.MARKET_TYPES.CAR, marketId)
end

function m.ParseMarketNetEventId(netEventId)
    if not Utils.String.StartsWith(netEventId, NET_EVENT_PREFIX) then
        return nil
    end

    local marketType, marketId = netEventId:sub(#NET_EVENT_PREFIX + 1):match('^(%d+):(.+)$')

    return marketId, tonumber(marketType)
end

function m.GetListingCost(market, days)
    return market.pricePerDay * days
end

function m.IsValidDuration(market, days)
    return checkType(days, 'number') and days == math.floor(days) and days >= 1 and days <= market.maxDays
end

function m.IsValidPrice(market, price)
    return checkType(price, 'number') and price == math.floor(price) and price >= 1 and price <= market.maxPrice
end
