--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobTaxation = Class.Define('JobTaxation', { extends = m.WorldJob, manual = true })

function JobTaxation.GetEditorFields()
    return m.WorldJob.MergeFields({})
end

function JobTaxation.GetEditorProperties()
    return {
        label = i18n('node_type_taxation_label'),
        icon = 'account_balance',
        description = i18n('node_type_taxation_description')
    }
end

m.JobTaxation = JobTaxation
worldEditorMod.RegisterNodeType('taxation', JobTaxation)
