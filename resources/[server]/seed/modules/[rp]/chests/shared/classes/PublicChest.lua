--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('chests')

local worldEditorMod = Modules.Get('world-editor')

local PublicChest = Class.Define('PublicChest', { extends = worldEditorMod.WorldNode, manual = true })

function PublicChest.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string' },
        { name = 'coords', label = 'editor_label_position', type = 'vector3', spawnPosition = true },
        { name = 'weight', label = 'editor_label_maximum_weight_kg', type = 'number', min = 0, default = 100.0 },
        { name = 'minDistance', label = 'editor_label_minimum_access_distance', type = 'number', optional = true, min = 0, default = 2.0 },
        { name = 'anyoneAccess', label = 'editor_label_free_opening', type = 'boolean', optional = true },
        { name = 'keyAccess', label = 'editor_label_openable_with_key', help = 'editor_help_openable_with_key', type = 'boolean', optional = true },
        {
            name = 'societies',
            label = 'editor_label_allowed_companies',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'society', label = 'society', type = 'society' },
                { name = 'grades', label = 'editor_label_allowed_ranks_withdrawal', type = 'societyGrade', isArray = true, optional = true, dependsOn = 'society' },
            },
        },
    }
end

function PublicChest:GetReach()
    return (self.minDistance and self.minDistance > 0) and self.minDistance or m:CFG().DefaultChestMinDistance
end

function PublicChest.GetEditorProperties()
    return {
        label = i18n('chest'),
        icon = 'inventory_2',
        description = i18n('node_type_chests_description')
    }
end

m.PublicChest = PublicChest
worldEditorMod.RegisterNodeType('chests', PublicChest)
