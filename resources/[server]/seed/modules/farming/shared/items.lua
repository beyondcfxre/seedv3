--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('farming')

m.Types = {
    [1] = "Farm",
    [2] = "Process",
    [3] = "Sell"
}

m.Schemas = {
    [1] = "NormalFarm",
    [2] = "NormalProcess",
    [3] = "NormalSell",
    [4] = "BelugaFarm",
    [5] = "PetrolProcess"
}

m.DefaultEmployeeRewardCut = 70

m.MinFarmRadius = 0.5
m.MaxFarmRadius = 25.0

local schemaDelays = {}
local DEFAULT_SCHEMA_DELAY <const> = 1000

local function indexSettings()
    table.wipe(schemaDelays)

    for _, entry in ipairs(m:CFG().SchemasDelays or {}) do
        schemaDelays[entry.schema] = entry.delay
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetSchemaDelay(schemaName)
    return schemaDelays[schemaName] or DEFAULT_SCHEMA_DELAY
end

local IS_HC = CHECK_SERVER(eServerType.HURRICANE)

local FARMING_ITEMS = nil

if IS_HC then
    FARMING_ITEMS = {
        { name = "cigarette_pack", label = "Paquet de cigarette", icon = "cigarette_pack", weight = 0.8, description = "Un paquet de cigarettes. Nuit gravement à la santé, très bon pour le chiffre d'affaires." },
        { name = "cigarette", label = "Cigarette", icon = "cigarette", weight = 0.02, description = "Une cigarette. Une de plus, on se le dit à chaque fois." },
        { name = "started_cigarette", label = "Cigarette entamée", icon = "cigarette", weight = 0.02, isUnique = true, description = "Une cigarette éteinte avant la fin. Il en reste encore un peu à tirer." },
        { name = "started_joint", label = "Joint entamé", icon = "started_joint", weight = 0.05, isUnique = true, description = "Un joint éteint avant la fin. Il en reste encore un peu à tirer." },
        { name = "vape", label = "Vapoteur", icon = "vape", weight = 0.1, isUnique = true, description = "Un vapoteur. Moins de goudron, plus de nuages, et toujours aussi peu de volonté." },
        { name = "coal", label = "Charbon", icon = "coal", weight = 0.7, description = "Du charbon. Noir, sale et chaud comme l'enfer, ou presque." },
        { name = "diamond", label = "Diamant", icon = "diamond", weight = 0.06, description = "Un diamant. Éternel, brillant, et un peu trop cher pour votre portefeuille." },
        { name = "gasoline_barrel", label = "Baril d'essence", icon = "gasoline_barrel", weight = 1, description = "Un baril d'essence. À ne pas fumer à côté." },
        { name = "golden_ingot", label = "Lingot d'or", icon = "golden_ingot", weight = 0.3, description = "Un lingot d'or. Beaucoup trop lourd pour un porte-clés." },
        { name = "golden_nugget", label = "Pépites d'or", icon = "golden_nugget", weight = 0.1, description = "Des pépites d'or. Chaque pépite compte, surtout au kilo." },
        { name = "oil_barrel", label = "Baril de pétrole", icon = "oil_barrel", weight = 8, description = "Un baril de pétrole. L'or noir, en format tonneau." },
        { name = "tobacco_leaf", label = "Feuilles de Tabac", icon = "tobacco_leaf", weight = 0.3, description = "Des feuilles de tabac. Brutes, brunes, pas encore prêtes à fumer." },
        { name = "scrap", label = "Ferraille", icon = "scrap", weight = 0.2, description = "De la ferraille. Les gens jettent, vous récupérez." },
        { name = "refined_scrap", label = "Ferraille raffinée", icon = "refined_scrap", weight = 0.1, description = "De la ferraille raffinée. Presque propre, presque précieuse." },
        { name = "lens_pack", label = "Sachet de lentilles", icon = "lens_pack", weight = 0.5, description = "Un sachet de lentilles. Pour y voir clair. Ou voir double." },
        { name = "cayo_bull", label = "Cayo Bull", icon = "cayo_bull", weight = 0.25, description = "Une boisson énergisante de Cayo. Donne des ailes, ou au moins des palpitations." },
        { name = "waste", label = "Déchet", icon = "waste", weight = 0.5, description = "Un déchet. Il n'attend qu'un peu de tri pour devenir quelque chose." },
        { name = "biogas_barrel", label = "Baril de biogaz", icon = "biogas_barrel", weight = 0.25, description = "Un baril de biogaz. Fabriqué à partir de déchets, ce qui n'a rien d'étonnant." },

        { name = "indus_waste", label = "Déchets industriels", icon = "indus_waste", weight = 0.3, description = "Des déchets industriels. Ça sent l'usine, et un peu la fin du monde." },
        { name = "meca_waste", label = "Déchets mécaniques", icon = "meca_waste", weight = 1.5, description = "Des déchets mécaniques. Les restes d'un moteur qui n'a pas dit son dernier mot." },
        { name = "treated_waste", label = "Déchets traités", icon = "treated_waste", weight = 1.2, description = "Des déchets traités. Plus propres qu'avant, toujours des déchets." },
        { name = "recycled_waste", label = "Déchets recyclés", icon = "recycled_waste", weight = 4.5, description = "Des déchets recyclés. La planète vous dit merci, du bout des lèvres." },
        { name = "stamped_sheed_metal", label = "Taule emboutie", icon = "stamped_sheed_metal", weight = 0.2, description = "De la tôle emboutie. Une plaque de métal qui a pris cher." },
        { name = "plastic", label = "Plastique", icon = "plastic", weight = 0.2, description = "Du plastique. Fantastique, jusqu'à ce qu'il finisse dans l'océan." },
        { name = "glass", label = "Verre", icon = "glass", weight = 0.2, description = "Du verre. Transparent, tranchant, parfois les deux." },
        { name = "cardboard", label = "Carton", icon = "cardboard", weight = 0.2, description = "Du carton. La matière de tous les déménagements." },
        { name = "raw_ore", label = "Minerai brut", icon = "raw_ore", weight = 0.5, description = "Du minerai brut. De la roche qui espère devenir quelqu'un." },
        { name = "raw_rock", label = "Roche brute", icon = "raw_rock", weight = 0.5, description = "De la roche brute. Une pierre, mais avec de l'avenir." },
        { name = "raffined_ore", label = "Minerai raffiné", icon = "raffined_ore", weight = 2.5, description = "Du minerai raffiné. Il a fait des études." },
        { name = "raffined_rock", label = "Roche raffinée", icon = "raffined_rock", weight = 3.2, description = "De la roche raffinée. Elle sait se tenir en société." },
        { name = "iron_ingot", label = "Lingot de fer", icon = "iron_ingot", weight = 0.5, description = "Un lingot de fer. Lourd, solide, peu bavard." },
        { name = "aluminium_plate ", label = "Plaque d'aluminium", icon = "aluminium_plate", weight = 0.5, description = "Une plaque d'aluminium. Légère, brillante, et pas du tout jetable." },
        { name = "copper_ingot", label = "Lingot de cuivre", icon = "copper_ingot", weight = 0.5, description = "Un lingot de cuivre. Conducteur, ça tombe bien." },
        { name = "steel", label = "Acier", icon = "steel", weight = 0.5, description = "De l'acier. Le métal des gens sérieux." },
        { name = "mashed_grape", label = "Purée de raisins", icon = "mashed_grape", weight = 2.0, description = "De la purée de raisins. Un vin qui n'a pas encore pris de décisions." },
        { name = "dried_tobacco", label = "Feuille de tabac séchée", icon = "dried_tobacco", weight = 2.0, description = "Du tabac séché. Il ne lui manque qu'un papier et une mauvaise habitude." },
        { name = "wood_log", label = "Bûche de bois", icon = "wood_log", weight = 0.8, description = "Une bûche de bois. Pour la cheminée, ou pour une belle imitation de cadeau." },
        { name = "wood", label = "Rondin de bois", icon = "wood", weight = 1.6, description = "Un rondin de bois. Un arbre qui a perdu des plumes." },
        { name = "wood_plank", label = "Planche", icon = "wood_plank", weight = 0.2, description = "Une planche. Droite, lisse, sans histoire." },
        { name = "wood_stick", label = "Bâton", icon = "wood_stick", weight = 0.2, description = "Un bâton. Le jouet préféré des chiens et des bagarreurs." },
        { name = "fruits_vegs", label = "Fruits & Légumes", icon = "fruits_vegs", weight = 0.3, description = "Des fruits et légumes. Cinq par jour, si vous y croyez." },
        { name = "food_crate", label = "Caisse de vivres", icon = "food_crate", weight = 0.2, description = "Une caisse de vivres. De quoi tenir un siège, ou une fin de mois." },
        { name = "carcass", label = "Carcasse", icon = "carcass", weight = 0.4, description = "Une carcasse. Le steak se cache quelque part là-dedans." },
        { name = "meat_crate", label = "Caisse de viande", icon = "meat_crate", weight = 0.2, description = "Une caisse de viande. Merci de ne pas poser la question." },
    }
else
    FARMING_ITEMS = {
        { name = "cigarette_pack", label = "Paquet de cigarette", icon = "cigarette_pack", weight = 0.3, description = "Un paquet de cigarettes. Nuit gravement à la santé, très bon pour le chiffre d'affaires." },
        { name = "cigarette", label = "Cigarette", icon = "cigarette", weight = 0.02, description = "Une cigarette. Une de plus, on se le dit à chaque fois." },
        { name = "started_cigarette", label = "Cigarette entamée", icon = "cigarette", weight = 0.02, isUnique = true, description = "Une cigarette éteinte avant la fin. Il en reste encore un peu à tirer." },
        { name = "started_joint", label = "Joint entamé", icon = "started_joint", weight = 0.05, isUnique = true, description = "Un joint éteint avant la fin. Il en reste encore un peu à tirer." },
        { name = "vape", label = "Vapoteur", icon = "vape", weight = 0.1, isUnique = true, description = "Un vapoteur. Moins de goudron, plus de nuages, et toujours aussi peu de volonté." },
        { name = "coal", label = "Charbon", icon = "coal", weight = 0.7, description = "Du charbon. Noir, sale et chaud comme l'enfer, ou presque." },
        { name = "diamond", label = "Diamant", icon = "diamond", weight = 0.06, description = "Un diamant. Éternel, brillant, et un peu trop cher pour votre portefeuille." },
        { name = "gasoline_barrel", label = "Baril d'essence", icon = "gasoline_barrel", weight = 1, description = "Un baril d'essence. À ne pas fumer à côté." },
        { name = "golden_ingot", label = "Lingot d'or", icon = "golden_ingot", weight = 0.3, description = "Un lingot d'or. Beaucoup trop lourd pour un porte-clés." },
        { name = "golden_nugget", label = "Pépites d'or", icon = "golden_nugget", weight = 0.1, description = "Des pépites d'or. Chaque pépite compte, surtout au kilo." },
        { name = "oil_barrel", label = "Baril de pétrole", icon = "oil_barrel", weight = 8.0, description = "Un baril de pétrole. L'or noir, en format tonneau." },
        { name = "tobacco_leaf", label = "Feuilles de Tabac", icon = "tobacco_leaf", weight = 0.3, description = "Des feuilles de tabac. Brutes, brunes, pas encore prêtes à fumer." },
        { name = "scrap", label = "Ferraille", icon = "scrap", weight = 0.2, description = "De la ferraille. Les gens jettent, vous récupérez." },
        { name = "refined_scrap", label = "Ferraille raffinée", icon = "refined_scrap", weight = 0.1, description = "De la ferraille raffinée. Presque propre, presque précieuse." },
        { name = "lens_pack", label = "Sachet de lentilles", icon = "lens_pack", weight = 0.5, description = "Un sachet de lentilles. Pour y voir clair. Ou voir double." },
        { name = "waste", label = "Déchet", icon = "waste", weight = 0.5, description = "Un déchet. Il n'attend qu'un peu de tri pour devenir quelque chose." },
        { name = "biogas_barrel", label = "Baril de biogaz", icon = "biogas_barrel", weight = 0.25, description = "Un baril de biogaz. Fabriqué à partir de déchets, ce qui n'a rien d'étonnant." },

        { name = "perico", label = "Feuilles de Perico", icon = "perico", weight = 0.01, description = "Des feuilles de Perico, directement de l'île. Aucun rapport avec la salade." },
        { name = "perico_pooch", label = "Pavé de Perico", icon = "perico_pooch", weight = 1, description = "Un pavé de Perico. Pour touristes très, très curieux." },

        { name = "used_pistol_body", label = "Corps de pistolet usé", icon = "used_pistol_body", weight = 0.3, description = "Le corps d'un pistolet usé. Fatigué, mais il peut encore servir de pièce." },
        { name = "used_shotgun_body", label = "Corps de fusil à pompe usé", icon = "used_shotgun_body", weight = 0.75, description = "Le corps d'un fusil à pompe usé. Il en a vu, il en a fait." },
        { name = "used_smg_body", label = "Corps de mitraillette usé", icon = "used_smg_body", weight = 0.75, description = "Le corps d'une mitraillette usée. Elle a tiré sa révérence." },
        { name = "used_rifle_body", label = "Corps de fusil usé", icon = "used_rifle_body", weight = 1.2, description = "Le corps d'un fusil usé. Un vétéran qui n'a pas pris sa retraite." },
        { name = "pistol_body", label = "Corps de pistolet", icon = "pistol_body", weight = 0.4, description = "Le corps d'un pistolet, prêt à être assemblé. Légalité en option." },
        { name = "shotgun_body", label = "Corps de fusil à pompe", icon = "shotgun_body", weight = 1, description = "Le corps d'un fusil à pompe. Il manque l'argument, pas la forme." },
        { name = "smg_body", label = "Corps de mitraillette", icon = "smg_body", weight = 1, description = "Le corps d'une mitraillette. Quelques pièces de plus et ce sera sérieux." },
        { name = "rifle_body", label = "Corps de fusil", icon = "rifle_body", weight = 1.6, description = "Le corps d'un fusil. La carcasse d'un très mauvais jour." },

        { name = "flavored_cigarette_pack", label = "Paquet de cigarette parfumée", icon = "flavored_cigarette_pack", weight = 0.3, description = "Un paquet de cigarettes parfumées. Il sent bon, il fait toujours aussi mal." },
        { name = "flavored_cigarette", label = "Cigarette parfumée", icon = "flavored_cigarette", weight = 0.02, description = "Une cigarette parfumée. Le goût change, le risque non." },
        { name = "started_flavored_cigarette", label = "Cigarette parfumée entamée", icon = "flavored_cigarette", weight = 0.02, isUnique = true, description = "Une cigarette parfumée éteinte avant la fin. Il en reste encore un peu à tirer." },
        { name = "golden_nugget_24k", label = "Pépite d'or 24K", icon = "golden_nugget_24k", weight = 0.1, description = "Une pépite d'or 24 carats. Pure à 100 %, comme les intentions de son vendeur." },
        { name = "oriental_tobbaco_leaf", label = "Tabac Orientale", icon = "oriental_tobbaco_leaf", weight = 0.2, description = "Des feuilles de tabac oriental. Un parfum de voyage, un goût d'interdit." },
        { name = "diamond_vvs", label = "Diamant VVS", icon = "diamond_vvs", weight = 0.06, description = "Un diamant VVS. Un éclat parfait, un prix plus que parfait." },
        { name = "golden_ingot_24k", label = "Lingot d'or 24k", icon = "golden_ingot_24k", weight = 0.3, description = "Un lingot d'or 24 carats. Il vaut son poids en or, justement." },
        { name = "plastic", label = "Plastique", icon = "plastic", weight = 0.5, description = "Du plastique. Fantastique, jusqu'à ce qu'il finisse dans l'océan." },
        { name = "electronic_component", label = "Composant électronique", icon = "electronic_component", weight = 1.0, description = "Un composant électronique. Il fait des choses compliquées dans très peu de place." },
        { name = "carbon", label = "Carbone", icon = "carbon", weight = 0.3, description = "Du carbone. Léger, solide, et la base de la vie. Du crayon aussi." }
    }
end

local FARMING_CATEGORIES <const> = {
    diamond = 'valuable',
    diamond_vvs = 'valuable',
    golden_ingot = 'valuable',
    golden_ingot_24k = 'valuable',
    golden_nugget = 'valuable',
    golden_nugget_24k = 'valuable',
    cigarette = 'consumable',
    started_cigarette = 'consumable',
    cigarette_pack = 'consumable',
    flavored_cigarette = 'consumable',
    started_flavored_cigarette = 'consumable',
    started_joint = 'drug',
    flavored_cigarette_pack = 'consumable',
    vape = 'consumable',
    cayo_bull = 'consumable',
    perico = 'drug',
    perico_pooch = 'drug',
    lens_pack = 'other'
}

local SMOKABLE_ITEMS <const> = {
    cigarette = { action = 'Fumer', smokingId = 'smokingCigarette', keptItemName = 'started_cigarette' },
    started_cigarette = { action = 'Fumer', smokingId = 'smokingCigarette', keptItemName = 'started_cigarette' },
    flavored_cigarette = { action = 'Fumer', smokingId = 'smokingCigarette', keptItemName = 'started_flavored_cigarette' },
    started_flavored_cigarette = { action = 'Fumer', smokingId = 'smokingCigarette', keptItemName = 'started_flavored_cigarette' },
    started_joint = { action = 'Fumer', smokingId = 'smokingJoint', keptItemName = 'started_joint' },
    vape = { action = 'Vapoter', smokingId = 'smokingVape', keptItemName = 'vape' }
}

for i = 1, #FARMING_ITEMS do
    local farmingItem = FARMING_ITEMS[i]
    local item = SEED.RegisterItem(farmingItem.name, farmingItem.label, {
        category = FARMING_CATEGORIES[farmingItem.name] or 'material',
        weight = farmingItem.weight,
        icon = farmingItem.icon,
        description = farmingItem.description,
        isUnique = farmingItem.isUnique
    })

    if IS_SERVER then
        if farmingItem.name == 'cigarette_pack' then
            item:Action('use', 'Ouvrir', nil, function(player, invItem)
                invItem:Remove(1)
                player.character.inventory:AddItem('cigarette', { amount = 10 })
            end)
        elseif farmingItem.name == 'flavored_cigarette_pack' then
            item:Action('use', 'Ouvrir', nil, function(player, invItem)
                invItem:Remove(1)
                player.character.inventory:AddItem('flavored_cigarette', { amount = 10 })
            end)
        elseif SMOKABLE_ITEMS[farmingItem.name] then
            local smokable <const> = SMOKABLE_ITEMS[farmingItem.name]

            item:Action('use', smokable.action, nil, function(player, invItem)
                local emotes <const> = Modules.Get('emotes-gta5')
                if emotes then
                    emotes.StartSmoking(player, smokable.smokingId, invItem, smokable.keptItemName)
                end
            end)
        end
    end
end