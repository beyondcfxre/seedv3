--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DivingMaskTankDuration = 15 * 60

CFG.SpawnDelayPerZone = 60000
CFG.SpawnDelayPerCoords = 120000

CFG.NpcModel = `u_m_m_willyfist`

if MAP == 'london' then
    CFG.Npcs = {}
    CFG.Zones = {}
else
    CFG.Npcs = {
        { coords = vector4(-3152.4966, 1109.7922, 19.8676, 245.0160) },
    }

    if CHECK_SERVER_ID("unity") then
        table.insert(CFG.Npcs, { coords = vector4(2526.753, 2589.318, 36.945, 250.732) })
    else
        table.insert(CFG.Npcs, { coords = vector4(2337.831, 2569.342, 46.710, 250.732) })
    end

    CFG.Zones = {
        {
            coords = vec3(-3590.1023, 1419.0057, -26.4581),
            radius = 350.0,
            spawnCoords = {
                vec3(-3464.9824, 1718.1079, -59.7572),
                vec3(-3433.9551, 1526.7428, -63.8074),
                vec3(-3504.4165, 1363.1854, -37.4586),
                vec3(-3604.4353, 1346.7786, -81.8002)
            },
            authorizedModels = {
                `prop_ld_gold_chest`,
                `prop_suitcase_01d`,
                `bkr_prop_clubhouse_laptop_01a`,
                `xm_prop_x17_chest_closed`
            },
            spawnLimit = 10
        },
        {
            coords = vec3(-1505.7080, 5882.4536, -50.4178),
            radius = 350.0,
            spawnCoords = {
                vec3(-1549.6085, 5811.7734, -33.3384),
                vec3(-1630.9874, 5886.5732, -80.0065),
                vec3(-1695.7458, 5725.4785, -102.4350),
                vec3(-1796.8104, 5878.5444, -13.2742)
            },
            authorizedModels = {
                `bkr_prop_meth_lithium`,
                `prop_suitcase_01d`,
                `bkr_prop_clubhouse_laptop_01a`,
                `ex_prop_adv_case_sm`
            },
            spawnLimit = 10
        },
        {
            coords = vec3(3450.8958, 1766.9135, -35.3284),
            radius = 350.0,
            spawnCoords = {
                vec3(3470.8958, 1766.9135, -35.3284),
                vec3(3487.6260, 1497.2552, -148.4316),
                vec3(3589.1719, 1552.9991, -72.4095),
                vec3(3800.7185, 1909.6660, -124.7101)
            },
            authorizedModels = {
                `xm_prop_x17_chest_closed`,
                `bkr_prop_clubhouse_laptop_01a`,
                `ex_prop_adv_case_sm`,
                `prop_ld_gold_chest`,
                `bkr_prop_meth_lithium`
            },
            spawnLimit = 10
        }
    }
end

CFG.Items = {
    ["used_battery"] = {label = "Batterie usée", weight = 1.0, description = "Une batterie repêchée au fond de l'eau. Elle a perdu sa charge, pas sa valeur de revente.", hash = `bkr_prop_meth_lithium`, price = 650},
    ["broken_laptop"] = {label = "Ordinateur portable", weight = 3.0, description = "Un ordinateur portable noyé. Il ne démarrera plus, son ancien propriétaire s'en félicite.", hash = `bkr_prop_clubhouse_laptop_01a`, price = 1050},
    ["suitcase"] = {label = "Valise", weight = 5.0, description = "Une valise remontée du fond. Le contenu a pris l'eau, pas le prix.", hash = `prop_suitcase_01d`, price = 1680},
    ["gold_chest"] = {label = "Coffre précieux", weight = 5.0, description = "Un coffre précieux. Lourd, rouillé, et encore plein de promesses.", hash = `prop_ld_gold_chest`, price = 2660},
    ["special_case"] = {label = "Caisse Spéciale", weight = 8.0, description = "Une caisse spéciale. Personne ne sait ce qu'elle contient, surtout pas celui qui l'a jetée.", hash = `gr_prop_gr_adv_case`, price = 3220},
    ["submarine_chest"] = {label = "Coffre de sous-marin", weight = 10.0, description = "Un coffre de sous-marin. Il a vu des profondeurs que vous n'oserez jamais.", hash = `xm_prop_x17_chest_closed`, price = 5320},
}

CFG.Rewards = {
    [`bkr_prop_meth_lithium`] = {name = "Batterie usée", buttonLabel = "Vendre une Batterie usée", itemName = "used_battery"},
    [`bkr_prop_clubhouse_laptop_01a`] = {name = "Ordinateur portable", buttonLabel = "Vendre un Ordinateur portable", itemName = "broken_laptop"},
    [`prop_suitcase_01d`] = {name = "Valise", buttonLabel = "Vendre une Valise", itemName = "suitcase"},
    [`prop_ld_gold_chest`] = {name = "Coffre précieux", buttonLabel = "Vendre un Coffre précieux", itemName = "gold_chest"},
    [`gr_prop_gr_adv_case`] = {name = "Caisse Spéciale", buttonLabel = "Vendre une Caisse Spéciale", itemName = "special_case"},
    [`xm_prop_x17_chest_closed`] = {name = "Coffre de sous-marin", buttonLabel = "Vendre un Coffre de sous-marin", itemName = "submarine_chest"},
}

Modules.Get("diving-gta5"):CFG(CFG)