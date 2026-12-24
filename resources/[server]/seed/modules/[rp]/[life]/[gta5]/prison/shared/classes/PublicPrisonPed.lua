--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

m.PED_ROLE_OPTIONS = {
    { label = 'scenery', value = 'none' },
    { label = 'editor_label_jailer', value = 'jailer' },
    { label = 'editor_label_cook', value = 'chef' },
}

local PublicPrisonPed = Class.Define('PublicPrisonPed', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPrisonPed.GetEditorFields()
    return {
        { name = 'model', label = 'model', type = 'pedModel' },
        { name = 'coords', label = 'editor_label_position', type = 'vector4' },
        { name = 'role', label = 'editor_label_role', type = 'string', options = m.PED_ROLE_OPTIONS },
        { name = 'defaultComp', label = 'editor_label_default_outfit', type = 'boolean', optional = true },
        { name = 'scenarioName', label = 'editor_label_scenario', type = 'string', optional = true },
        { name = 'animDict', label = 'editor_label_animation_dictionary', help = 'editor_help_animation_dictionary', type = 'string', optional = true },
        { name = 'animName', label = 'animation', type = 'string', optional = true },
    }
end

function PublicPrisonPed.GetEditorProperties()
    return {
        label = i18n('node_type_prison_peds_label'),
        icon = 'person',
        description = i18n('node_type_prison_peds_description')
    }
end

m.PublicPrisonPed = PublicPrisonPed
worldEditorMod.RegisterNodeType('prison-peds', PublicPrisonPed)
