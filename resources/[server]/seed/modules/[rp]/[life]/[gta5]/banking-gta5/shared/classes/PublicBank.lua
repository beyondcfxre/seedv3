--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banking-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicBank = Class.Define('PublicBank', { extends = worldEditorMod.WorldNode, manual = true })

function PublicBank.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_bank_position',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'isMain',
            label = 'layouts.words.central_bank',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'interactionDistance',
            label = 'editor_label_interaction_distance_m',
            type = 'number',
            optional = true,
            min = 0.5,
            max = 10.0,
            default = 4.0,
        },
        {
            name = 'advisors',
            label = 'editor_label_advisors',
            type = 'node',
            nodeType = 'npcs',
            isArray = true,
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

function PublicBank.GetEditorProperties()
    return {
        label = i18n('layouts.words.bank'),
        icon = 'account_balance',
        description = i18n('node_type_banks_description')
    }
end

m.PublicBank = PublicBank
worldEditorMod.RegisterNodeType('banks', PublicBank)
