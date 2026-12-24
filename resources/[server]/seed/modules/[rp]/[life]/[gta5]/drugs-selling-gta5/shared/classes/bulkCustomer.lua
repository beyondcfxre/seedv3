--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local worldEditorMod <const> = Modules.Get('world-editor')

local BulkCustomer = Class.Define('BulkCustomer', { extends = worldEditorMod.WorldNode, manual = true })

local drugsMod <const> = Modules.Get('drugs-gta5')

function BulkCustomer.GetEditorFields()
    local drugOptions = {}
    for _, drug in ipairs(drugsMod:CFG().Drugs or {}) do
        drugOptions[#drugOptions + 1] = { label = drug.label, value = drug.id }
    end

    return {
        {
            name = 'name',
            label = 'layouts.words.name',
            type = 'string',
        },
        {
            name = 'model',
            label = 'model',
            type = 'pedModel',
            requestMugshot = 'mugshot',
        },
        {
            name = 'mugshot',
            label = 'layouts.words.photo',
            type = 'string',
            optional = true,
            hidden = true,
        },
        {
            name = 'drug',
            label = 'editor_label_drug',
            type = 'string',
            options = drugOptions,
        },
    }
end

function BulkCustomer.GetEditorProperties()
    return {
        label = i18n('node_type_drug_bulk_customers_label'),
        icon = 'local_pharmacy',
        description = i18n('node_type_drug_bulk_customers_description')
    }
end

m.BulkCustomer = BulkCustomer
worldEditorMod.RegisterNodeType('drug-bulk-customers', BulkCustomer, { serverOnly = true })
