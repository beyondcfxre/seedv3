--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cayo-perico')

local worldEditorMod = Modules.Get('world-editor')

local PublicExchangeOffice = Class.Define('PublicExchangeOffice', { extends = worldEditorMod.WorldNode, manual = true })

local function getCurrencyOptions()
    local options = {}
    for id, data in pairs(GlobalCFG.Currencies or {}) do
        options[#options + 1] = { label = data.label, value = id }
    end
    return options
end

function PublicExchangeOffice.GetEditorFields()
    local currencyOptions = getCurrencyOptions()

    return {
        {
            name = 'npc',
            label = 'npcs',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'exchanges',
            label = 'editor_label_exchange_rate',
            type = 'group',
            isArray = true,
            fields = {
                { name = 'label', label = 'label', type = 'string' },
                { name = 'from', label = 'editor_label_source_currency', type = 'string', options = currencyOptions },
                { name = 'to', label = 'editor_label_target_currency', type = 'string', options = currencyOptions },
            },
        },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
    }
end

function PublicExchangeOffice.GetEditorProperties()
    return {
        label = i18n('currency_exchange'),
        icon = 'currency_exchange',
        description = i18n('node_type_currency_exchanges_description')
    }
end

m.PublicExchangeOffice = PublicExchangeOffice
worldEditorMod.RegisterNodeType('currency-exchanges', PublicExchangeOffice)
