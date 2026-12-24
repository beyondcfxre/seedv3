--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicLuckyWheel = Class.Define('PublicLuckyWheel', { extends = worldEditorMod.WorldNode, manual = true })

function PublicLuckyWheel.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'layouts.words.name',
            type = 'string',
        },
        {
            name = 'coords',
            label = 'editor_label_position',
            type = 'vector3',
        },
        {
            name = 'heading',
            label = 'editor_label_heading',
            type = 'number',
            optional = true,
            default = 0.0,
        },
        {
            name = 'baseModel',
            label = 'editor_label_pedestal_model',
            type = 'objectModel',
        },
        {
            name = 'wheelModel',
            label = 'editor_label_wheel_model',
            type = 'objectModel',
        },
        {
            name = 'cooldownSeconds',
            label = 'editor_label_cooldown_seconds',
            help = 'editor_help_cooldown_seconds',
            type = 'number',
            min = 0,
        },
        {
            name = 'spinDurationMs',
            label = 'editor_label_spin_duration_ms',
            type = 'number',
            min = 500,
        },
        {
            name = 'rotationsMin',
            label = 'editor_label_full_rotations_min',
            type = 'number',
            min = 1,
        },
        {
            name = 'rotationsMax',
            label = 'editor_label_full_rotations_max',
            type = 'number',
            min = 1,
        },
        {
            name = 'segments',
            label = 'editor_label_segments',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'dropRate',
                    label = 'layouts.words.probability',
                    help = 'editor_help_the_sum_of_the_probabilities_of_all_segments_must_equal',
                    type = 'number',
                    min = 0,
                },
                {
                    name = 'itemId',
                    label = 'editor_label_item_won',
                    type = 'item',
                    optional = true,
                },
                {
                    name = 'amount',
                    label = 'layouts.words.quantity',
                    help = 'editor_help_number_of_items_or_shop_chips_won',
                    type = 'number',
                    optional = true,
                    min = 1,
                },
                {
                    name = 'shopTokens',
                    label = 'editor_label_shop_chip_reward',
                    help = 'editor_help_if_enabled_the_segment_gives_shop_chips_instead_of_an',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'vehicleModel',
                    label = 'editor_label_vehicle_won',
                    help = 'editor_help_if_set_it_takes_priority_over_the_item_and_the_chips',
                    type = 'vehicleModel',
                    optional = true,
                },
                {
                    name = 'vehicleLabel',
                    label = 'editor_label_vehicle_display_name',
                    type = 'string',
                    optional = true,
                },
            },
        },
    }
end

function PublicLuckyWheel.GetEditorProperties()
    return {
        label = i18n('node_type_lucky_wheels_label'),
        icon = 'casino',
        description = i18n('node_type_lucky_wheels_description'),
        settingsLink = false
    }
end

m.PublicLuckyWheel = PublicLuckyWheel
worldEditorMod.RegisterNodeType('lucky-wheels', PublicLuckyWheel)
