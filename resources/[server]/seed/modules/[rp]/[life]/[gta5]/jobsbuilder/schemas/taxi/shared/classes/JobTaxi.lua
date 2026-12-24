--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobTaxi = Class.Define('JobTaxi', { extends = m.WorldJob, manual = true })

function JobTaxi.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "employeeRideRewardPercentage",
            label = "editor_label_employee_share_on_rides_pct",
            type = "number",
            default = 0,
            min = 0,
            max = 100,
            section = "editor_section_rides",
        },
    })
end

function JobTaxi.GetEditorProperties()
    return {
        label = i18n('node_type_taxi_label'),
        icon = 'local_taxi',
        description = i18n('node_type_taxi_description')
    }
end

m.JobTaxi = JobTaxi
worldEditorMod.RegisterNodeType('taxi', JobTaxi)
