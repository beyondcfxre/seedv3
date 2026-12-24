--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobRealestate = Class.Define('JobRealestate', { extends = m.WorldJob, manual = true })

function JobRealestate.GetEditorFields()
    return m.WorldJob.MergeFields({})
end

function JobRealestate.GetEditorProperties()
    return {
        label = i18n('node_type_realestate_label'),
        icon = 'home_work',
        description = i18n('node_type_realestate_description')
    }
end

m.JobRealestate = JobRealestate
worldEditorMod.RegisterNodeType('realestate', JobRealestate)
