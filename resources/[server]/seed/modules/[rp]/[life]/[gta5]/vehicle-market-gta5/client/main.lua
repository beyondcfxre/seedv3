--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')

local netEventMod = Modules.Get('net-event')

local markets = {}

function m.NotifyError(errorCode)
    GAME.Notification(i18n(m.ErrorsMessage[errorCode] or m.ErrorsMessage[m.ERRORS.UNKNOWN]))
end

local function addMarket(marketId, marketType, coords, loadRadius)
    local market = m.PublicVehicleMarket.New({ id = marketId, type = marketType, coords = coords, loadRadius = loadRadius })
    market:Init()
    markets[marketId] = market
end

local function removeMarket(marketId)
    local market = markets[marketId]
    if not market then
        return
    end

    market:Destroy()
    markets[marketId] = nil
end

netEventMod:On('netEventReplicatedCreated', function(netEvent)
    local marketId, marketType = m.ParseMarketNetEventId(netEvent.id)
    if not marketId then
        return
    end

    addMarket(marketId, marketType, netEvent.coords, netEvent.syncDistance)

    netEvent:on('subscribed', function(_, data)
        local market = markets[marketId]
        if market then
            market:Load(data)
        end
    end)

    netEvent:on('unsubscribed', function()
        local market = markets[marketId]
        if market then
            market:Unload()
        end
    end)

    netEvent:on('destroyed', function()
        removeMarket(marketId)
    end)
end)

netEventMod:OnNet('vehicle-market:updated', function(marketId, data)
    local market = markets[marketId]

    if market then
        market:Reload(data)
    end
end)

netEventMod:OnNet('vehicle-market:listingAdded', function(marketId, listing)
    local market = markets[marketId]

    if market then
        market:AddVehicle(listing)
    end
end)

netEventMod:OnNet('vehicle-market:listingRemoved', function(marketId, slot)
    local market = markets[marketId]

    if market then
        market:RemoveVehicle(slot)
    end
end)