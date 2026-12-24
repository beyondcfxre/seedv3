--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local function getUiCurrencies()
    local currencies = {}

    for name, currency in pairs(GlobalCFG.Currencies) do
        currencies[name] = {
            symbol = currency.symbol,
            localeDivisor = currency.localeDivisor
        }
    end

    return currencies
end

m:On('ready', function()
    m.SendHud({
        action = 'ui_setCurrencies',
        digitGroupingSymbol = i18n('locale_digit_grouping_symbol'),
        currencies = getUiCurrencies()
    })
end)
