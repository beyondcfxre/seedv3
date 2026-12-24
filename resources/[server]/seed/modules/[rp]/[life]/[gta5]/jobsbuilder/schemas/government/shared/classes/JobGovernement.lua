--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local govTerritories = Modules.Get('gov-territories')

local function getTerritoryOptions()
    local options = {}

    for i, label in ipairs(govTerritories.GovTerritoryLabels) do
        options[i] = { label = label, value = govTerritories.GovTerritoryList[i] }
    end

    return options
end

local JobGovernement = Class.Define('JobGovernement', { extends = m.WorldJob, manual = true })

function JobGovernement.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "craftingPositions",
            label = "editor_label_document_forging",
            help = "editor_help_locations_where_documents_can_be_forged",
            type = "vector3",
            isArray = true,
            optional = true,
            section = "documents",
        },
        {
            name = "territory",
            label = "territory",
            type = "number",
            optional = true,
            options = getTerritoryOptions(),
            section = "editor_section_jurisdiction",
        },
    })
end

function JobGovernement.GetEditorProperties()
    return {
        label = i18n('node_type_government_label'),
        icon = 'apartment',
        description = i18n('node_type_government_description')
    }
end

m.JobGovernement = JobGovernement
worldEditorMod.RegisterNodeType('government', JobGovernement)
