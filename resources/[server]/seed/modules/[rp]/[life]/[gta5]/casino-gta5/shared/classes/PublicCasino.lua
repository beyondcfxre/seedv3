--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCasino = Class.Define('PublicCasino', { extends = worldEditorMod.WorldNode, manual = true })

function PublicCasino.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'layouts.words.name',
            type = 'string',
        },
        {
            name = 'insideCoords',
            label = 'editor_label_interior_position',
            help = 'editor_help_chips_and_slot_machines_work_within_a_200_m_radius',
            type = 'vector3',
        },
        {
            name = 'chipsPedModel',
            label = 'editor_label_cashier_model',
            type = 'pedModel',
        },
        {
            name = 'chipsPedCoords',
            label = 'editor_label_cashier_position',
            type = 'vector4',
        },
        {
            name = 'rouletteTables',
            label = 'editor_label_roulette_tables',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                {
                    name = 'model',
                    label = 'editor_label_table_model',
                    type = 'objectModel',
                },
                {
                    name = 'coords',
                    label = 'editor_label_position',
                    type = 'vector3',
                },
                {
                    name = 'heading',
                    label = 'editor_label_heading',
                    help = 'editor_help_table_heading',
                    type = 'number',
                    optional = true,
                },
                {
                    name = 'pedModel',
                    label = 'editor_label_dealer_model',
                    type = 'pedModel',
                },
                {
                    name = 'pedVariation',
                    label = 'editor_label_dealer_variation',
                    type = 'number',
                    min = 1,
                },
                {
                    name = 'spawn',
                    label = 'editor_label_spawn_the_model',
                    help = 'editor_help_if_disabled_reuses_a_prop_already_present_on_the_map',
                    type = 'boolean',
                    optional = true,
                },
            },
        },
        {
            name = 'blackjackTables',
            label = 'editor_label_blackjack_tables',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                {
                    name = 'model',
                    label = 'editor_label_table_model',
                    type = 'objectModel',
                    default = 'vw_prop_casino_blckjack_01',
                    optional = true,
                },
                {
                    name = 'coords',
                    label = 'editor_label_position',
                    type = 'vector3',
                },
                {
                    name = 'heading',
                    label = 'editor_label_heading',
                    help = 'editor_help_table_heading',
                    type = 'number',
                    optional = true,
                },
                {
                    name = 'spawn',
                    label = 'editor_label_spawn_the_model',
                    help = 'editor_help_if_disabled_reuses_a_prop_already_present_on_the_map',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'pedModel',
                    label = 'editor_label_dealer_model',
                    type = 'pedModel',
                },
                {
                    name = 'pedVariation',
                    label = 'editor_label_dealer_variation',
                    type = 'number',
                    min = 1,
                },
            },
        },
        {
            name = 'holdemTables',
            label = 'editor_label_holdem_tables',
            help = 'editor_help_holdem_tables',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                {
                    name = 'model',
                    label = 'editor_label_table_model',
                    type = 'objectModel',
                    default = 'unity_holdem_table',
                },
                {
                    name = 'coords',
                    label = 'editor_label_position',
                    type = 'vector3',
                },
                {
                    name = 'heading',
                    label = 'editor_label_heading',
                    help = 'editor_help_holdem_table_heading',
                    type = 'number',
                    optional = true,
                },
                {
                    name = 'spawn',
                    label = 'editor_label_spawn_the_model',
                    help = 'editor_help_holdem_table_spawn',
                    type = 'boolean',
                    optional = true,
                },
                {
                    name = 'pedModel',
                    label = 'editor_label_dealer_model',
                    type = 'pedModel',
                    default = 's_f_y_casino_01',
                },
                {
                    name = 'pedVariation',
                    label = 'editor_label_dealer_variation',
                    type = 'number',
                    min = 1,
                    default = 1,
                },
                {
                    name = 'smallBlind',
                    label = 'editor_label_holdem_small_blind',
                    help = 'editor_help_holdem_table_stakes',
                    type = 'number',
                    min = 1,
                    optional = true,
                },
                {
                    name = 'bigBlind',
                    label = 'editor_label_holdem_big_blind',
                    help = 'editor_help_holdem_table_stakes',
                    type = 'number',
                    min = 2,
                    optional = true,
                },
                {
                    name = 'minBuyIn',
                    label = 'editor_label_holdem_min_buy_in',
                    help = 'editor_help_holdem_min_buy_in',
                    type = 'number',
                    min = 1,
                    optional = true,
                },
                {
                    name = 'maxBuyIn',
                    label = 'editor_label_holdem_max_buy_in',
                    help = 'editor_help_holdem_max_buy_in',
                    type = 'number',
                    min = 1,
                    optional = true,
                },
            },
        },
        {
            name = 'insideTrackScreens',
            label = 'editor_label_inside_track_screens',
            type = 'vector3',
            isArray = true,
            optional = true,
        },
        {
            name = 'insideTrackBigScreenCoords',
            label = 'editor_label_inside_track_giant_screen',
            help = 'editor_help_required_serves_as_the_source_of_the_race_sound',
            type = 'vector3',
        },
    }
end

function PublicCasino.GetEditorProperties()
    return {
        label = i18n('layouts.words.casino'),
        icon = 'casino',
        description = i18n('node_type_casinos_description')
    }
end

local function getCasinosManager()
    return IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('casinos') or worldEditorMod.GetNodeManager('casinos')
end

function m.GetCasino(casinoId)
    local manager = getCasinosManager()
    return manager and manager:GetNode(casinoId) or nil
end

function m.GetAllCasinos()
    local manager = getCasinosManager()
    return manager and manager:GetAllNodes() or {}
end

m.PublicCasino = PublicCasino
worldEditorMod.RegisterNodeType('casinos', PublicCasino)
