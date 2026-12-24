--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fishing-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicFishingReseller = Class.Define('PublicFishingReseller', { extends = worldEditorMod.WorldNode, manual = true })

function PublicFishingReseller.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'editor_label_fishmonger',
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

function PublicFishingReseller.GetEditorProperties()
    return {
        label = i18n('node_type_fishing_resellers_label'),
        icon = 'phishing',
        description = i18n('node_type_fishing_resellers_description')
    }
end

m.PublicFishingReseller = PublicFishingReseller
worldEditorMod.RegisterNodeType('fishing-resellers', PublicFishingReseller)
