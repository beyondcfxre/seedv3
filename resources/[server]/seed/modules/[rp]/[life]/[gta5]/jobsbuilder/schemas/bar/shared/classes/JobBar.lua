--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local function getCocktailCategoryOptions()
    local options = {}

    local schema = m.SchemaManager:Get('bar')
    local cfg = schema and schema:Get('cfg')

    for _, category in ipairs((cfg and cfg.RecipesCategories) or {}) do
        options[#options + 1] = { label = category.label or category.id, value = category.id }
    end

    return options
end

local JobBar = Class.Define('JobBar', { extends = m.WorldJob, manual = true })

JobBar.DEFAULT_CO2_INTERVAL_S = DEV and 5 or 300

function JobBar.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "barMenu",
            label = "editor_label_recipe_menu_zone",
            type = "vector3",
            optional = true,
            section = "recipes",
        },
        {
            name = "recipes",
            label = "recipes",
            type = "craftingRecipe",
            isArray = true,
            optional = true,
            section = "recipes",
        },
        {
            name = "cocktails",
            label = "recipe_categories",
            type = "string",
            isArray = true,
            optional = true,
            options = getCocktailCategoryOptions(),
            section = "recipes",
        },
        {
            name = "fridge",
            label = "editor_label_fridge_zone",
            type = "vector3",
            optional = true,
            section = "recipes",
        },
        {
            name = "djMenu",
            label = "editor_label_dj_decks_zone",
            type = "vector3",
            optional = true,
            section = "editor_section_ambience",
        },
        {
            name = "confettiZone",
            label = "editor_label_confetti_zone",
            help = "editor_help_confetti_zone",
            type = "vector3",
            isArray = true,
            minItems = 3,
            optional = true,
            section = "editor_section_ambience",
        },
        {
            name = "co2Interval",
            label = "editor_label_co2_cannon_interval_s",
            help = "editor_help_co2_cannon_interval",
            type = "number",
            min = 1,
            max = 86400,
            optional = true,
            default = JobBar.DEFAULT_CO2_INTERVAL_S,
            section = "editor_section_ambience",
        },
        {
            name = "privateBooths",
            label = "editor_label_private_booths",
            help = "editor_help_private_booths",
            type = "node",
            nodeType = "private-booths",
            isArray = true,
            optional = true,
            section = "editor_section_entertainment",
        },
        {
            name = "privatePoles",
            label = "editor_label_private_poles",
            help = "editor_help_private_poles",
            type = "node",
            nodeType = "private-poles",
            isArray = true,
            optional = true,
            section = "editor_section_entertainment",
        },
        {
            name = "casino",
            label = "editor_label_link_a_casino",
            type = "casino",
            optional = true,
            section = "editor_section_entertainment",
        },
    })
end

function JobBar.GetEditorMarkers(values)
    return {
        { type = 'polygon', points = values.confettiZone },
    }
end

function JobBar.GetEditorProperties()
    return {
        label = i18n('node_type_bar_label'),
        icon = 'local_bar',
        description = i18n('node_type_bar_description')
    }
end

m.JobBar = JobBar
worldEditorMod.RegisterNodeType('bar', JobBar)
