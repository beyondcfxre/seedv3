--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('payment-gateway-gta5')

if not m then
    return
end

local Methods <const> = m.Methods or {
    CASH = 1,
    CREDIT_CARD = 2,
    SOCIETY_ACCOUNT = 3,
    DIRTY = 4,
}

m.Methods = Methods

local SGP <const> = E.SGPermissions

function m.Charge(player, amount, method, options)
    if not player then
        return false, 'generic_error'
    end

    amount = math.floor(tonumber(amount) or 0)

    if not (amount >= 1 and amount <= 0xFFFFFFFF) then
        return false, 'billing_error_invalid_amount'
    end

    options = options or {}

    if method == Methods.SOCIETY_ACCOUNT then
        local societyModule = Modules.Get('society')
        local societyId = options.societyId
        local character = player:GetCharacter()

        if not societyModule or not societyId or not character then
            return false, 'billing_error_no_bank_account'
        end

        if not societyModule.HasGradePermission(character, societyId, SGP.MANAGE_TREASURY) then
            return false, 'society_error_missing_permission'
        end

        if not societyModule.RemoveTreasury(societyId, amount, options.reason or 'payment') then
            return false, 'billing_error_not_enough_money'
        end

        return true
    end

    if method == Methods.DIRTY then
        if player:HasEnoughCurrency('black_cash', amount) then
            return player:RemoveCurrency('black_cash', amount, options.reason or 'payment')
        end

        if player:GetItemCount('black_cash') >= amount then
            return player:RemoveItem('black_cash', amount)
        end

        return false, 'billing_error_not_enough_money'
    end

    if method == Methods.CREDIT_CARD then
        local banking = Modules.Get('banking-gta5')

        if banking and banking.ChargeCard then
            return banking.ChargeCard(player, amount, options.label or options.societyName, options.reason)
        end
    end

    if not player:HasEnoughCurrency('cash', amount) then
        return false, 'billing_error_not_enough_money'
    end

    return player:RemoveCurrency('cash', amount, options.reason or 'payment')
end

function m.CanPay(player, amount, method)
    amount = math.floor(tonumber(amount) or 0)

    if not (amount >= 1 and amount <= 0xFFFFFFFF) then
        return false
    end

    if method == Methods.DIRTY then
        return player:HasEnoughCurrency('black_cash', amount) or player:GetItemCount('black_cash') >= amount
    end

    if method == Methods.SOCIETY_ACCOUNT then
        return true
    end

    if method == Methods.CREDIT_CARD then
        local banking = Modules.Get('banking-gta5')
        local character = player:GetCharacter()
        local account = banking and banking.GetCharacterMainAccount and character and banking.GetCharacterMainAccount(character.id)

        if account then
            return not account.locked and banking.GetBalance(account) >= amount
        end
    end

    return player:HasEnoughCurrency('cash', amount)
end

function m.CreditSociety(societyId, amount, reason)
    local societyModule = Modules.Get('society')

    if not societyModule or not societyModule.AddTreasury then
        return false
    end

    return societyModule.AddTreasury(societyId, amount, reason or 'payment') ~= nil
end

m.Server = m.Server or {}
m.Server.Charge = m.Charge
m.Server.CanPay = m.CanPay
m.Server.CreditSociety = m.CreditSociety

exports('charge', m.Charge)
