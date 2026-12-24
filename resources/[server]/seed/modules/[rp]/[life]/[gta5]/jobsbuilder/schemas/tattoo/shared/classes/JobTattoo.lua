--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobTattoo = Class.Define('JobTattoo', { extends = m.WorldJob, manual = true })

function JobTattoo.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "chairs",
            label = "editor_label_chairs",
            type = "vector4",
            isArray = true,
            optional = true,
            section = "editor_section_salon",
        },
    })
end

function JobTattoo.GetEditorProperties()
    return {
        label = i18n('node_type_tattoo_label'),
        icon = 'gesture',
        description = i18n('node_type_tattoo_description')
    }
end

m.JobTattoo = JobTattoo
worldEditorMod.RegisterNodeType('tattoo', JobTattoo)
