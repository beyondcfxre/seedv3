--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local PublicElevator = Class.Define('PublicElevator', { extends = worldEditorMod.WorldNode, manual = true })

function PublicElevator.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string', optional = true },
        {
            name = 'floors',
            label = 'floors',
            type = 'group',
            isArray = true,
            fields = {
                { name = 'label', label = 'layouts.words.name', type = 'string' },
                { name = 'coords', label = 'editor_label_position', type = 'vector3' },
            },
        },
    }
end

function PublicElevator.GetEditorProperties()
    return {
        label = i18n('elevator'),
        icon = 'elevator',
        description = i18n('node_type_elevators_description'),
        settingsLink = false
    }
end

m.PublicElevator = PublicElevator
worldEditorMod.RegisterNodeType('elevators', PublicElevator)
