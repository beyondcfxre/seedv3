--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local PublicSafezone = Class.Define('PublicSafezone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicSafezone.GetEditorFields()
    return {
        { name = 'coords', label = 'editor_label_position', type = 'vector3', spawnPosition = true },
        { name = 'range', label = 'radius', type = 'number', min = 0, default = 50.0 },
        { name = 'active', label = 'editor_label_active', type = 'boolean', optional = true, default = true },
    }
end

function PublicSafezone.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.range },
    }
end

function PublicSafezone.GetEditorProperties()
    return {
        label = i18n('node_type_safezones_label'),
        icon = 'shield',
        description = i18n('node_type_safezones_description'),
        settingsLink = false
    }
end

m.PublicSafezone = PublicSafezone
worldEditorMod.RegisterNodeType('safezones', PublicSafezone)
