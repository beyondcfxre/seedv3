--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')
local paymentGateway = Modules.Get('payment-gateway-gta5')

local vehicleMod = Modules.Get('vehicle')

local targetSelection = Modules.Get('target-selection')

local phone = Modules.Get('phone-gta5')

local MAX_SELL_SPEED <const> = 10.0

local sellMenu = nil

local confirmMenus = {}

local isSelling = false
local isPaying = false

local function getVehicleLabel(model, name)
    return name or SEED.GetDisplayNameFromVehicleModel(model, true) or i18n('vehicle')
end

local function parsePrice(value)
    local groupingPattern = i18n('locale_digit_grouping_symbol'):gsub('%p', '%%%0')
    local currencyPattern = SEED.GetCurrency('cash').symbol:gsub('%p', '%%%0')
    local amount = Utils.String.FullTrim(value):gsub(groupingPattern, ''):gsub(currencyPattern, '')

    return math.tointeger(tonumber(amount))
end

local function leaveVehicle(vehicle)
    local ped = CPlayer().Ped

    TaskLeaveVehicle(ped, vehicle, 0)

    while true do
        local taskStatus = GetScriptTaskStatus(ped, `SCRIPT_TASK_LEAVE_VEHICLE`, false)
        if taskStatus ~= 0 and taskStatus ~= 1 then
            break
        end

        Wait(100)
    end

    Wait(500)
end

function m.ContactSeller(listing)
    if not listing.phoneNumber then
        m.NotifyError(m.ERRORS.NO_CONTACT_NUMBER)
        return
    end

    if not phone then
        m.NotifyError(m.ERRORS.PHONE_UNAVAILABLE)
        return
    end

    phone.ToggleOpen(true, false)
    phone.SetContactModal(listing.phoneNumber)
end

function m.GiveAwayListing(listing)
    if not listing.id then
        return
    end

    targetSelection.StartSelection(false, true, function(_selectedPlayer, selectedPlayerServerId)
        Wait(100)

        local inputBox = SEED.Classes.InputBox(i18nU('price'), { type = 'number' })

        inputBox:on('confirmed', function(price)
            vehicleMod:EmitServer('sellVehicleToPlayer', listing.id, selectedPlayerServerId, price)
            inputBox:Close()
        end)
    end, nil, i18n('vehicle_market_select_target'))
end

local function buildSellMenu(market, vehicle, vehNetId, info)
    if not sellMenu then
        sellMenu = SEED.Classes.xMenu('vehicle_market_sell', i18n('vehicle_market_sell_title'), i18n('vehicle_market_sell_subtitle'), true, false)

        sellMenu:on('close', function()
            if not isPaying then
                isSelling = false
            end
        end)
    end

    sellMenu:Reset()

    local price = nil
    local days = 1

    sellMenu:AddSeparator(getVehicleLabel(info.model, info.name):upper())

    local priceInput = sellMenu:AddInput(i18n('vehicle_market_sale_price'), nil, SEED.LocalizeCurrency(0, 'cash', true))
    priceInput:SetIcon('banknote')
    priceInput:on('inputChange', function(value)
        local parsed = parsePrice(value)

        if not m.IsValidPrice(market, parsed) then
            m.NotifyError(m.ERRORS.INVALID_PRICE)
            priceInput:SetValue(price and SEED.LocalizeCurrency(price, 'cash', true) or nil)
            return
        end

        price = parsed
        priceInput:SetValue(SEED.LocalizeCurrency(price, 'cash', true))
    end)

    local daysList = sellMenu:AddNumeralList(i18n('layouts.words.duration_days'), 1, market.maxDays, nil, 1)
    daysList:SetIcon('calendar')

    local function refreshFee()
        daysList:SetDescription(i18n('vehicle_market_listing_fee_desc', SEED.LocalizeCurrency(m.GetListingCost(market, days), 'cash', true)))
    end

    daysList:on('listChange', function(listIndex, listText)
        days = tonumber(listText) or listIndex
        refreshFee()
    end)

    refreshFee()

    sellMenu:AddButton(i18n('vehicle_market_list_action')):SetIcon('tag'):on('buttonPress', function()
        if not price then
            m.NotifyError(m.ERRORS.INVALID_PRICE)
            return
        end

        isPaying = true

        paymentGateway.OpenPaymentMenu(m.GetListingCost(market, days), true, sellMenu, function(paymentMethod)
            isPaying = false

            if not paymentMethod then
                isSelling = false
                return
            end

            local damagesProps = vehicleMod.GetVehicleDamagesSyncedProps(vehicle)

            m:EmitServerCb('putVehicle', function(err)
                isSelling = false

                if err then
                    m.NotifyError(err)
                    return
                end

                if DoesEntityExist(vehicle) then
                    leaveVehicle(vehicle)
                end
            end, market.id, vehNetId, price, days, paymentMethod, damagesProps)
        end, false, true)
    end)

    sellMenu:Refresh()
    sellMenu:Show(true)
end

function m.OpenSellMenu(market)
    if isSelling or SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local Player = CPlayer()

    if not Player.InVehicle then
        m.NotifyError(m.ERRORS.NOT_DRIVING)
        return
    end

    local vehicle = Player.Vehicle

    if GetEntitySpeed(vehicle) >= MAX_SELL_SPEED then
        return
    end

    isSelling = true

    local vehNetId = NetworkGetNetworkIdFromEntity(vehicle)

    m:EmitServerCb('canList', function(err, info)
        if err then
            isSelling = false
            m.NotifyError(err)
            return
        end

        buildSellMenu(market, vehicle, vehNetId, info)
    end, market.id, vehNetId)
end

local function openConfirmMenu(menuId, subtitleKey, listing, onConfirm)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local menu = confirmMenus[menuId]
    if not menu then
        menu = SEED.Classes.xMenu(menuId, i18n('vehicle_market_menu_title'), i18n(subtitleKey), true, false)
        confirmMenus[menuId] = menu
    end

    menu:Reset()

    menu:AddSeparator(getVehicleLabel(listing.model, listing.name):upper())

    menu:AddButton(i18n('cancel')):SetIcon('x'):on('buttonPress', function()
        menu:Show(false)
    end)

    menu:AddButton(i18n('confirm')):SetIcon('check'):on('buttonPress', function()
        onConfirm(menu)
    end)

    menu:Refresh()
    menu:Show(true)
end

function m.OpenTakeBackMenu(market, listing)
    openConfirmMenu('vehicle_market_take_back', 'vehicle_market_take_back_confirm', listing, function(menu)
        m:EmitServerCb('takeBackVehicle', function(err)
            if err then
                m.NotifyError(err)
                return
            end

            menu:Show(false, true)
        end, market.id, listing.id)
    end)
end

function m.OpenStaffRemoveMenu(market, listing)
    openConfirmMenu('vehicle_market_staff_remove', 'vehicle_market_staff_remove_confirm', listing, function(menu)
        m:EmitServerCb('staffRemoveListing', function(err)
            if err then
                m.NotifyError(err)
                return
            end

            menu:Show(false, true)
        end, market.id, listing.slot)
    end)
end