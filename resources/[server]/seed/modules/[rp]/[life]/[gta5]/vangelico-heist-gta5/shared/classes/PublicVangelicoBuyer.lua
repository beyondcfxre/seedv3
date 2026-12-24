--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicVangelicoBuyer = Class.Define('PublicVangelicoBuyer', { extends = worldEditorMod.WorldNode, manual = true })

function PublicVangelicoBuyer.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'jewelry_buyer',
            type = 'node',
            nodeType = 'npcs',
        },
    }
end

function PublicVangelicoBuyer.GetEditorProperties()
    return {
        label = i18n('jewelry_buyer'),
        icon = 'diamond',
        description = i18n('node_type_vangelico_buyers_description')
    }
end

m.PublicVangelicoBuyer = PublicVangelicoBuyer
worldEditorMod.RegisterNodeType('vangelico-buyers', PublicVangelicoBuyer)
