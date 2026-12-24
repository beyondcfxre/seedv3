--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.HURRICANE) and not CHECK_SERVER_ID("unity_legacy") then
    return
end

local m = iAm('jobsbuilder')
local s = m.Schema('taxation')
local CFG = s:Get('cfg')

local banking = Modules.Get('banking-gta5')

m:OnStart(function()
    banking.EnsureActionsMenu(function(menu)
        menu:AddButton(i18n('taxation_pay_taxes', SEED.LocalizeCurrency(CFG.TaxAmount, 'cash', true))):SetIcon('receipt'):on('buttonPress', function()
            local bankAccount = banking.GetActionsMenuAccount()
            if not bankAccount then return end

            m:TriggerServerCallback('taxation:payTax', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                GAME.Notification(i18n('taxation_taxes_paid'))
            end, bankAccount.shortId)
        end)
    end)
end)