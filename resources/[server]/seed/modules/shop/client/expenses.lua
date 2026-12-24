--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')

local expensesMenu = nil

m:OnNet('showServerExpenses', function(data)
    if not expensesMenu then
        expensesMenu = SEED.Classes.xMenu('expenses_menu', i18n('revenue'), i18n('revenue'), true, false)
    end

    expensesMenu:Reset()

    expensesMenu:AddButton(SEED.GetLocalizedShopTokenName()):SetIcon('coins'):SetRightText(('%g €'):format(data.shopTokens))

    for rankName, amount in pairs(data.ranks) do
        expensesMenu:AddButton(rankName:upper()):SetIcon('crown'):SetRightText(('%g €'):format(amount))
    end

    expensesMenu:AddButton(i18n('total')):SetIcon('receipt'):SetRightText(('%g €'):format(data.total))

    expensesMenu:Show(true)
end)