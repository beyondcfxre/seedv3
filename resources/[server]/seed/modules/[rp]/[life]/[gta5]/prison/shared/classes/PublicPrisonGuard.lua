--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

local PublicPrisonGuard = Class.Define('PublicPrisonGuard', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPrisonGuard.GetEditorFields()
    return {
        {
            name = 'model',
            label = 'model',
            type = 'pedModel',
        },
        {
            name = 'coords',
            label = 'editor_label_position',
            type = 'vector4',
        },
        {
            name = 'grounded',
            label = 'on_the_ground',
            help = 'editor_help_enabled_guard_on_the_ground_with_a_pistol_disabled',
            type = 'boolean',
            optional = true,
        },
    }
end

function PublicPrisonGuard.GetEditorProperties()
    return {
        label = i18n('node_type_prison_guards_label'),
        icon = 'security',
        description = i18n('node_type_prison_guards_description')
    }
end

m.PublicPrisonGuard = PublicPrisonGuard
worldEditorMod.RegisterNodeType('prison-guards', PublicPrisonGuard)
