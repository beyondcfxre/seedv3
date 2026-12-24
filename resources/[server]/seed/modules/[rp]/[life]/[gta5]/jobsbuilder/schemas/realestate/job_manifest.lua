--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")

local properties = Modules.Get('properties-gta5')

local function propertyTypeOptions()
    local options = {}

    for name, value in pairs(properties.PropertyType) do
        options[#options + 1] = { label = properties.PropertyTypeLabels[value] or name, value = value }
    end

    table.sort(options, function(a, b)
        return a.value < b.value
    end)

    return options
end

m.Schema "realestate"
:Label(i18n("layouts.words.real_estate_agency"))
:Description "Métier d'agent immobilier"
:Set('LockersPermissionsGroup', 'REALESTATE')
:Set('Document', { name = 'document-realestate', label = 'Justificatif de vente', icon = 'document-realestate', description = "Un justificatif de vente. Prouve que la maison est à vous, tant que le crédit ne dit pas le contraire." })
:Settings {
    icon = 'real_estate_agent',
    description = 'editor_description_selling_price_of_real_estate',
    page = 'realestate',
    fields = {
        {
            name = 'PropertiesTypesPrices',
            label = 'editor_label_price_per_property_type',
            type = 'group',
            isArray = true,
            section = 'editor_section_real_estate_agency',
            fields = {
                { name = 'type', label = 'editor_label_property_type', type = 'number', options = PROPERTY_TYPE_OPTIONS },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local prices = {}

        for _, option in ipairs(propertyTypeOptions()) do
            local price = (cfg.PropertiesTypesPrices or {})[option.value]

            if price then
                prices[#prices + 1] = { type = option.value, price = price }
            end
        end

        return { PropertiesTypesPrices = prices }
    end,
}