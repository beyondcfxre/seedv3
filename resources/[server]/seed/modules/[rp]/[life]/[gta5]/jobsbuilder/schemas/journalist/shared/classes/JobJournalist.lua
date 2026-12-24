--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobJournalist = Class.Define('JobJournalist', { extends = m.WorldJob, manual = true })

function JobJournalist.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "helicopterLivery",
            label = "editor_label_helicopter_stickers",
            type = "vehicleLivery",
            libraryContext = { model = "newsmav" },
            optional = true,
            section = "editor_section_helicopter",
        },
        {
            name = "helicopterSpawner",
            label = "editor_label_helicopter_exit_zone",
            type = "vector3",
            optional = true,
            section = "editor_section_helicopter",
        },
        {
            name = "helicopterSpawn",
            label = "editor_label_helicopter_spawn",
            type = "vector4",
            optional = true,
            section = "editor_section_helicopter",
        },
        {
            name = "helicopterDeleter",
            label = "editor_label_helicopter_storage_zone",
            type = "vector3",
            optional = true,
            section = "editor_section_helicopter",
        },
    })
end

function JobJournalist.GetEditorProperties()
    return {
        label = i18n('node_type_journalist_label'),
        icon = 'newspaper',
        description = i18n('node_type_journalist_description')
    }
end

m.JobJournalist = JobJournalist
worldEditorMod.RegisterNodeType('journalist', JobJournalist)
