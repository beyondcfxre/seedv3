--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicContainerHeist = Class.Define('PublicContainerHeist', { extends = worldEditorMod.WorldNode, manual = true })

function PublicContainerHeist.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_container_position',
            type = 'vector4',
        },
    }
end

function PublicContainerHeist.GetEditorProperties()
    return {
        label = i18n('container_heist'),
        icon = 'inventory_2',
        description = i18n('node_type_container_heists_description')
    }
end

m.PublicContainerHeist = PublicContainerHeist
worldEditorMod.RegisterNodeType('container-heists', PublicContainerHeist)
