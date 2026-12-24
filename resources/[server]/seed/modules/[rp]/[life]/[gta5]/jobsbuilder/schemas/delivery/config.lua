--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}
SetSchemaCFG('delivery', CFG)

CFG.VisitCard = { price = 100 }

CFG.FeeBase = 5000
CFG.FeePerKm = 500
CFG.MaxLines = 10
CFG.MaxQuantity = 9999
CFG.MaxWeight = 1000
CFG.MaxActiveOrders = 3
CFG.MaxAssignedOrders = 3
CFG.OrderTimeoutMinutes = 20
CFG.CargoFloorHeight = 0.55

CFG.Items = {
    { name = "radio", label = "Radio", price = 500, isUnique = true },
    { name = "iphone", label = "uPhone", price = 2500, isUnique = true },
    { name = "diving_mask", label = "Masque de plongée", price = 12000 },
    { name = "boombox", label = i18n('boombox'), price = 4000 },
    { name = "cups", label = 'Gobelets', price = 250 },
    { name = "hair_tie", label = 'Pince à cheveux', price = 700 },
    { name = "printer_paper", label = 'Papier à imprimer', price = 250 },
    { name = "blank_bill", label = 'Facture vide', price = 150 },

    { name = "fishingrod", label = "Canne à pêche", price = 800 },
    { name = "fishingbait", label = "Appât", price = 25 },

    { name = 'repairkit', label = 'Repairkit', price = 3000 },
    { name = 'burglary_alarm', price = 1500 },

    { name = 'cs_bread', price = 30 },
    { name = 'cs_water', price = 20 },

    { name = 'cs_burger', price = 150 },
    { name = 'cs_brioche', price = 100 },
    { name = 'cs_pasta', price = 150 },
    { name = 'cs_pizza', price = 150 },
    { name = 'cs_chicken', price = 150 },
    { name = 'cs_salad', price = 150 },
    { name = 'cs_apple_turnover', price = 100 },
    { name = 'cs_cheeseburger', price = 150 },
    { name = 'cs_cheesecake', price = 100 },
    { name = 'cs_chips', price = 75 },
    { name = 'cs_churros', price = 100 },
    { name = 'cs_cookie', price = 100 },
    { name = 'cs_croissant', price = 100 },
    { name = 'cs_croque_monsieur', price = 150 },
    { name = 'cs_donut', price = 100 },
    { name = 'cs_fries', price = 150 },
    { name = 'cs_tomato', price = 120 },
    { name = 'cs_fries_bag', price = 400 },
    { name = 'cs_cheese', price = 150 },
    { name = 'cs_icecream', price = 100 },
    { name = 'cs_gnocchi', price = 150 },
    { name = 'cs_hotdog', price = 150 },
    { name = 'cs_kebab', price = 150 },
    { name = 'cs_macaroon', price = 100 },
    { name = 'cs_mixapero', price = 75 },
    { name = 'cs_chocolate_cake', price = 100 },
    { name = 'cs_muffin', price = 100 },
    { name = 'cs_chocolate_bread', price = 100 },
    { name = 'cs_raisin_bread', price = 100 },
    { name = 'cs_spaghetti_bolognese', price = 150 },
    { name = 'cs_tacos', price = 150 },
    { name = 'cs_tender', price = 150 },
    { name = 'cs_tiramisu', price = 100 },
    { name = 'cs_wrap', price = 150 },

    { name = 'cs_champagne', price = 250 },
    { name = 'cs_beer', price = 75 },
    { name = 'cs_jusfruit', price = 50 },
    { name = 'cs_milk', price = 50 },
    { name = 'cs_chocolate_milkshake', price = 50 },
    { name = 'cs_strawberry_milkshake', price = 50 },
    { name = 'cs_vanilla_milkshake', price = 50 },
    { name = 'cs_coffee', price = 50 },
    { name = 'cs_coffee_cream', price = 50 },
    { name = 'cs_hazelnut_coffee', price = 50 },
    { name = 'cs_coffee_viennese', price = 50 },
    { name = 'cs_cappuccino', price = 50 },
    { name = 'cs_hot_chocolate', price = 50 },
    { name = 'cs_hazelnut_chocolate', price = 50 },
    { name = 'cs_tea', price = 50 },

    { name = 'cs_limonade', price = 50 },
    { name = 'cs_ecola', price = 25 },
    { name = 'cs_sprunk', price = 25 },
    { name = 'cs_redbull', price = 50 },
    { name = 'cs_pisswasser', price = 35 },
    { name = 'cs_meteorite', price = 30 },

    { name = 'cs_vodkaredbull', price = 75 },
    { name = 'cs_tequila', price = 75 },
    { name = 'cs_rhum', price = 75 },
    { name = 'cs_cognac', price = 250 },
    { name = 'cs_vodka', price = 75 },
    { name = 'cs_peach_schnapps', price = 100 },
    { name = 'cs_cranberry_juice', price = 100 },
    { name = 'cs_liqueur', price = 120 },
    { name = 'cs_gin', price = 120 },
    { name = 'cs_vermouth', price = 80 },

    { name = "recipe_agave", price = 55 },
    { name = "recipe_citron", price = 80 },
    { name = "recipe_ice", price = 40 },
    { name = "recipe_olive", price = 20 },
    { name = "recipe_mint", price = 35 },
    { name = "recipe_sugar", price = 35 },
    { name = "recipe_salt", price = 20 },

    { name = 'cs_amazake', price = 50 },
    { name = 'cs_crab_cake', price = 150 },
    { name = 'cs_dango', price = 150 },
    { name = 'cs_gyoza', price = 150 },
    { name = 'cs_soy_milk', price = 50 },
    { name = 'cs_mochi', price = 150 },
    { name = 'cs_nems', price = 150 },
    { name = 'cs_noodle', price = 150 },
    { name = 'cs_onigri', price = 150 },
    { name = 'cs_ramen', price = 150 },
    { name = 'cs_cantonese_rice', price = 150 },
    { name = 'cs_sake', price = 50 },
    { name = 'cs_sushi', price = 150 },
    { name = 'cs_tapioca', price = 50 },
    { name = 'cs_japanese_tea', price = 50 },
    { name = 'cs_wagyu', price = 150 },
    { name = 'cs_yakitori', price = 150 },

    { name = 'raw_steak', price = 200 },
    { name = 'cs_sausage', price = 120 },
    { name = 'cola', price = 20 },
    { name = 'sprunk_mix', price = 20 },

    { name = "cs_corndog", price = 150 },
    { name = "cs_takoyaki", price = 130 },
    { name = "cs_bubble_tea", price = 50 },
    { name = "cs_lassi_mango", price = 60 },
    { name = "cs_oyster", price = 150 },
    { name = "cs_burrata", price = 100 },
    { name = "cs_fish_chips", price = 150 }
}
