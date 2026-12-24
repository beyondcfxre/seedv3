--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobBasic = Class.Define('JobBasic', { extends = m.WorldJob, manual = true })

function JobBasic.GetEditorFields()
    return m.WorldJob.MergeFields({})
end

m.JobBasic = JobBasic
worldEditorMod.RegisterNodeType('basic', JobBasic)
