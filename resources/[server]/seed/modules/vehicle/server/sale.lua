--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local OFFER_TIMEOUT <const> = 30000
local MAX_PRICE <const> = 1000000000
local MAX_DISTANCE <const> = 15.0
local IG_SHOP <const> = m.OwnedVehiclePurchaseOrigin.IG_SHOP

local offersByBuyer = {}

local function takeOffer(buyerId)
    local offer = offersByBuyer[buyerId]

    if not offer or offer.expiresAt < GetGameTimer() then
        offersByBuyer[buyerId] = nil
        return nil
    end

    return offer
end

m:OnNet('sellVehicleToPlayer', function(playerId, vehicleId, targetPlayerId, price)
    local seller = SEED.GetPlayer(playerId)
    local buyer = SEED.GetPlayer(tonumber(targetPlayerId) or 0)
    local vehicle = m.Repository.Get(vehicleId)

    price = math.floor(tonumber(price) or 0)

    if not seller or not buyer or not vehicle then
        return
    end

    if seller.source == buyer.source then
        return
    end

    if not vehicle:IsOwnedByCharacter(seller:GetCharacterId()) then
        return
    end

    if vehicle.purchaseOrigin == IG_SHOP then
        return seller:Notify(i18n('vehicle_sale_shop_vehicle'))
    end

    if not (price >= 1 and price <= MAX_PRICE) then
        return
    end

    if not buyer:GetCharacterId() then
        return seller:Notify(i18n('generic_error'))
    end

    local sellerCoords = seller:GetCoords()

    if #(sellerCoords - buyer:GetCoords()) > MAX_DISTANCE then
        return seller:Notify(i18n('vehicle_market_select_target'))
    end

    offersByBuyer[buyer.source] = {
        vehicleId = vehicle.id,
        sellerId = playerId,
        buyerId = buyer.source,
        price = price,
        expiresAt = GetGameTimer() + OFFER_TIMEOUT,
    }

    m:EmitClient('askForVehicleSale', buyer.source, price)

    SEED.SetTimeout(OFFER_TIMEOUT, function()
        local offer = offersByBuyer[buyer.source]

        if offer and offer.vehicleId == vehicle.id and offer.sellerId == playerId then
            offersByBuyer[buyer.source] = nil
            seller:Notify(i18n('vehicle_sale_expired'))
        end
    end)
end)

m:OnNet('acceptVehicleSale', function(playerId)
    local offer = takeOffer(playerId)
    local buyer = SEED.GetPlayer(playerId)

    if not offer or not buyer then
        return
    end

    offersByBuyer[playerId] = nil

    local seller = SEED.GetPlayer(offer.sellerId)
    local vehicle = m.Repository.Get(offer.vehicleId)
    local buyerCharacterId = buyer:GetCharacterId()

    if not seller or not vehicle or not buyerCharacterId then
        return
    end

    if not vehicle:IsOwnedByCharacter(seller:GetCharacterId()) then
        return
    end

    if #(seller:GetCoords() - buyer:GetCoords()) > MAX_DISTANCE then
        return
    end

    if not buyer:HasEnoughCurrency('cash', offer.price) then
        buyer:Notify(i18n('not_enough_money'))
        seller:Notify(i18n('vehicle_sale_buyer_cannot_pay'))
        return
    end

    if not buyer:RemoveCurrency('cash', offer.price, ('vehicle_sale:%s'):format(vehicle.id)) then
        return
    end

    seller:AddCurrency('cash', offer.price, ('vehicle_sale:%s'):format(vehicle.id))

    m.TransferVehicle(vehicle, buyerCharacterId, seller)

    buyer:Notify(i18n('vehicle_sale_bought', vehicle:GetDisplayName()))
    seller:Notify(i18n('vehicle_sale_sold', vehicle:GetDisplayName()))

    SEED.Emit('vehicle:sold', vehicle, seller, buyer, offer.price)
end)

m:OnNet('denyVehicleSale', function(playerId)
    local offer = offersByBuyer[playerId]

    if not offer then
        return
    end

    offersByBuyer[playerId] = nil

    local seller = SEED.GetPlayer(offer.sellerId)

    if seller then
        seller:Notify(i18n('vehicle_sale_refused'))
    end
end)

SEED.On('player:dropped', function(player)
    offersByBuyer[player.source] = nil
end)
