--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prospecting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicProspectingReseller = Class.Define('PublicProspectingReseller', { extends = worldEditorMod.WorldNode, manual = true })

function PublicProspectingReseller.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'prospecting_dealer',
            type = 'node',
            nodeType = 'npcs',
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

function PublicProspectingReseller.GetEditorProperties()
    return {
        label = i18n('node_type_prospecting_resellers_label'),
        icon = 'sell',
        description = i18n('node_type_prospecting_resellers_description')
    }
end

m.PublicProspectingReseller = PublicProspectingReseller
worldEditorMod.RegisterNodeType('prospecting-resellers', PublicProspectingReseller)
