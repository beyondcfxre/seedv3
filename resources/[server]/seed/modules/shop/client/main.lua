--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')

if IS_PROJECT_ATTRIBUTE('no_shop') then
    return
end

local mysteryCase = Modules.Get('mystery-case')

local inventoryMod = Modules.Get('inventory')

local ui = Modules.Get('ui')

local CFG = m:CFG()
local hideTimer = nil

local CLOSE_WITHOUT_PURCHASE_DELAY = CFG.Notifications.CloseWithoutPurchaseDelay
local FIRST_NOTIFICATION_DELAY = CFG.Notifications.FirstNotificationDelay
local NOTIFICATION_COOLDOWN = CFG.Notifications.NotificationCooldown

local shopState = {
    hasMadePurchase = false,
    isOpen = false,
    lastNotificationTime = 0,
    closedTime = 0,
    startTime = GetGameTimer(),
    hasEverPurchased = false
}

local function getShopAuthTokenAndServerSlug()
    local p = promise.new()
    m:EmitServerCb('getTempAuthToken', function(loginToken, serverSlug)
        if not loginToken then
            GAME.Notification(i18n('generic_error'))
            p:resolve({ authToken = "", serverSlug = "" })
            return
        end

        local authToken = ("loginGame?token=%s"):format(loginToken)
        p:resolve({ authToken = authToken, serverSlug = serverSlug })
    end)

    local result = Citizen.Await(p)
    return result.authToken, result.serverSlug
end

local function canSeeCases()
    return false
end

function m.GetShopUrl()
    local shopUrl = GetConvar('webshop_webShopUrl', '')
    if shopUrl == '' then
        return nil
    end

    if shopUrl == "local" then
        shopUrl = ("%s/ui_local_shop/dist/index.html"):format(m:GetCfxNuiPath())
    end

    if shopUrl:sub(-1) == '/' then
        return shopUrl:sub(1, -2)
    end

    return shopUrl
end

function m.GetShopAuthenticatedUrl(path)
    local shopUrl = m.GetShopUrl()
    if not shopUrl then
        return nil
    end

    if GetConvar("webshop_webShopUrl", "") == "local" then
        return nil
    end

    local loginUrl, serverSlug = getShopAuthTokenAndServerSlug()
    local url = ("%s/%s&serverId=%s"):format(shopUrl, loginUrl, serverSlug)

    if path then
        url = ("%s&customRedirect=%s"):format(url, path)
    end

    return url
end

local function openShopUi(frame, url)
    if hideTimer then
        return
    end

    local mysteryCaseCfg = mysteryCase:CFG()

    frame:SendMessage({
        action = "seedShop:open",
        data = {
            url = url,
            mysteryCases = mysteryCaseCfg.MysteryCases,
            showCases = canSeeCases(),
        }
    })

    frame:Show()
    frame:Focus(true, true)

    ui.SetHudHiddenBy('shop', true)
    DisplayRadar(false)

    m:Thread(function()
        while frame.hasFocus or (hideTimer and (GetGameTimer() - hideTimer) < 150) do
            DisableFrontendThisFrame()

            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()

            EnableControlAction(0, 249 , true)
            EnableControlAction(0, 30, true)
            EnableControlAction(0, 31, true)

            Wait(0)
        end

        hideTimer = nil
    end)
end

function m.OpenShop()
    if CPlayer().Dead or m.IsTryingVehicle() then
        return
    end

    local shopUrl = m.GetShopUrl()
    if not shopUrl then
        GAME.Notification(i18n('shop_unavailable'))
        return
    end

    m.ToggleGameUI(shopUrl)
end

if not MATCH_PROJECT('squidgame') then
    GAME.RegisterControl('shop_menu', 'Ouvrir la boutique', 'f2'):on('pressed', m.OpenShop)
end

function m.ToggleGameUI(url)
    local frame = m.frame

    if url ~= nil then
        openShopUi(frame, url)
        shopState.isOpen = true
        shopState.hasMadePurchase = false
        shopState.closedTime = 0
    else
        local wasOpen = shopState.isOpen

        shopState.isOpen = false
        hideTimer = GetGameTimer()

        if not shopState.hasMadePurchase and not shopState.hasEverPurchased then
            shopState.closedTime = hideTimer
        end

        frame:Unfocus()
        frame:Hide()

        if wasOpen then
            ui.SetHudHiddenBy('shop', false)
            DisplayRadar(true)
        end
    end
end

SEED.On('playerDied', function()
    if not m.frame.hasFocus then
        return
    end

    m.ToggleGameUI(nil)
    mysteryCase.ExitPreview()
end)

local function sendShopNotification()
    GAME.AdvancedNotification(
        i18n("layouts.words.store"),
        i18n("shop_new_items_title"),
        i18n("shop_new_items_text"),
        nil,
        1
    )

    PlaySoundFrontend(-1, "Apt_Style_Purchase", "DLC_APT_Apartment_SoundSet")
end

m:OnNet('tokenNameUpdated', function(tokenName)
    m.TokenName = tokenName
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            local currentTime = GetGameTimer()

            if shopState.isOpen then
                goto continue
            end

            if shopState.closedTime > 0 and not shopState.hasMadePurchase and not shopState.hasEverPurchased then
                if currentTime - shopState.closedTime >= CLOSE_WITHOUT_PURCHASE_DELAY then
                    shopState.lastNotificationTime = currentTime
                    shopState.closedTime = 0
                    sendShopNotification()
                    goto continue
                end
            end

            if not (shopState.closedTime > 0 and not shopState.hasMadePurchase and not shopState.hasEverPurchased) then
                local shouldSendRegular = false

                if shopState.lastNotificationTime == 0 then
                    if currentTime - shopState.startTime >= FIRST_NOTIFICATION_DELAY then
                        shouldSendRegular = true
                    end
                else
                    if currentTime - shopState.lastNotificationTime >= NOTIFICATION_COOLDOWN then
                        shouldSendRegular = true
                    end
                end

                if shouldSendRegular then
                    shopState.lastNotificationTime = currentTime
                    sendShopNotification()
                end
            end

            ::continue::
            Wait(5000)
        end
    end)
end)

m:OnNet("shopPurchase", function()
    shopState.hasMadePurchase = true
    shopState.hasEverPurchased = true
    shopState.closedTime = 0

    shopState.lastNotificationTime = GetGameTimer()
end)

m:OnNet("printShopDrops", function(_type, outputLines)
    print('SHOP DROPS ' .. _type)
    print(table.concat(outputLines, '\n'))
end)

m:OnNet('skinChangePotion:open', function()
    local surgeon = Modules.Get('surgeon-gta5')
    if not surgeon then
        return
    end

    inventoryMod.CloseInventory()
    surgeon.OpenSurgeon(nil, true)
end)

local function askNewName(title, currentValue, onConfirmed)
    local inputBox = SEED.Classes.InputBox(title, {
        type = 'text',
        minCharacters = CFG.NameChangePotionItem.minNameLength,
        maxCharacters = CFG.NameChangePotionItem.maxNameLength,
        placeholder = currentValue
    })

    if not inputBox then
        GAME.Notification(i18n('shop_input_already_open'))
        return
    end

    inputBox:on('cancelled', function()
        GAME.Notification(i18n('shop_name_change_cancelled'))
    end)

    inputBox:on('confirmed', function(value)
        inputBox:Close()

        Wait(150)
        onConfirmed(value)
    end)
end

m:OnNet('nameChangePotion:open', function(firstname, lastname)
    inventoryMod.CloseInventory()

    askNewName(i18n('shop_new_firstname'), firstname, function(newFirstname)
        askNewName(i18n('shop_new_lastname'), lastname, function(newLastname)
            m:EmitServerCb('nameChangePotion:apply', function(errorMessage, appliedFirstname, appliedLastname)
                if errorMessage then
                    GAME.Notification(i18n(errorMessage))
                    return
                end

                GAME.Notification(i18n('shop_name_changed', appliedFirstname, appliedLastname))
            end, newFirstname, newLastname)
        end)
    end)
end)
