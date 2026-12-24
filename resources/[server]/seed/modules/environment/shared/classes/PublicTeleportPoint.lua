--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local PublicTeleportPoint = Class.Define('PublicTeleportPoint', { extends = worldEditorMod.WorldNode, manual = true })

function PublicTeleportPoint.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string', optional = true },
        { name = 'entryCoords', label = 'editor_label_entrance', type = 'vector3', spawnPosition = true },
        { name = 'exitCoords', label = 'layouts.words.exit', type = 'vector3' },
        { name = 'withVehicles', label = 'editor_label_allow_vehicles', type = 'boolean', optional = true },
        {
            name = 'onewayIdx',
            label = 'editor_label_one_way',
            type = 'number',
            optional = true,
            options = {
                { label = 'editor_label_entrance_only', value = 1 },
                { label = 'editor_label_exit_only', value = 2 },
            },
        },
    }
end

function PublicTeleportPoint.GetEditorProperties()
    return {
        label = i18n('node_type_teleport_points_label'),
        icon = 'transfer_within_a_station',
        description = i18n('node_type_teleport_points_description'),
        settingsLink = false
    }
end

m.PublicTeleportPoint = PublicTeleportPoint
worldEditorMod.RegisterNodeType('teleport-points', PublicTeleportPoint)
