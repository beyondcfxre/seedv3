--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobAmbulance = Class.Define('JobAmbulance', { extends = m.WorldJob, manual = true })

function JobAmbulance.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "hospitalInside",
            label = "editor_label_hospital_interior",
            type = "vector3",
            optional = true,
            section = "editor_section_hospital",
        },
        {
            name = "hospitalOutside",
            label = "editor_label_hospital_exterior",
            type = "vector3",
            optional = true,
            section = "editor_section_hospital",
        },
        {
            name = "healerNpc",
            label = "editor_label_hospital_healer_npc",
            help = "editor_help_hospital_healer_npc",
            type = "node",
            nodeType = "npcs",
            optional = true,
            section = "editor_section_hospital_desk",
        },
        {
            name = "pharmacyNpc",
            label = "editor_label_hospital_pharmacy_npc",
            type = "node",
            nodeType = "npcs",
            optional = true,
            section = "editor_section_hospital_desk",
        },
        {
            name = "equipmentPoint",
            label = "editor_label_hospital_equipment_point",
            help = "editor_help_hospital_equipment_point",
            type = "vector4",
            optional = true,
            section = "editor_section_equipment",
        },
        {
            name = "employeeBillPercentage",
            label = "editor_label_employee_share_per_invoice_pct",
            type = "number",
            optional = true,
            default = 0,
            min = 0,
            max = 100,
            section = "editor_section_invoices",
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
            default = 1,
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

function JobAmbulance.GetEditorProperties()
    return {
        label = i18n('node_type_ambulance_label'),
        icon = 'local_hospital',
        description = i18n('node_type_ambulance_description')
    }
end

m.JobAmbulance = JobAmbulance
worldEditorMod.RegisterNodeType('ambulance', JobAmbulance)
