--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'bar'
:Label(i18n('jobsbuilder_schema_bar'))
:Description 'Métier de gestion bar / boîte / club'
:Set('LockersPermissionsGroup', 'BAR')
:AddonField { type = 'zone', name = 'BarMenu', label = 'editor_label_recipe_menu', helpPrompt = { textLabel = 'access_bar_menu' } }
:AddonField { type = 'zone', name = 'DjMenu', label = 'editor_label_dj_decks', helpPrompt = { textLabel = 'access_dj_menu' } }
:AddonField { type = 'zone', name = 'Fridge', label = 'layouts.words.fridge', helpPrompt = { textLabel = 'access_fridge' } }
:AddonField {
    type = 'text_input',
    name = 'CocktailsList',
    label = 'editor_label_recipe_list',
    default = 'ct',
    infoDesc = 'Les ID des recettes à utiliser pour ce job. Séparées par des virgules.',
    maxLength = 100
}
:AddonField {
    type = 'list',
    name = 'Casino',
    label = 'editor_label_link_a_casino',
    infoDesc = 'Vous pouvez lier un casino à ce bar. (optionnel)',
    list = { 'Aucun', 'diamond_casino' },
    listValues = { 'none', 'diamond_casino' },
    svCheck = function(societyId, jobExtra)
        local casinoId = jobExtra.AddonFields['Casino']
        if casinoId == 'none' then
            return nil
        end

        local schema = m.Schema('bar')
        local jobs = schema:GetJobsActive()
        for job in pairs(jobs) do
            if societyId and job:DbGetId() == societyId then
                goto skip
            end

            if job.extra.AddonFields and job.extra.AddonFields['Casino'] and job.extra.AddonFields['Casino'] == casinoId then
                return 'casino_already_linked'
            end

            ::skip::
        end

        return nil
    end
}
:Settings {
    icon = 'local_bar',
    description = 'editor_description_cocktail_recipes_and_fridge_capacity',
    page = 'jobs.bar',
    fields = {
        {
            name = 'RecipesCategories',
            label = 'recipe_categories',
            type = 'group',
            isArray = true,
            section = 'recipes',
            fields = {
                { name = 'id', label = 'identifier', type = 'string' },
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                {
                    name = 'consumables',
                    label = 'recipes',
                    type = 'group',
                    isArray = true,
                    fields = {
                        { name = 'name', label = 'editor_label_item_produced', type = 'string' },
                        {
                            name = 'ingredients',
                            label = 'editor_label_required_ingredients',
                            type = 'group',
                            isArray = true,
                            fields = {
                                { name = 'name', label = 'editor_label_item', type = 'string' },
                                { name = 'amount', label = 'layouts.words.quantity', type = 'number', min = 1 },
                            },
                        },
                    },
                },
            },
        },
        { name = 'FRIDGE_MAX_WEIGHT', label = 'editor_label_maximum_fridge_weight', type = 'number', min = 0, section = 'layouts.words.fridge', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
        { name = 'triggerRadius', label = 'editor_label_interaction_radius_m', type = 'number', min = 0.1, section = 'editor_section_interaction' },
        { name = 'dancerPromptDistance', label = 'editor_label_dancer_prompt_distance_m', help = 'editor_help_dancer_prompt_distance', type = 'number', min = 1, max = 10, section = 'editor_section_interaction' },
    },
    migrate = function(cfg)
        local function byName(a, b)
            return a.name < b.name
        end

        local categories = {}

        for categoryId, category in pairs(cfg.RecipesCategories or {}) do
            local consumables = {}

            for itemName, recipe in pairs(category.consumables or {}) do
                local ingredients = {}

                for ingredientName, amount in pairs(recipe.ingredients or {}) do
                    ingredients[#ingredients + 1] = { name = ingredientName, amount = amount }
                end

                table.sort(ingredients, byName)

                consumables[#consumables + 1] = { name = itemName, ingredients = ingredients }
            end

            table.sort(consumables, byName)

            categories[#categories + 1] = {
                id = categoryId,
                label = category.label or categoryId,
                consumables = consumables,
            }
        end

        table.sort(categories, function(a, b)
            return a.id < b.id
        end)

        return {
            RecipesCategories = categories,
            FRIDGE_MAX_WEIGHT = cfg.FRIDGE_MAX_WEIGHT,
            triggerRadius = cfg.triggerRadius,
            dancerPromptDistance = cfg.dancerPromptDistance,
        }
    end,
}