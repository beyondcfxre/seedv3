--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')
local CFG = s:Get('cfg')

local inventoryMod = Modules.Get('inventory')
local paymentGateway = Modules.Get('payment-gateway-gta5')

local pricesMenu = nil

local function takeItem(societyId, name, amount, uniqueId, price, toSlot, fromSlot)
    inventoryMod.CloseInventory()

    paymentGateway.OpenPaymentMenu(price * amount, true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:TriggerServerCallback('restaurant:getOfflineShopItem', function(_errorCode)
            if _errorCode then
                GAME.Notification(i18n(s.Errors[_errorCode]))
                return
            end
        end, societyId, name, amount, uniqueId, paymentMethod, toSlot, fromSlot)
    end)
end

function m.OpenOfflineShop(societyId)
    m:TriggerServerCallback('restaurant:toggleOfflineShop', function(errorCode, inventoryId, itemsPrices)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        inventoryMod.OpenInventory({
            target = {
                id = inventoryId,
                name = i18nU('shop')
            },
            hooks = {
                ['removeTargetItem'] = function(data, cb)
                    local itemPrice = itemsPrices[data.name] or s.GetDefaultItemPrice(data.name)
                    if not itemPrice then
                        return
                    end

                    takeItem(societyId, data.name, data.amount, data.uniqueId, itemPrice, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['addTargetItem'] = function(data, cb)
                    m:TriggerServerCallback('restaurant:putOfflineShopItem', function(_errorCode)
                        if _errorCode then
                            GAME.Notification(i18n(s.Errors[_errorCode]))
                            return
                        end
                    end, societyId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)

                    cb()
                end,
                ['closed'] = function()
                    m:TriggerServerCallback('restaurant:toggleOfflineShop', function() end, societyId, false)
                end
            }
        }, function(invItems)
            for i = 1, #invItems do
                local invItem = invItems[i]
                local price = itemsPrices[invItem.name] or s.GetDefaultItemPrice(invItem.name)
                if price == nil then
                    goto skip
                end

                invItem.label = ('%s (%s)'):format(invItem.label, SEED.LocalizeCurrency(price, 'cash', true))
                ::skip::
            end

            return invItems
        end)
    end, societyId, true)
end

local function setItemsPrices(societyId, itemsPrices)
    m:TriggerServerCallback('restaurant:setItemsPrices', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('prices_defined'))
    end, societyId, itemsPrices)
end

function m.OpenOfflineShopPrices(societyId)
    m:TriggerServerCallback('restaurant:openOfflineShopPrices', function(errorCode, prices, labels)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        local newPrices = {}

        if not pricesMenu then
            pricesMenu = SEED.Classes.xMenu('offline_shop_prices', i18nU('price'), i18n('restaurant_prices_list'), true, true)
        end

        pricesMenu:Reset()

        for _, saleableItem in ipairs(CFG.SaleableItemsDefaultPrices or {}) do
            local itemName = saleableItem.item
            local label = labels[itemName]
            if not label then
                goto skip
            end
            
            local price = prices[itemName] or saleableItem.price
            local itemInput = pricesMenu:AddInput(label, tostring(price), i18nU('price')):SetIcon('tag'):SetMaxLength(9)

            itemInput:on('inputChange', function(value)
                local newPrice = tonumber(value)

                if not newPrice or newPrice < 1 then
                    itemInput:SetValue(tostring(newPrices[itemName] or price))
                    return
                end

                newPrices[itemName] = newPrice
            end)

            ::skip::
        end
        
        pricesMenu:SetActionButton({ label = i18n('save') }):on('buttonPress', function()
            pricesMenu:Show(false)

            if next(newPrices) == nil then
                return
            end

            setItemsPrices(societyId, newPrices)
        end)

        pricesMenu:Show(true)
    end, societyId)
end