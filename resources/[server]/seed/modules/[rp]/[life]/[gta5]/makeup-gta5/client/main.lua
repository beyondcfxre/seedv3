--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("makeup-gta5")

local ERRORS <const> = {
    [0x1] = 'not_enough_money_for_operation',
}

local paymentGateway = Modules.Get("payment-gateway-gta5")

local inventory = Modules.Get("inventory")

local eco = Modules.Get('economy')

local makeupMenu = SEED.Classes.xMenu('makeup_shop', i18n('makeup_shop'), i18n('available_options'))

local isShopOpen = false

local function getBasketAndPrice(appliedComponents, partialSkin)
    local basket = {}

    local componentsToBasketId = {
        [m.COMPONENTS_IDS.EYE_COLOR] = m.BASKET_IDS.EYE_COLOR,
        [m.COMPONENTS_IDS.EYEBROWS] = m.BASKET_IDS.EYEBROWS,
        [m.COMPONENTS_IDS.EYEBROWS_OPACITY] = m.BASKET_IDS.EYEBROWS,
        [m.COMPONENTS_IDS.EYEBROWS_COLOR] = m.BASKET_IDS.EYEBROWS_COLOR,
        [m.COMPONENTS_IDS.EYEBROWS_SECOND_COLOR] = m.BASKET_IDS.EYEBROWS_COLOR,
        [m.COMPONENTS_IDS.MAKEUP] = m.BASKET_IDS.MAKEUP,
        [m.COMPONENTS_IDS.MAKEUP_OPACITY] = m.BASKET_IDS.MAKEUP,
        [m.COMPONENTS_IDS.MAKEUP_COLOR] = m.BASKET_IDS.MAKEUP,
        [m.COMPONENTS_IDS.MAKEUP_SECOND_COLOR] = m.BASKET_IDS.MAKEUP,
        [m.COMPONENTS_IDS.LIPSTICK] = m.BASKET_IDS.LIPSTICK,
        [m.COMPONENTS_IDS.LIPSTICK_OPACITY] = m.BASKET_IDS.LIPSTICK,
        [m.COMPONENTS_IDS.LIPSTICK_COLOR] = m.BASKET_IDS.LIPSTICK,
        [m.COMPONENTS_IDS.BLUSH] = m.BASKET_IDS.BLUSH,
        [m.COMPONENTS_IDS.BLUSH_OPACITY] = m.BASKET_IDS.BLUSH,
        [m.COMPONENTS_IDS.BLUSH_COLOR] = m.BASKET_IDS.BLUSH,
    }

    local totalPrice = 0

    for componentId, componentValue in pairs(appliedComponents) do
        if componentValue >= 0 and partialSkin[componentId] ~= componentValue then
            local basketId = componentsToBasketId[componentId]

            if basketId then
                if not basket[basketId] then
                    totalPrice = totalPrice + m.GetBasketPrice(basketId)
                    basket[basketId] = {
                        [componentId] = componentValue
                    }
                else
                    basket[basketId][componentId] = componentValue
                end
            end
        end
    end

    return basket, eco.SA(totalPrice, eco.AT.LIFE_COSTS)
end

function m.OpenMakeupShop(zone)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    isShopOpen = true
    inventory.SetInventoryOpenable(false)

    m:ThreadNow(function()
        while isShopOpen do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)

    zone:PauseHelp()

    local partialSkin <const> = CPlayer.GetPartialSkin({
        "eyeColor",
        "eyebrows", "eyebrowsOpacity", "eyebrowsColor", "eyebrowsSecondColor",
        "makeup", "makeupOpacity", "makeupColor", "makeupSecondColor",
        "lipstick", "lipstickOpacity", "lipstickColor","lipstickSecondColor",
        "blush", "blushOpacity", "blushColor", "blushSecondColor"
    })

    local hasPaid = false

    local shopCam = GAME.CreateRotatingEntityCamera(CPlayer().Ped, { zOffset = 0.65, distFromEntity = 0.40, enableZoomTweak = false })
    local componentsApplied = {}

    makeupMenu:on('open', function()
        makeupMenu:Reset()

        if not MATCH_PROJECT('rp:ninja') then
            local eyeColor = makeupMenu:AddNumeralList(i18nU('eyes_color'), 0, 31):SetIcon('eye')
            eyeColor:on('listChange', function(listIndex)
                local eyeColorIndex = listIndex - 1
                CPlayer.SetPedEyeColor(eyeColorIndex)

                componentsApplied[m.COMPONENTS_IDS.EYE_COLOR] = eyeColorIndex
            end)
        end

        makeupMenu:AddButton(i18n('eyebrows_size')):SetIcon("sliders-horizontal"):AddSliderPanel(10):on("sliderUpdated", function(value)
            local eyebrowsSize <const> = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Eyebrows, nil, eyebrowsSize)

            componentsApplied[m.COMPONENTS_IDS.EYEBROWS_OPACITY] = eyebrowsSize
        end)

        local eyebrowsType = makeupMenu:AddNumeralList(i18n('eyebrow_type'), 0, GetNumHeadOverlayValues(2)):SetIcon('layers')
        eyebrowsType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Eyebrows, overlayId, nil)

            componentsApplied[m.COMPONENTS_IDS.EYEBROWS] = overlayId
        end)

        local eyebrowsColor = makeupMenu:AddButton(i18n('eyebrows_color', 1)):SetIcon('palette')
        eyebrowsColor:AddColorPanel("hair_overlay", IsPedHairColorValid):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Eyebrows, colorIndex, nil)

            componentsApplied[m.COMPONENTS_IDS.EYEBROWS_COLOR] = colorIndex
        end)

        local eyebrowsSecondColor = makeupMenu:AddButton(i18n('eyebrows_color', 2)):SetIcon('palette')
        eyebrowsSecondColor:AddColorPanel('hair_overlay', IsPedHairColorValid):on('colorUpdated', function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Eyebrows, nil, colorIndex)

            componentsApplied[m.COMPONENTS_IDS.EYEBROWS_SECOND_COLOR] = colorIndex
        end)

        makeupMenu:AddButton(i18n('makeup_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10):on("sliderUpdated", function(value)
            local makeupThickness <const> = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Makeup, nil, makeupThickness)

            componentsApplied[m.COMPONENTS_IDS.MAKEUP_OPACITY] = makeupThickness
        end)

        local makeupType = makeupMenu:AddNumeralList(i18n('makeup_type'), 0,  GetNumHeadOverlayValues(4)):SetIcon('brush')
        makeupType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Makeup, overlayId, nil)

            componentsApplied[m.COMPONENTS_IDS.MAKEUP] = overlayId
        end)

        local makeupColor = makeupMenu:AddButton(i18n('makeup_color', 1)):SetIcon('palette')
        makeupColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Makeup, colorIndex, nil)
            componentsApplied[m.COMPONENTS_IDS.MAKEUP_COLOR] = colorIndex
        end)

        local makeupSecondColor = makeupMenu:AddButton(i18n('makeup_color', 2)):SetIcon('palette')
        makeupSecondColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Makeup, nil, colorIndex)
            componentsApplied[m.COMPONENTS_IDS.MAKEUP_SECOND_COLOR] = colorIndex
        end)

        makeupMenu:AddButton(i18n('lipstick_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10):on("sliderUpdated", function(value)
            local lipstickThickness = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Lipstick, nil, lipstickThickness)

            componentsApplied[m.COMPONENTS_IDS.LIPSTICK_OPACITY] = lipstickThickness
        end)

        makeupMenu:AddNumeralList(i18n('lipstick_type'), 0, GetNumHeadOverlayValues(8)):SetIcon('smile'):on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Lipstick, overlayId, nil)

            componentsApplied[m.COMPONENTS_IDS.LIPSTICK] = overlayId
        end)

        local lipstickColor = makeupMenu:AddButton(i18n('lipstick_color', 1)):SetIcon('palette')
        lipstickColor:AddColorPanel("makeup", IsPedLipstickColorValid):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Lipstick, colorIndex, nil)
            componentsApplied[m.COMPONENTS_IDS.LIPSTICK_COLOR] = colorIndex
        end)

        makeupMenu:AddButton(i18n('blush_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10):on("sliderUpdated", function(value)
            local blushThickness = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Blush, nil, blushThickness)
            componentsApplied[m.COMPONENTS_IDS.BLUSH_OPACITY] = blushThickness
        end)

        makeupMenu:AddNumeralList(i18nU('blush'), 0, GetNumHeadOverlayValues(5)):SetIcon('sparkles'):on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Blush, overlayId, nil)

            componentsApplied[m.COMPONENTS_IDS.BLUSH] = overlayId
        end)

        local blushColor = makeupMenu:AddButton(i18n('blush_color')):SetIcon('palette')
        blushColor:AddColorPanel("makeup", IsPedBlushColorValid):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Blush, colorIndex, nil)

            componentsApplied[m.COMPONENTS_IDS.BLUSH_COLOR] = colorIndex
        end)

        makeupMenu:Refresh()
    end)

    makeupMenu:SetActionButton({ label = i18n('checkout') }):on('buttonPress', function()
        local function payMakeup(paymentMethod, basket)
            m:TriggerServerCallback('payMakeup', function(errorCode)
                if errorCode then
                    local errorMsgLocale = ERRORS[errorCode]
                    if errorMsgLocale then
                        GAME.Notification(i18n(errorMsgLocale))
                    end

                    return
                end

                m.ApplyBasket(CPlayer.Get('GM').character, basket)

                GAME.Notification(i18n('thanks_for_your_purchase'))
                SEED.PlayUiSound("purchase")
                hasPaid = true
                makeupMenu:Show(false)
            end, paymentMethod, basket)
        end

        local basket, price = getBasketAndPrice(componentsApplied, partialSkin)

        if next(basket) == nil then
            GAME.Notification(i18n('no_choice_made'))
            return
        end

        if price ~= 0 then
            paymentGateway.OpenPaymentMenu(price, not MATCH_PROJECT('rp:ninja'), makeupMenu, function(paymentMethod)
                if not paymentMethod then
                    return
                end

                payMakeup(paymentMethod, basket)
            end, true)
        else
            payMakeup(paymentGateway.Methods.CASH, basket)
        end
    end)

    local function onShopMenuClose(triggeredByPlayer, goingToMenu)
        if goingToMenu then return end
        isShopOpen = false

        GAME.DestroyCamSmooth(shopCam)

        if not hasPaid then
            CPlayer.ApplyPartialSkin(partialSkin)
        end

        zone:ResumeHelp()
        inventory.SetInventoryOpenable(true)

        makeupMenu:removeListener('close', onShopMenuClose)
    end

    makeupMenu:on('close', onShopMenuClose)

    makeupMenu:Show(true)
end