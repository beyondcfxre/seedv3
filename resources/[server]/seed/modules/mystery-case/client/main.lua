--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('mystery-case')
local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local shop = Modules.Get('shop')

local rageMenu = Modules.Get('rage-menu')

local caseScanMenu = nil

local caseOpeningMenu = nil

local duplicataPrizeMenu = nil

local prizesByCaseType = {}
local currentPreviewCaseType = nil

local function proposeBuyCaseKey()
    GAME.ChoiceNotification(i18n('case'), i18n('mystery_case_buy_key'), i18n('mystery_case_no_key_redirect'), nil, nil, function()
        local shopUrl = shop.GetShopUrl()
        if not shopUrl then
            return
        end

        SEED.OpenUrl(shopUrl)
    end, function()
    end)
end

local function openDuplicataPrizeChoices(prizeLabel)
    inventory.CloseInventory()

    prizeLabel = prizeLabel:gsub('~%w~', '')

    duplicataPrizeMenu:Reset()

    duplicataPrizeMenu:AddButton(i18nU('yes')):SetIcon('check'):SetRightText(prizeLabel):on('buttonPress', function()
        duplicataPrizeMenu:Show(false)
        m.ExitPreview()
        m.StopAnimation()
        m:EmitServer('duplicataPrize:response', true)
    end)

    local consolationPrize = CFG.ConsolationPrize

    local prizeCurrencyLabel = SEED.GetLocalizedShopTokenName()
    local localizedPrizeCurrencyAmount = SEED.LocalizeShopToken(consolationPrize.amount)

    local consolationPrizeText = i18n('mystery_case_consolation_prize', localizedPrizeCurrencyAmount, prizeCurrencyLabel)

    duplicataPrizeMenu:AddButton(i18nU('no')):SetIcon('x'):SetRightText(consolationPrizeText):on('buttonPress', function()
        duplicataPrizeMenu:Show(false)
        m.ExitPreview()
        m.StopAnimation()
        m:EmitServer('duplicataPrize:response', false)
    end)

    duplicataPrizeMenu:Show(true)
end

local function openCaseOpeningMenu(prize)
    inventory.CloseInventory()

    local prizeLabel = prize.label:gsub('~%w~', '')

    if not m.IsRunningAnimation() then
        m.EnterPreview(prize)
    end

    caseOpeningMenu:Reset()

    caseOpeningMenu:AddButton(i18n('mystery_case_open_with_key')):SetIcon('key'):SetRightText(prizeLabel):on('buttonPress', function()
        m:TriggerServerCallback('openCaseWithKey', function(err, data)
            caseOpeningMenu:Show(false)

            if err then
                if err == 0x2 then
                    m.ExitPreview()
                    m.StopAnimation()

                    proposeBuyCaseKey()
                elseif err == 0x3 then
                    openDuplicataPrizeChoices(data)
                elseif err == 0x4 then
                    m.ExitPreview()
                    m.StopAnimation()

                    local consolationPrizeCfg = CFG.ConsolationPrize

                    local prizeCurrencyLabel = SEED.GetLocalizedShopTokenName()
                    local localizedPrizeCurrencyAmount = SEED.LocalizeShopToken(consolationPrizeCfg.amount)
                    GAME.AdvancedNotification(i18n('mailbox'), i18n('mystery_case_mail_subject'), i18n('mystery_case_duplicate_consolation', localizedPrizeCurrencyAmount, prizeCurrencyLabel), 'CHAR_MP_FM_CONTACT', 2)
                end

                return
            end

            if not data.isOtherType then
                GAME.AdvancedNotification(i18n('mailbox'), i18n('mystery_case_mail_subject'), i18n('mystery_case_won', data.prizeLabel), 'CHAR_MP_FM_CONTACT', 2)
            else
                GAME.AdvancedNotification(i18n('mailbox'), i18n('mystery_case_mail_subject'), i18n('mystery_case_won_ticket', data.prizeLabel), 'CHAR_MP_FM_CONTACT', 2)
            end

            IO.Debug(('%s: opened case with key 1'):format(m:GetName()))
            m.ExitPreview()
            m.StopAnimation()
            IO.Debug(('%s: opened case with key 2'):format(m:GetName()))
        end)
    end)

    caseOpeningMenu:AddButton(i18n('cancel')):SetIcon('x'):on('buttonPress', function()
        m:EmitServer("leaveCasePreviewCamera")
        caseOpeningMenu:Show(false)
        m.ExitPreview()
        m.StopAnimation()
    end)

    caseOpeningMenu:Show(true)
end

local function getMysteryCaseCfg(type)
    for i = 1, #CFG.MysteryCases do
        local caseCfg = CFG.MysteryCases[i]
        if caseCfg.type == type then
            return caseCfg, i
        end
    end

    return nil
end

function m.BuyMysteryCase(caseType, caseAmount)
    local mysteryCaseCfg, index = getMysteryCaseCfg(caseType)

    if caseAmount == 0 or caseAmount > 99 then
        GAME.Notification(i18n("layouts.words.invalid_amount"))
        return
    end

    m:TriggerServerCallback("buyMysteryCase", function(err)
        if err then
            GAME.Notification(type(err) == 'string' and i18n(err) or i18n("generic_error"))
            return
        end

        GAME.Notification(i18n("mystery_case_bought", caseAmount, mysteryCaseCfg.label, SEED.LocalizeCurrency(mysteryCaseCfg.price * caseAmount, "cash", true)))
    end, index, caseAmount)
end

function m.GetCasePrizes(caseType)
    if not prizesByCaseType[caseType] then
        local p = promise.new()

        m:TriggerServerCallback('getServerCasesPrize', function(casesPrize)
            p:resolve(casesPrize)
        end, caseType)

        prizesByCaseType[caseType] = Citizen.Await(p)
    end

    return prizesByCaseType[caseType]
end

function m.PreviewCasePrizes(caseType)
    local casesPrize = m.GetCasePrizes(caseType)

    if not casesPrize or #casesPrize == 0 then
        IO.Debug(('%s: No case prize %s'):format(m:GetName(), caseType))
        return
    end

    local openedFromShop = shop.frame.visible

    local defaultPrize = casesPrize[1]
    m.EnterPreview(defaultPrize)

    currentPreviewCaseType = caseType

    if openedFromShop and not shop.frame.visible then
        m.ExitPreview()
        m.StopAnimation()
        return
    end

    m:ThreadNow(function()
        local priceIndex = 1

        local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

        instructionalButtonsMgr:Add(i18n("next"), 206)
        instructionalButtonsMgr:Add(i18n("previous"), 205)

        instructionalButtonsMgr:Refresh()
        instructionalButtonsMgr:Visible(true)

        while m.IsPreviewing() and currentPreviewCaseType == caseType do
            DisableControlAction(0, 205, true)
            DisableControlAction(0, 206, true)

            local newPriceIndex = priceIndex

            if IsDisabledControlJustPressed(0, 205) then
                newPriceIndex = priceIndex == 1 and #casesPrize or priceIndex - 1
            elseif IsDisabledControlJustPressed(0, 206) then
                newPriceIndex = priceIndex == #casesPrize and 1 or priceIndex + 1
            end

            if priceIndex ~= newPriceIndex then
                local newPrize = casesPrize[newPriceIndex]
                m.SetPreviewEntity(newPrize)
                priceIndex = newPriceIndex
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)
end

m:OnNet('openCaseMenu', openCaseOpeningMenu)

m:OnNet('openDuplicataPrizeChoices', openDuplicataPrizeChoices)

m:OnNet('scanCaseMenu', function(caseType)
    IO.Debug(('%s: scan case menu'):format(m:GetName()))
    inventory.CloseInventory()

    m.PreviewCasePrizes(caseType)

    caseScanMenu:Reset()

    caseScanMenu:AddButton(i18n('mystery_case_scan')):SetIcon('scan'):on('buttonPress', function()
        m:TriggerServerCallback('scanCase', function(err, prize)
            if err then return end
            caseScanMenu:Show(false)
            m.ExitPreview()
            Wait(0)
            m.StartAnimation(caseType, prize)
            openCaseOpeningMenu(prize)
        end, caseType)
    end)

    caseScanMenu:AddButton(i18n('cancel')):SetIcon('x'):on('buttonPress', function()
        m:EmitServer("leaveCasePreviewCamera")
        caseScanMenu:Show(false)
        m.StopAnimation()
        m.ExitPreview()
    end)

    caseScanMenu:Show(true)
end)

m:OnStart(function()
    duplicataPrizeMenu = SEED.Classes.xMenu("mystery_case_duplicata_prize", i18n("case"), i18n("mystery_case_accept_duplicate"), false, false)
    caseScanMenu = SEED.Classes.xMenu("mystery_case_scan_prizes", i18n("case"), i18n("mystery_case_scan_desc"), false, false)
    caseOpeningMenu = SEED.Classes.xMenu("mystery_case_open", i18n("case"), i18n("mystery_case_open_desc"), false, false)
end)

SEED.On('playerDied', function()
    duplicataPrizeMenu:Show(false)
    caseScanMenu:Show(false)
    caseOpeningMenu:Show(false)

    m.ExitPreview()
    m.StopAnimation()
end)