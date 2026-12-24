--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('delivery')
local CFG = s:Get('cfg')

local eco = Modules.Get('economy')

local lastJob = nil

local buyMenuCard = nil
local buyCardButton = nil

function s.OpenBuyMenu(node)
    lastJob = node

    if buyCardButton then
        buyCardButton:SetRightText(eco.SLA(CFG.VisitCardPrice, eco.AT.MIXED, 'cash', true))
    end

    buyMenuCard:Show(true)
end

m:OnStart(function()
    buyMenuCard = SEED.Classes.xMenu('delivery_buy_card_menu', i18nU("delivery_menu_card_title"), i18nU("delivery_menu_desc"), true, true)

    local cardData = {
        firstName = '',
        lastName = '',
        gradeName = '',
        colorRGB = { r = 0, g = 0, b = 0 },
        societyName = '',
        phoneNumber = 0,
        logoUrl = ''
    }

    local firstNameInput = buyMenuCard:AddInput(i18nU('firstname'), cardData.firstName):SetIcon('user'):SetMaxLength(32):SetMinLength(1)
    firstNameInput:on('inputChange', function(value)
        cardData.firstName = value
    end)

    local lastNameInput = buyMenuCard:AddInput(i18nU('lastname'), cardData.lastName):SetIcon('user'):SetMaxLength(32):SetMinLength(1)
    lastNameInput:on('inputChange', function(value)
        cardData.lastName = value
    end)

    local gradeNameInput = buyMenuCard:AddInput(i18n('layouts.words.rank_name'), cardData.gradeName):SetIcon('award'):SetMaxLength(32):SetMinLength(1)
    gradeNameInput:on('inputChange', function(value)
        cardData.gradeName = value
    end)

    local rgbColorBtn = buyMenuCard:AddButton(i18nU('color')):SetIcon('palette')
    rgbColorBtn:SetRightText("#000000")
    rgbColorBtn:AddColorPicker()
    rgbColorBtn:on('colorUpdated', function(color)
        cardData.colorRGB = { r = color.r, g = color.g, b = color.b }
        rgbColorBtn:SetRightText(string.format("#%02X%02X%02X", color.r, color.g, color.b))
    end)

    local societyNameInput = buyMenuCard:AddInput(i18n('society_name'), cardData.societyName):SetIcon('building-2'):SetMaxLength(32):SetMinLength(1)
    societyNameInput:on('inputChange', function(value)
        cardData.societyName = value
    end)

    local phoneNumberInput = buyMenuCard:AddInput(i18n('phone_number'), cardData.phoneNumber):SetIcon('phone')
    phoneNumberInput:on('inputChange', function(value)
        local phoneNumber = tonumber(value)

        if not phoneNumber or not Utils.IsValidInputPhoneNumber(phoneNumber) then
            phoneNumberInput:SetValue(cardData.phoneNumber)
            return
        end

        cardData.phoneNumber = phoneNumber
    end)

    local logoUrlInput = buyMenuCard:AddInput(i18n('logo_link'), cardData.logoUrl, "https://i.ibb.co/gPknNXJ/exemple.png", i18n('img_link')):SetIcon('image')
    logoUrlInput:on('inputChange', function(value)
        if not Utils.IsValidMediaUrl(value) then
            GAME.Notification(i18nU('invalid_link'))
            logoUrlInput:SetValue(cardData.logoUrl)
            return
        end

        cardData.logoUrl = value
    end)

    do
        buyCardButton = buyMenuCard:AddButton(i18nU('buy')):SetIcon('shopping-cart')
        buyCardButton:on("buttonPress", function()
            if cardData.firstName == '' or cardData.lastName == '' or cardData.societyName == '' or cardData.phoneNumber == '' or cardData.logoUrl == '' then
                GAME.Notification(i18nU('invalid_card'))
                return
            end

            local inputBox = SEED.Classes.InputBox(('%s :'):format(i18nU('amount')), { type = 'number', minCharacters = 1, maxCharacters = 5, placeholder = "10" })
            inputBox:on('confirmed', function(result)
                inputBox:Close()
                if not result or result < 0 then
                    GAME.Notification(i18nU('invalid_amount'))
                    return
                end

                m:TriggerServerCallback("delivery:buyCard", function(err)
                    if err then
                        local errorLabel = s.Errors[err]

                        if errorLabel then
                            GAME.Notification(i18nU(errorLabel))
                        end

                        return
                    end

                    GAME.Notification(i18nU('buy_card'))
                end, lastJob.societyId, cardData, result)
            end)
        end)
    end

end)
