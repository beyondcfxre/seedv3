--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('farming')

local worldEditorMod = Modules.Get('world-editor')

local CFG = m:CFG()

local function getTypeOptions()
    local options = {}
    for typeId, typeLabel in pairs(m.Types) do
        options[#options + 1] = { label = typeLabel, value = typeId }
    end
    return options
end

local function getSchemaOptions()
    local options = {}
    for schemaId, schemaName in pairs(m.Schemas) do
        options[#options + 1] = { label = schemaName, value = schemaId }
    end
    return options
end

local function getCurrencyOptions()
    return {
        { label = 'editor_label_none_2', value = '' },
        { label = 'layouts.words.bank', value = 'bank' },
        { label = 'editor_label_cash', value = 'cash' },
    }
end

local function getEmployeeRewardCutOptions()
    local options = {}
    for percent = 0, 100, 5 do
        options[#options + 1] = { label = ('%u%%'):format(percent), value = percent }
    end
    return options
end

local PublicFarm = Class.Define('PublicFarm', { extends = worldEditorMod.WorldNode, manual = true })

function PublicFarm.GetEditorFields()
    return {
        { name = 'name', label = 'identifier', type = 'string' },
        { name = 'type', label = 'layouts.words.type', type = 'number', options = getTypeOptions() },
        { name = 'zoneLabel', label = 'editor_label_zone_name', type = 'string' },
        { name = 'helpLabel', label = 'editor_label_help_text', type = 'string' },
        { name = 'marker', label = 'marker', type = 'boolean' },
        { name = 'whitelistedJob', label = 'editor_label_linked_company', type = 'job', optional = true },
        { name = 'forcePublic', label = 'editor_label_force_public_access', type = 'boolean', optional = true },
        { name = 'schema', label = 'editor_label_schema', type = 'number', options = getSchemaOptions() },
        { name = 'dailyRewardLimit', label = 'editor_label_daily_gain_limit', type = 'number', min = 0 },
        { name = 'coords', label = 'editor_label_positions', type = 'vector3', isArray = true },
        { name = 'staticCoords', label = 'editor_label_fixed_points', type = 'boolean', optional = true },
        { name = 'radius', label = 'editor_label_point_size', type = 'number', optional = true, min = m.MinFarmRadius, max = m.MaxFarmRadius },
        {
            name = 'itemsNeeded',
            label = 'editor_label_required_items',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'name', label = 'editor_label_item', type = 'item' },
                { name = 'amount', label = 'layouts.words.quantity', type = 'number', min = 1 },
            },
        },
        { name = 'processAll', label = 'editor_label_process_sell_everything', type = 'boolean' },
        {
            name = 'itemsReward',
            label = 'editor_label_items_won',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'name', label = 'editor_label_item', type = 'item' },
                { name = 'minAmount', label = 'editor_label_minimum', type = 'number', min = 0 },
                { name = 'maxAmount', label = 'editor_label_maximum', type = 'number', min = 0 },
                { name = 'dropRate', label = 'editor_label_drop_rate_pct', type = 'number', min = 0, max = 100 },
            },
        },
        { name = 'currencyReward', label = 'editor_label_currency_earned', type = 'string', optional = true, options = getCurrencyOptions() },
        { name = 'minReward', label = 'editor_label_minimum_gain', type = 'number', optional = true, min = 0 },
        { name = 'maxReward', label = 'editor_label_maximum_gain', type = 'number', optional = true, min = 0 },
        { name = 'employeeRewardDistribution', label = 'editor_label_employee_share', type = 'number', optional = true, default = m.DefaultEmployeeRewardCut, options = getEmployeeRewardCutOptions() },
        { name = 'ped', label = 'npcs', type = 'node', nodeType = 'npcs', optional = true },
        { name = 'blip', label = 'blip', type = 'node', nodeType = 'blips', optional = true },
    }
end

function PublicFarm.GetEditorPosition(values)
    return worldEditorMod.GetPositionsCenter(values.coords)
end

function PublicFarm.GetEditorProperties()
    return {
        label = i18n('node_type_farms_label'),
        icon = 'agriculture',
        description = i18n('node_type_farms_description')
    }
end

m.PublicFarm = PublicFarm
worldEditorMod.RegisterNodeType('farms', PublicFarm)
