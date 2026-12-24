--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local worldEditorMod <const> = Modules.Get('world-editor')

local Generator = Class.Define('Generator', { extends = worldEditorMod.WorldNode, manual = true })

function Generator.GetEditorFields()
    local territoryOptions = {}
    for _, territory in ipairs(m.compatibility.GetTerritories()) do
        territoryOptions[#territoryOptions + 1] = { label = territory.label or territory.id, value = territory.id }
    end

    return {
        {
            name = 'territoryId',
            label = 'territory',
            type = 'string',
            options = territoryOptions,
        },
        {
            name = 'positions',
            label = 'editor_label_positions',
            type = 'vector4',
            isArray = true,
        },
    }
end

function Generator.GetEditorPosition(values)
    return worldEditorMod.GetPositionsCenter(values.positions)
end

function Generator.GetEditorProperties()
    return {
        label = i18n('node_type_drug_generators_label'),
        icon = 'pin_drop',
        description = i18n('node_type_drug_generators_description')
    }
end

m.Generator = Generator
worldEditorMod.RegisterNodeType('drug-generators', Generator, { serverOnly = true })
