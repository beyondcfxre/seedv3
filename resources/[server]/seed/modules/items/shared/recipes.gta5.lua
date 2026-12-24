--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local recipes = {
    { name = "recipe_agave", label = i18n("agave"), icon = "recipe_agave", description = i18n("items_recipe_agave_desc") },
    { name = "recipe_citron", label = i18n("lemon"), icon = "recipe_citron", description = i18n("items_recipe_citron_desc") },
    { name = "recipe_ice", label = i18n("ice"), icon = "recipe_ice", description = i18n("items_recipe_ice_desc") },
    { name = "recipe_olive", label = i18n("olive"), icon = "recipe_olive", description = i18n("items_recipe_olive_desc") },
    { name = "recipe_mint", label = i18n("mint"), icon = "recipe_mint", description = i18n("items_recipe_mint_desc") },
    { name = "recipe_sugar", label = i18n("sugar"), icon = "recipe_sugar", description = i18n("items_recipe_sugar_desc") },
    { name = "recipe_salt", label = i18n("salt"), icon = "recipe_salt", description = i18n("items_recipe_salt_desc") },
}

for i = 1, #recipes do
    local recipe = recipes[i]

    SEED.RegisterItem(recipe.name, recipe.label, {
        category = "consumable",
        icon = recipe.icon,
        weight = recipe.weight or 0.1,
        description = recipe.description
    })
end