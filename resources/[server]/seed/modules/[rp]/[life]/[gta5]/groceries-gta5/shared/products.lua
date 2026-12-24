--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

m.ShopliftGroceryDistance = 20.0

local CANDY_BARS <const> = {
    "cs_meteorite",
    "cs_captains_log",
    "cs_pqs",
    "cs_sweet_nothings",
    "cs_release",
    "cs_earthquakes",
    "cs_zebrabar",
    "cs_ego_chaser",
}

local PRODUCT_ITEMS <const> = {
    v_ret_ml_sweet1 = { item = "cs_meteorite" },
    v_ret_ml_sweet2 = { item = "cs_captains_log" },
    v_ret_ml_sweet3 = { item = "cs_pqs" },
    v_ret_ml_sweet4 = { item = "cs_sweet_nothings" },
    v_ret_ml_sweet5 = { item = "cs_release" },
    v_ret_ml_sweet6 = { item = "cs_release_cinnamon" },
    v_ret_ml_sweet7 = { item = "cs_release_spearmint" },
    v_ret_ml_sweet8 = { item = "cs_earthquakes" },
    v_ret_ml_sweet9 = { item = "cs_zebrabar" },
    v_ret_ml_sweetego = { item = "cs_ego_chaser" },
    v_ret_gassweets = { items = CANDY_BARS },

    v_ret_ml_chips1 = { item = "cs_phat_sticky_ribs" },
    v_ret_ml_chips2 = { item = "cs_phat_habanero" },
    v_ret_ml_chips3 = { item = "cs_phat_supersalt" },
    v_ret_ml_chips4 = { item = "cs_phat_big_cheese" },

    v_ret_ml_6bottles = { item = "cs_beer_barracho" },
    v_ret_ml_beeram = { item = "cs_beer_am", amount = 6 },
    v_ret_ml_beerben1 = { item = "cs_beer_benedict", amount = 12 },
    v_ret_ml_beerben2 = { item = "cs_beer_benedict", amount = 12 },
    v_ret_ml_beerbla1 = { item = "cs_beer_blarneys", amount = 12 },
    v_ret_ml_beerbla2 = { item = "cs_beer_blarneys", amount = 12 },
    v_ret_ml_beerdus = { item = "cs_beer_dusche", amount = 6 },
    v_ret_ml_beerjak1 = { item = "cs_beer_jakeys", amount = 12 },
    v_ret_ml_beerjak2 = { item = "cs_beer_jakeys", amount = 12 },
    v_ret_ml_beerlog1 = { item = "cs_beer_logger", amount = 12 },
    v_ret_ml_beerlog2 = { item = "cs_beer_logger", amount = 12 },
    v_ret_ml_beerpat1 = { item = "cs_beer_patriot", amount = 12 },
    v_ret_ml_beerpat2 = { item = "cs_beer_patriot", amount = 12 },
    v_ret_ml_beerpis1 = { item = "cs_pisswasser", amount = 12 },
    v_ret_ml_beerpis2 = { item = "cs_pisswasser", amount = 12 },
    v_ret_ml_beerpride = { item = "cs_beer_pride", amount = 6 },
    prop_whiskey_bottle = { item = "cs_whiskey" },
    prop_bottle_cognac = { item = "cs_cognac" },
    prop_champ_01a = { item = "cs_champagne" },

    v_ret_ml_cigs = { item = "cigarettes_redwood" },
    v_ret_ml_cigs2 = { item = "cigarettes_redwood_gold" },
    v_ret_ml_cigs3 = { item = "cigarettes_debonaire" },
    v_ret_ml_cigs4 = { item = "cigarettes_debonaire_menthol" },
    v_ret_ml_cigs5 = { item = "cigarettes_cardiaque" },
    v_ret_ml_cigs6 = { item = "cigarettes_69brand" },
    v_ret_247_cigs = { item = "cigarettes_redwood" },

    v_ret_247_bread1 = { item = "cs_bread" },
    v_ret_247_cereal1 = { item = "cs_cereal" },
    v_ret_247_choptom = { item = "cs_chopped_tomatoes" },
    v_ret_247_donuts = { item = "cs_donut" },
    v_ret_247_eggs = { item = "eggs" },
    v_ret_247_flour = { item = "flour" },
    v_ret_247_fruit = { item = "cs_orange" },
    v_ret_247_ketchup1 = { item = "cs_ketchup" },
    v_ret_247_ketchup2 = { item = "cs_ketchup" },
    v_ret_247_mustard = { item = "cs_mustard" },
    v_ret_247_noodle1 = { item = "cs_noodle" },
    v_ret_247_noodle2 = { item = "cs_noodle" },
    v_ret_247_noodle3 = { item = "cs_noodle_seafood" },
    v_ret_247_popbot4 = { item = "cs_ecola_bottle" },
    v_ret_247_popcan2 = { item = "cs_ecola" },
    v_ret_247_soappowder2 = { item = "laundry_detergent" },
    v_ret_247_swtcorn2 = { item = "cs_sweetcorn" },
    v_ret_247_tomsoup1 = { item = "cs_tomato_soup" },
    v_ret_247_tuna = { item = "cs_tuna" },
    v_ret_247_vegsoup1 = { item = "cs_vegetable_soup" },

    v_ret_247_pharmbetta = { item = "betta_vitamins" },
    v_ret_247_pharmbox = { item = "painkillers" },
    v_ret_247_pharmdeo = { item = "deodorant" },
    v_ret_247_pharmstuff = { item = "batteries" },
    prop_battery_02 = { item = "vehicle_battery" },

    v_ret_247shelves01 = { item = "cs_ketchup" },
    v_ret_247shelves02 = { item = "cs_ecola" },
    v_ret_247shelves03 = { item = "laundry_detergent" },
    v_ret_247shelves04 = { item = "cs_beer_am", amount = 6 },
    v_ret_247shelves05 = { item = "cs_cereal" },
    v_ret_gassweetcount = { items = CANDY_BARS },

    fm_shopfurprops = { item = "cs_ecola" },
    fm_shopfurprops_02 = { item = "cs_ecola" },
    fm_shopfurprops_03 = { item = "cs_cereal" },
    fm_shopfurprops_04 = { item = "cs_ketchup" },
    fm_shopdetail_02 = { item = "cigarettes_redwood" },
}

m.ProductItems = {}

for name, product in pairs(PRODUCT_ITEMS) do
    m.ProductItems[GetHashKey(name)] = product
end

function m.PopulateSinglePieceProps()
    if not m.PieceProps then
        return
    end

    for model in pairs(m.ProductItems) do
        if not m.PieceProps[model] then
            m.PieceProps[model] = {
                points = { vec3(0.0, 0.0, 0.0) },
                pieces = {
                    {
                        model = model,
                        offset = vec3(0.0, 0.0, 0.0),
                        origin = vec3(0.0, 0.0, 0.0),
                        turn = 0.0,
                        group = 1,
                    },
                },
            }
        end
    end
end

m.PopulateSinglePieceProps()
