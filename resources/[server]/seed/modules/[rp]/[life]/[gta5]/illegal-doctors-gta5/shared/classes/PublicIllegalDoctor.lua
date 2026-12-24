--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-doctors-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicIllegalDoctor = Class.Define('PublicIllegalDoctor', { extends = worldEditorMod.WorldNode, manual = true })

function PublicIllegalDoctor.GetEditorFields()
    return {
        {
            name = "npc",
            label = 'npcs',
            type = "node",
            nodeType = "npcs",
        },
        {
            name = "spawnCoords",
            label = 'editor_label_doctor_arrival_revival',
            type = "vector3",
            spawnPosition = true,
        },
        {
            name = "healPrice",
            label = 'editor_label_treatment_price',
            type = "number",
            min = 0,
            default = 3000,
        },
        {
            name = "revivePrice",
            label = 'editor_label_revival_price',
            type = "number",
            min = 0,
            default = 25000,
        },
        {
            name = "medicModel",
            label = 'editor_label_doctor_model_revival',
            type = "pedModel",
            default = "S_M_M_Doctor_01",
        },
        {
            name = "cprPumpDuration",
            label = 'editor_label_cpr_duration_ms',
            type = "number",
            min = 0,
            default = 8000,
        },
    }
end

function PublicIllegalDoctor.GetEditorProperties()
    return {
        label = i18n('node_type_illegal_doctors_label'),
        icon = "medical_services",
        description = i18n('node_type_illegal_doctors_description')
    }
end

m.PublicIllegalDoctor = PublicIllegalDoctor
worldEditorMod.RegisterNodeType("illegal-doctors", PublicIllegalDoctor)
