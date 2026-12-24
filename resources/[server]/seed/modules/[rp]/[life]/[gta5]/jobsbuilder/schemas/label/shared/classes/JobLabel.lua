--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobLabel = Class.Define('JobLabel', { extends = m.WorldJob, manual = true })

function JobLabel.GetEditorFields()
    return m.WorldJob.MergeFields({})
end

function JobLabel.GetEditorProperties()
    return {
        label = i18n('node_type_label_label'),
        icon = 'library_music',
        description = i18n('node_type_label_description')
    }
end

m.JobLabel = JobLabel
worldEditorMod.RegisterNodeType('label', JobLabel)
