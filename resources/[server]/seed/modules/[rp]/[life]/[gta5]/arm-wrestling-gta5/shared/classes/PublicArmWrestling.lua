--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('arm-wrestling-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicArmWrestling = Class.Define('PublicArmWrestling', { extends = worldEditorMod.WorldNode, manual = true })

function PublicArmWrestling.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_table_position',
            type = 'vector3',
        },
        {
            name = 'spawn',
            label = 'editor_label_spawn_a_table',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'inverseCam',
            label = 'editor_label_invert_the_camera',
            type = 'boolean',
            optional = true,
        },
    }
end

function PublicArmWrestling.GetEditorProperties()
    return {
        label = i18n('arm_wrestling'),
        icon = 'sports_mma',
        description = i18n('node_type_arm_wrestlings_description')
    }
end

m.PublicArmWrestling = PublicArmWrestling
worldEditorMod.RegisterNodeType('arm-wrestlings', PublicArmWrestling)
