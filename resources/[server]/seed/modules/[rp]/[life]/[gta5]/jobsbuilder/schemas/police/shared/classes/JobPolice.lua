--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local govTerritories = Modules.Get("gov-territories")

local JobPolice = Class.Define('JobPolice', { extends = m.WorldJob, manual = true })

local function territoryOptions()
    local options = {}

    for name, territory in pairs(govTerritories.GovTerritory) do
        options[#options + 1] = { label = govTerritories.GovTerritoryLabels[territory] or name, value = territory }
    end

    table.sort(options, function(a, b)
        return a.value < b.value
    end)

    return options
end

local PRISON_POWER_OPTIONS <const> = {
    { label = "none", value = 0 },
    { label = "editor_option_prison_power_staff", value = 1 },
    { label = "editor_option_prison_power_allowed", value = 2 },
}

function JobPolice.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "territories",
            label = "editor_label_police_territories",
            help = "editor_help_police_territories",
            type = "number",
            options = territoryOptions(),
            isArray = true,
            optional = true,
            section = "editor_section_jurisdiction",
        },
        {
            name = "federal",
            label = "editor_label_police_federal",
            help = "editor_help_police_federal",
            type = "boolean",
            optional = true,
            section = "editor_section_jurisdiction",
        },
        {
            name = "realPolice",
            label = "editor_label_police_real_police",
            help = "editor_help_police_real_police",
            type = "boolean",
            optional = true,
            section = "editor_section_jurisdiction",
        },
        {
            name = "prisonPower",
            label = "editor_label_police_prison_power",
            help = "editor_help_police_prison_power",
            type = "number",
            options = PRISON_POWER_OPTIONS,
            optional = true,
            section = "editor_section_jurisdiction",
        },
        {
            name = "armories",
            label = "gun_shops",
            type = "node",
            nodeType = "armories",
            isArray = true,
            optional = true,
            section = "editor_section_equipment",
        },
        {
            name = "casingsAnalyzeLab",
            label = "editor_label_evidence_analysis_zone",
            type = "vector3",
            optional = true,
            section = "editor_section_investigation",
        },
        {
            name = "bodycamTerminals",
            label = "editor_label_bodycam_terminals",
            help = "editor_help_bodycam_terminals",
            type = "vector3",
            isArray = true,
            optional = true,
            section = "editor_section_investigation",
        },
        {
            name = "bodycamArchive",
            label = "editor_label_police_bodycam_archive",
            help = "editor_help_police_bodycam_archive",
            type = "string",
            optional = true,
            section = "editor_section_investigation",
        },
        {
            name = "helicopterModel",
            label = "editor_label_helicopter_model",
            type = "vehicleModel",
            optional = true,
            section = "editor_section_helicopter",
        },
        {
            name = "helicopterLivery",
            label = "editor_label_helicopter_livery",
            type = "vehicleLivery",
            dependsOn = "helicopterModel",
            optional = true,
            default = 0,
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

function JobPolice.GetEditorProperties()
    return {
        label = i18n('node_type_police_label'),
        icon = 'local_police',
        description = i18n('node_type_police_description')
    }
end

function JobPolice:CoversTerritory(territory)
    for i = 1, #self.territories do
        if self.territories[i] == territory then
            return true
        end
    end

    return false
end

function JobPolice:SharesTerritory(other)
    for i = 1, #other.territories do
        if self:CoversTerritory(other.territories[i]) then
            return true
        end
    end

    return false
end

local function isAccessRestricted()
    return true
end

function JobPolice:BindArmoriesAccess()
    local job = self

    local function canInteract(_, ...)
        return job:IsArmoryUser(...)
    end

    for i = 1, #self.armories do
        local armory = self.armories[i]
        armory.IsAccessRestricted = isAccessRestricted
        armory.CanInteract = canInteract
    end
end

m.JobPolice = JobPolice
worldEditorMod.RegisterNodeType('police', JobPolice)
