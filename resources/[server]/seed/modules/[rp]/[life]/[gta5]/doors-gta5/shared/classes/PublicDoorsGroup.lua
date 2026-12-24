--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDoorsGroup = Class.Define('PublicDoorsGroup', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDoorsGroup.GetEditorFields()
    local CFG = m:CFG()

    local typeOptions = {}
    for doorType = 0, m.DoorTypesNUM - 1 do
        local info = CFG.DoorTypesInfo[doorType]
        if info then
            typeOptions[#typeOptions + 1] = { label = info.name, value = doorType }
        end
    end

    return {
        {
            name = 'name',
            label = 'editor_label_group_name',
            type = 'string',
        },
        {
            name = 'coords',
            label = 'editor_label_group_center',
            type = 'vector3',
        },
        {
            name = 'societies',
            label = 'editor_label_allowed_companies',
            type = 'society',
            isArray = true,
            optional = true,
        },
        {
            name = 'tags',
            label = 'editor_label_tags_comma_separated',
            type = 'string',
            optional = true,
        },
        {
            name = 'doors',
            label = 'doors',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'type',
                    label = 'layouts.words.type',
                    type = 'number',
                    options = typeOptions,
                },
                {
                    name = 'defaultLocked',
                    label = 'editor_label_locked_by_default',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'autoLock',
                    label = 'editor_label_automatic_locking',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'object',
                    label = 'editor_label_physical_door',
                    type = 'prop',
                },
                {
                    name = 'secondaryObject',
                    label = 'editor_label_secondary_physical_door',
                    type = 'prop',
                    optional = true,
                },
                {
                    name = 'keypad',
                    label = 'editor_label_keypad',
                    type = 'string',
                    optional = true,
                },
                {
                    name = 'keypadPosition',
                    label = 'editor_label_keypad_position',
                    type = 'vector4',
                    optional = true,
                },
                {
                    name = 'unbreakable',
                    label = 'editor_label_door_unbreakable',
                    help = 'editor_help_door_unbreakable',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'breachRepairDelay',
                    label = 'editor_label_door_breach_repair_delay',
                    help = 'editor_help_door_breach_repair_delay',
                    type = 'number',
                    min = 1,
                    optional = true,
                },
            },
        },
    }
end

function PublicDoorsGroup.GetEditorProperties()
    return {
        label = i18n('door_group'),
        icon = 'door_front',
        description = i18n('node_type_doors_groups_description'),
        livePreview = false,
    }
end

m.PublicDoorsGroup = PublicDoorsGroup
worldEditorMod.RegisterNodeType('doors-groups', PublicDoorsGroup)
