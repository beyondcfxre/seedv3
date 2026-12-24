--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCraftingRecipe = Class.Define('PublicCraftingRecipe', { extends = worldEditorMod.WorldNode, manual = true })

function PublicCraftingRecipe.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string' },
        { name = 'description', label = 'description', type = 'string', optional = true },
        { name = 'timeSecs', label = 'editor_label_crafting_time_s', type = 'number', min = 0, optional = true, default = 0 },
        { name = 'failRate', label = 'editor_label_miss_chance_pct', type = 'number', min = 0, max = 100, optional = true, default = 0 },
        { name = 'cost', label = 'editor_label_cost', type = 'number', min = 0, optional = true, default = 0 },
        { name = 'repair', label = 'editor_label_crafting_repair', help = 'editor_help_crafting_repair', type = 'boolean', optional = true, default = false },
        {
            name = 'result',
            label = 'editor_label_result',
            type = 'group',
            fields = {
                { name = 'item', label = 'editor_label_item', type = 'item' },
                { name = 'amount', label = 'layouts.words.quantity', type = 'number', min = 1 },
            },
        },
        {
            name = 'ingredients',
            label = 'ingredients',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'item', label = 'editor_label_item', type = 'item' },
                { name = 'amount', label = 'layouts.words.quantity', type = 'number', min = 1 },
            },
        },
    }
end

function PublicCraftingRecipe.GetEditorProperties()
    return {
        label = i18n('node_type_crafting_recipes_label'),
        icon = 'menu_book',
        description = i18n('node_type_crafting_recipes_description'),
        settingsLink = false
    }
end

m.PublicCraftingRecipe = PublicCraftingRecipe
worldEditorMod.RegisterNodeType('crafting-recipes', PublicCraftingRecipe, { serverOnly = true })
