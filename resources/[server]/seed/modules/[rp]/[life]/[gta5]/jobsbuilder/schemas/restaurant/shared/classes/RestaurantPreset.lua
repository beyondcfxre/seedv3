--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local RestaurantPreset = Class.Define('RestaurantPreset', { extends = worldEditorMod.WorldNode, manual = true })

function RestaurantPreset.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'preset_name',
            type = 'string',
        },
        {
            name = 'recipes',
            label = 'recipes',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'recipeType',
                    label = 'editor_label_recipe_type',
                    type = 'number',
                    options = {
                        { label = 'food', value = m.RecipesTypes.EAT },
                        { label = 'editor_label_drink', value = m.RecipesTypes.DRINK },
                    },
                },
                {
                    name = 'name',
                    label = 'editor_label_display_name',
                    type = 'string',
                },
                {
                    name = 'producedItem',
                    label = 'editor_label_item_produced',
                    type = 'item',
                },
                {
                    name = 'neededItems',
                    label = 'editor_label_required_ingredients',
                    type = 'group',
                    isArray = true,
                    fields = {
                        {
                            name = 'name',
                            label = 'editor_label_item',
                            type = 'item',
                        },
                        {
                            name = 'amount',
                            label = 'layouts.words.quantity',
                            type = 'number',
                            min = 1,
                        },
                    },
                },
            },
        },
    }
end

function RestaurantPreset.GetEditorProperties()
    return {
        label = i18n('recipe_preset'),
        icon = 'restaurant_menu',
        description = i18n('node_type_restaurant_presets_description')
    }
end

function RestaurantPreset:GetRecipe(producedItem)
    for i = 1, #self.recipes do
        if self.recipes[i].producedItem == producedItem then
            return self.recipes[i]
        end
    end

    return nil
end

m.RestaurantPreset = RestaurantPreset
worldEditorMod.RegisterNodeType('restaurant-presets', RestaurantPreset)
