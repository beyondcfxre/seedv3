--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobFirefighter = Class.Define('JobFirefighter', { extends = m.WorldJob, manual = true })

function JobFirefighter.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "alarmStations",
            label = "editor_label_fire_station_alarms",
            type = "vector3",
            isArray = true,
            section = "editor_section_fire_station",
        },
        {
            name = "employeeBillPercentage",
            label = "editor_label_employee_share_per_invoice_pct",
            type = "number",
            optional = true,
            default = 0,
            min = 0,
            max = 100,
            section = "editor_section_invoices",
        },
    })
end

function JobFirefighter.GetEditorProperties()
    return {
        label = i18n('node_type_firefighter_label'),
        icon = 'local_fire_department',
        description = i18n('node_type_firefighter_description')
    }
end

m.JobFirefighter = JobFirefighter
worldEditorMod.RegisterNodeType('firefighter', JobFirefighter)