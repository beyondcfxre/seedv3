--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('car-rental-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCarRental = Class.Define('PublicCarRental', { extends = worldEditorMod.WorldNode, manual = true })

function PublicCarRental.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'npcs',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'outCoords',
            label = 'editor_label_vehicle_exit_2',
            type = 'vector4',
            spawnPosition = true,
            previewModel = 'infernus',
        },
        {
            name = 'vehicles',
            label = 'layouts.words.vehicles',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'model',
                    label = 'model',
                    type = 'vehicleModel',
                },
                {
                    name = 'price',
                    label = 'layouts.words.price',
                    type = 'number',
                    min = 0,
                },
            },
        },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
    }
end

function PublicCarRental.GetEditorProperties()
    return {
        label = i18n('vehicle_rental'),
        icon = 'directions_car',
        description = i18n('node_type_car_rentals_description')
    }
end

m.PublicCarRental = PublicCarRental
worldEditorMod.RegisterNodeType('car-rentals', PublicCarRental)
