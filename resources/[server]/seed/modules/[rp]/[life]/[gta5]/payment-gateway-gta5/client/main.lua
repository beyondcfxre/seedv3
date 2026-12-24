--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("payment-gateway-gta5")

local isSelectingMethod

local function canManageTreasury(society)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, society.gradeId)
    if gradeIdx == -1 then
        return false
    end

    return (grade.permissions & E.SGPermissions.MANAGE_TREASURY) ~= 0
end

m.IsPaying = function()
    return isSelectingMethod
end

local ui = Modules.Get("ui")

m.OpenPaymentMenu = function(displayedPrice, creditCardAcceptedOrPaymentData, fromMenu, onPaymentMethodChosen, disablePlayerControls, skipParentOnClose, ignoreMaxCashLimit)
    local paymentData

    if type(creditCardAcceptedOrPaymentData) == "boolean" then
        paymentData = {
            creditCardAccepted = creditCardAcceptedOrPaymentData,
            societyPaymentAccepted = nil,
            billSocietyId = nil
        }
    else
        paymentData = creditCardAcceptedOrPaymentData
    end

    local amount = SEED.LocalizeCurrency(displayedPrice, 'cash', true)
    local options = {}
    local choices = {}

    local cashAccepted = (displayedPrice <= GlobalCFG.MaxCashPaymentLimit or ignoreMaxCashLimit) or not CHECK_SERVER(eServerType.HURRICANE)
    if cashAccepted then
        options[#options + 1] = { id = #options + 1, label = i18n("pay_in_cash"), icon = "banknote", detail = amount }
        choices[#options] = { method = m.Methods.CASH }
    end

    if paymentData.creditCardAccepted then
        options[#options + 1] = { id = #options + 1, label = i18n("pay_by_card"), icon = "credit-card", detail = amount }
        choices[#options] = { method = m.Methods.CREDIT_CARD }
    end

    if paymentData.societyPaymentAccepted then
        local societies = CPlayer.GetCharacterSocieties()
        for i = 1, #societies, 1 do
            local society = societies[i]

            if society.type ~= "job" or society.id == paymentData.billSocietyId or not canManageTreasury(society) then
                goto continue
            end

            options[#options + 1] = { id = #options + 1, label = i18n("payment_gateway_pay_society", society.name), icon = "building-2", detail = amount }

            choices[#options] = { method = m.Methods.SOCIETY_ACCOUNT, societyId = society.id }

            ::continue::
        end
    end

    local function finish(choice)
        isSelectingMethod = false

        if fromMenu then
            fromMenu:PauseControls(false)

            if skipParentOnClose then
                fromMenu:Show(false, true)
            end
        end

        onPaymentMethodChosen(choice and choice.method, choice and choice.societyId)
    end

    isSelectingMethod = true

    if fromMenu then
        fromMenu:PauseControls(true)
    end

    local isOpen = #options > 0 and ui.OpenRadial(options, function(id)
        finish(choices[id])
    end, {
        onClosed = function()
            finish()
        end
    })

    if not isOpen then
        finish()
    end
end
