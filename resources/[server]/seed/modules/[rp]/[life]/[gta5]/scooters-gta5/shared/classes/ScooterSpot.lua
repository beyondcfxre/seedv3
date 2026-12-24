--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local m = iAm('scooters-gta5')

local worldEditorMod = Modules.Get('world-editor')

local ScooterSpot = Class.Define('ScooterSpot', { extends = worldEditorMod.WorldNode, manual = true })

function ScooterSpot.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string', optional = true },
        {
            name = 'coords',
            label = 'editor_label_position_the_heading_is_the_scooter_s_on_exit',
            help = 'editor_help_position_the_heading_is_the_scooter_s_on_exit',
            type = 'vector4',
            spawnPosition = true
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

function ScooterSpot.GetEditorProperties()
    return {
        label = i18n('node_type_scooter_spots_label'),
        icon = 'electric_scooter',
        description = i18n('node_type_scooter_spots_description')
    }
end

m.ScooterSpot = ScooterSpot
worldEditorMod.RegisterNodeType('scooter-spots', ScooterSpot)
