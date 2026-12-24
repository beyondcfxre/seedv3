--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')

local worldEditorMod = Modules.Get('world-editor')

local DrivingLicense = Class.Define('DrivingLicense', { extends = worldEditorMod.WorldNode, manual = true })

function DrivingLicense.GetEditorFields()
    return {
        {
            name = 'licenseType',
            label = 'identifier',
            type = 'string',
        },
        {
            name = 'label',
            label = 'editor_label_display_name',
            type = 'string',
        },
        {
            name = 'price',
            label = 'layouts.words.price',
            type = 'number',
            min = 0,
        },
        {
            name = 'vehicleModel',
            label = 'vehicle',
            type = 'vehicleModel',
        },
        {
            name = 'instructorModel',
            label = 'editor_label_instructor_model',
            type = 'pedModel',
        },
        {
            name = 'path',
            label = 'editor_label_route',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'coords',
                    label = 'editor_label_waypoint',
                    type = 'vector3',
                },
                {
                    name = 'maxSpeed',
                    label = 'editor_label_max_speed',
                    type = 'number',
                    min = 0,
                },
            },
        },
    }
end

function DrivingLicense.GetEditorProperties()
    return {
        label = i18n('layouts.words.license'),
        icon = 'badge',
        description = i18n('node_type_driving_school_licenses_description')
    }
end

m.DrivingLicense = DrivingLicense
worldEditorMod.RegisterNodeType('driving-school-licenses', DrivingLicense)
