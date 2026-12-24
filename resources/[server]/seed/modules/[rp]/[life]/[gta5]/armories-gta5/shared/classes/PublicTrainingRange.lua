--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicTrainingRange = Class.Define('PublicTrainingRange', { extends = worldEditorMod.WorldNode, manual = true })

function PublicTrainingRange.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'layouts.words.instructor',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'possibleTargets',
            label = 'editor_label_target_slots',
            type = 'vector3',
            isArray = true,
        },
    }
end

function PublicTrainingRange.GetEditorProperties()
    return {
        label = i18n('training_range'),
        icon = 'my_location',
        description = i18n('node_type_training_ranges_description'),
        settingsLink = false
    }
end

m.PublicTrainingRange = PublicTrainingRange
worldEditorMod.RegisterNodeType('training-ranges', PublicTrainingRange)