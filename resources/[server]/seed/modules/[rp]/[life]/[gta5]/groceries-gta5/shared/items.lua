--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local GROCERY_ITEMS <const> = {
    { name = "eggs", label = i18n("items_eggs"), icon = "eggs", weight = 0.4, description = i18n("items_eggs_desc") },
    { name = "flour", label = i18n("items_flour"), icon = "flour", weight = 1.0, description = i18n("items_flour_desc") },
    { name = "laundry_detergent", label = i18n("items_laundry_detergent"), icon = "laundry_detergent", weight = 1.5, description = i18n("items_laundry_detergent_desc") },
    { name = "painkillers", label = i18n("items_painkillers"), icon = "painkillers", weight = 0.1, description = i18n("items_painkillers_desc") },
    { name = "deodorant", label = i18n("items_deodorant"), icon = "deodorant", weight = 0.2, description = i18n("items_deodorant_desc") },
    { name = "batteries", label = i18n("items_batteries"), icon = "batteries", weight = 0.1, description = i18n("items_batteries_desc") },
    { name = "ground_coffee", label = i18n("items_ground_coffee"), icon = "ground_coffee", weight = 0.5, description = i18n("items_ground_coffee_desc") },
    { name = "laundry_sopa", label = i18n("items_laundry_sopa"), icon = "laundry_sopa", weight = 1.5, description = i18n("items_laundry_sopa_desc") },
    { name = "lemon_cleaner", label = i18n("items_lemon_cleaner"), icon = "lemon_cleaner", weight = 1.0, description = i18n("items_lemon_cleaner_desc") },
    { name = "blox_bleach", label = i18n("items_blox_bleach"), icon = "blox_bleach", weight = 1.0, description = i18n("items_blox_bleach_desc") },
    { name = "sun_lotion_facepalm", label = i18n("items_sun_lotion_facepalm"), icon = "sun_lotion_facepalm", weight = 0.2, description = i18n("items_sun_lotion_facepalm_desc") },
    { name = "sun_lotion_veneer", label = i18n("items_sun_lotion_veneer"), icon = "sun_lotion_veneer", weight = 0.2, description = i18n("items_sun_lotion_veneer_desc") },
    { name = "perfume_le_chien", label = i18n("items_perfume_le_chien"), icon = "perfume_le_chien", weight = 0.2, description = i18n("items_perfume_le_chien_desc") },
    { name = "batteries_supercell", label = i18n("items_batteries_supercell"), icon = "batteries_supercell", weight = 0.1, description = i18n("items_batteries_supercell_desc") },
    { name = "cigarettes_redwood", label = i18n("items_cigarettes_redwood"), icon = "cigarettes_redwood", weight = 0.3, description = i18n("items_cigarettes_redwood_desc"), opens = "cigarette" },
    { name = "cigarettes_redwood_gold", label = i18n("items_cigarettes_redwood_gold"), icon = "cigarettes_redwood_gold", weight = 0.3, description = i18n("items_cigarettes_redwood_gold_desc"), opens = "cigarette" },
    { name = "cigarettes_debonaire", label = i18n("items_cigarettes_debonaire"), icon = "cigarettes_debonaire", weight = 0.3, description = i18n("items_cigarettes_debonaire_desc"), opens = "cigarette" },
    { name = "cigarettes_debonaire_menthol", label = i18n("items_cigarettes_debonaire_menthol"), icon = "cigarettes_debonaire_menthol", weight = 0.3, description = i18n("items_cigarettes_debonaire_menthol_desc"), opens = "cigarette" },
    { name = "cigarettes_cardiaque", label = i18n("items_cigarettes_cardiaque"), icon = "cigarettes_cardiaque", weight = 0.3, description = i18n("items_cigarettes_cardiaque_desc"), opens = "cigarette" },
    { name = "cigarettes_69brand", label = i18n("items_cigarettes_69brand"), icon = "cigarettes_69brand", weight = 0.3, description = i18n("items_cigarettes_69brand_desc"), opens = "cigarette" },
}

for i = 1, #GROCERY_ITEMS do
    local groceryItem = GROCERY_ITEMS[i]

    local item <const> = SEED.RegisterItem(groceryItem.name, groceryItem.label, {
        weight = groceryItem.weight,
        icon = groceryItem.icon,
        description = groceryItem.description
    })

    if IS_SERVER and groceryItem.opens then
        item:Action("use", i18n("items_action_open"), nil, function(player, invItem)
            invItem:Remove(1)
            player.character.inventory:AddItem(groceryItem.opens, { amount = 10 })
        end)
    end
end
