--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobBarber = Class.Define('JobBarber', { extends = m.WorldJob, manual = true })

function JobBarber.GetEditorFields()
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

function JobBarber.GetEditorProperties()
    return {
        label = i18n('node_type_barber_label'),
        icon = 'content_cut',
        description = i18n('node_type_barber_description')
    }
end

m.JobBarber = JobBarber
worldEditorMod.RegisterNodeType('barber', JobBarber)
