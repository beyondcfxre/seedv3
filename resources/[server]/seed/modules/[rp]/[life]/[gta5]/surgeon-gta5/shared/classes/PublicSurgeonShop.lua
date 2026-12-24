--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('surgeon-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicSurgeonShop = Class.Define('PublicSurgeonShop', { extends = worldEditorMod.WorldNode, manual = true })

function PublicSurgeonShop.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'surgeon',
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

function PublicSurgeonShop.GetEditorProperties()
    return {
        label = i18n('node_type_surgeon_shops_label'),
        icon = 'medical_services',
        description = i18n('node_type_surgeon_shops_description')
    }
end

m.PublicSurgeonShop = PublicSurgeonShop
worldEditorMod.RegisterNodeType('surgeon-shops', PublicSurgeonShop)
