--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobMechanic = Class.Define('JobMechanic', { extends = m.WorldJob, manual = true })

JobMechanic.DEFAULT_CUSTOM_MENU_RADIUS = 4.0

function JobMechanic.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "customMenus",
            label = "editor_label_customization_menus",
            type = "vector3",
            isArray = true,
            optional = true,
            section = "editor_section_customization",
        },
        {
            name = "customMenuRadius",
            label = "editor_label_zone_radius",
            type = "number",
            min = 0.5,
            max = 50,
            optional = true,
            default = JobMechanic.DEFAULT_CUSTOM_MENU_RADIUS,
            section = "editor_section_customization",
        },
    })
end

function JobMechanic.GetEditorMarkers(values)
    local markers = {}
    local radius = values.customMenuRadius or JobMechanic.DEFAULT_CUSTOM_MENU_RADIUS

    for i = 1, #(values.customMenus or {}) do
        markers[i] = { type = 'cylinder', coords = values.customMenus[i], radius = radius }
    end

    return markers
end

function JobMechanic.GetEditorProperties()
    return {
        label = i18n('node_type_mechanic_label'),
        icon = 'build',
        description = i18n('node_type_mechanic_description')
    }
end

m.JobMechanic = JobMechanic
worldEditorMod.RegisterNodeType('mechanic', JobMechanic)
