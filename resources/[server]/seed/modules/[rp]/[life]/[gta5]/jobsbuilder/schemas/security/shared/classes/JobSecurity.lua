--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobSecurity = Class.Define('JobSecurity', { extends = m.WorldJob, manual = true })

function JobSecurity.GetEditorFields()
    return m.WorldJob.MergeFields({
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

function JobSecurity.GetEditorProperties()
    return {
        label = i18n('node_type_security_label'),
        icon = 'security',
        description = i18n('node_type_security_description')
    }
end

local function isAccessRestricted()
    return true
end

function JobSecurity:BindArmoriesAccess()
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

m.JobSecurity = JobSecurity
worldEditorMod.RegisterNodeType('security', JobSecurity)
