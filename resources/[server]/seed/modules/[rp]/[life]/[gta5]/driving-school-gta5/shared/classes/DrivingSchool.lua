--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')

local worldEditorMod = Modules.Get('world-editor')

local DrivingSchool = Class.Define('DrivingSchool', { extends = worldEditorMod.WorldNode, manual = true })

function DrivingSchool.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'monitor',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'vehicleSpawn',
            label = 'editor_label_vehicle_spawn',
            type = 'vector4',
        },
        {
            name = 'instructorSpawn',
            label = 'editor_label_instructor_spawn',
            type = 'vector4',
        },
        {
            name = 'licenses',
            label = 'editor_label_license',
            type = 'node',
            nodeType = 'driving-school-licenses',
            isArray = true,
        },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
    }
end

function DrivingSchool.GetEditorProperties()
    return {
        label = i18n('layouts.words.driving_school'),
        icon = 'directions_car',
        description = i18n('node_type_driving_schools_description')
    }
end

m.DrivingSchool = DrivingSchool
worldEditorMod.RegisterNodeType('driving-schools', DrivingSchool)
