--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

local m = iAm('vehicle')
local CFG = m:CFG()

local targetSelection = Modules.Get('target-selection')

local paymentGateway = Modules.Get('payment-gateway-gta5')

AddEventHandler(m:EventFormatter('sellVehicle'), function(data)
    local vehicleState = Entity(data.entity).state

    local vehicleIdentifier = vehicleState.identifier
    if not vehicleIdentifier then
        GAME.Notification(i18n("vehicle_not_owned"))
        return
    end

    local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(vehicleIdentifier)
    if not ownedVehicle then
        GAME.Notification(i18n("vehicle_not_owned"))
        return
    end

    if ownedVehicle.purchaseOrigin == m.OwnedVehiclePurchaseOrigin.IG_SHOP then
        GAME.Notification(i18n("vehicle_sale_shop_vehicle"))
        return
    end

    targetSelection.StartSelection(false, true, function(selectedPlayer, selectedPlayerServerId)
        Wait(100)
        local inputBox = SEED.Classes.InputBox(i18nU("price"), { type = 'number' })

        inputBox:on('confirmed', function(price)
            m:EmitServer('sellVehicleToPlayer', vehicleIdentifier, selectedPlayerServerId, price)
            inputBox:Close()
        end)
    end, nil, i18n("vehicle_market_select_target"))
end)

m:OnNet('askForVehicleSale', function(price)
    GAME.ChoiceNotification(i18n("vehicle_sale_title"), i18n("offer"), i18n("vehicle_sale_offer", SEED.LocalizeCurrency(price, 'cash', true)), 'CHAR_CARSITE', nil, function()
        if price > 0 then
            paymentGateway.OpenPaymentMenu(price, true, nil, function(paymentMethod)
                if not paymentMethod then
                    m:EmitServer('denyVehicleSale')
                    return
                end
                m:EmitServer('acceptVehicleSale', paymentMethod)
            end, true)
        else
            m:EmitServer('acceptVehicleSale')
        end
    end, function()
        m:EmitServer('denyVehicleSale')
    end)
end)