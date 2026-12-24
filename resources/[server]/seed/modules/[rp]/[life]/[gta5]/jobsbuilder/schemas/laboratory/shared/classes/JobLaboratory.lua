--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobLaboratory = Class.Define('JobLaboratory', { extends = m.WorldJob, manual = true })

function JobLaboratory.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "dnaSequencer",
            label = "editor_label_dna_sequencer",
            type = "vector3",
            optional = true,
            section = "editor_section_devices",
        },
    })
end

function JobLaboratory.GetEditorProperties()
    return {
        label = i18n('node_type_laboratory_label'),
        icon = 'science',
        description = i18n('node_type_laboratory_description')
    }
end

m.JobLaboratory = JobLaboratory
worldEditorMod.RegisterNodeType('laboratory', JobLaboratory)
