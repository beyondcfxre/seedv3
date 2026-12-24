--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("banking-gta5")

local BankActionType <const> = {
    OPENED = 1,
    DEPOSIT = 2,
    WITHDRAW = 3,
    TRANSFER_TO = 4,
    TRANSFER_FROM = 5,
    PURCHASE = 6,
    TAXATION_FINE = 7,
    PAID_TAX = 8,
    TAXATION_FINE_GAIN = 9,
    SALE = 10,
    REFUND = 11
}

local BankActionTranslated <const> = {
    [BankActionType.OPENED] = "banking_action_opened",
    [BankActionType.DEPOSIT] = "banking_action_deposit",
    [BankActionType.WITHDRAW] = "banking_action_withdraw",
    [BankActionType.TRANSFER_TO] = "banking_action_transfer_to",
    [BankActionType.TRANSFER_FROM] = "banking_action_transfer_from",
    [BankActionType.PURCHASE] = "banking_action_purchase",
    [BankActionType.TAXATION_FINE] = "banking_action_taxation_fine",
    [BankActionType.PAID_TAX] = "banking_action_paid_tax",
    [BankActionType.TAXATION_FINE_GAIN] = "banking_action_taxation_fine_gain",
    [BankActionType.SALE] = "banking_action_sale",
    [BankActionType.REFUND] = "banking_action_refund"
}

function m.TranslateAction(actionType, args)
    local msg = BankActionTranslated[actionType]

    if
        actionType == BankActionType.DEPOSIT or
        actionType == BankActionType.WITHDRAW or
        actionType == BankActionType.TRANSFER_TO or
        actionType == BankActionType.TRANSFER_FROM or
        actionType == BankActionType.PURCHASE or
        actionType == BankActionType.TAXATION_FINE or
        actionType == BankActionType.TAXATION_FINE_GAIN or
        actionType == BankActionType.PAID_TAX or
        actionType == BankActionType.SALE or
        actionType == BankActionType.REFUND
    then
        local localizedAmount = SEED.LocalizeCurrency(args[1], 'cash', true)

        if actionType == BankActionType.TRANSFER_TO or actionType == BankActionType.TRANSFER_FROM then
            msg = i18n(msg, localizedAmount, args[2])
        else
            msg = i18n(msg, localizedAmount)
        end
    elseif msg then
        msg = i18n(msg)
    end

    return msg
end

m.BankActionType = BankActionType