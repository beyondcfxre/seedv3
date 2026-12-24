--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('diving-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDivingReseller = Class.Define('PublicDivingReseller', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDivingReseller.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'editor_label_antique_dealer',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
    }
end

function PublicDivingReseller.GetEditorProperties()
    return {
        label = i18n('node_type_diving_resellers_label'),
        icon = 'diamond',
        description = i18n('node_type_diving_resellers_description')
    }
end

m.PublicDivingReseller = PublicDivingReseller
worldEditorMod.RegisterNodeType('diving-resellers', PublicDivingReseller)
