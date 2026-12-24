--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.CatchFishWaitDuration = { min = 10000, max = 20000 }

CFG.RodModel = `seed_fishing_rod_butt`

CFG.RodAnimDuration = 1500

CFG.Minigame = {
    strikeDuration = 1400,

    reel = {
        safeZoneCenter = { min = -0.38, max = 0.38 },
        safeZoneHalfWidth = { min = 0.170, max = 0.230 },

        fishTargetLow = { min = 0.66, max = 0.95 },
        fishTargetHigh = { min = 0.08, max = 0.42 },

        fishApproach = 0.20,

        fishStrength = { min = 0.58, max = 1.25 },
        fishChangeInterval = { min = 820, max = 1900 },

        fishAccel = 5.0,

        turnChance = 0.7,
        diveChance = 0.62,

        slopeStrength = 0.30,

        forceSensitivity = 0.30,
        forceDecay = 1.6,
        playerAuthority = 2.70,

        progressGain = 30,
        progressDecay = 8,

        tensionGainOutside = 18,
        tensionGainRail = 40,
        tensionDecay = 28,
    },

    difficultyScaling = {
        fishStrength = 0.35,
        fishChangeInterval = -0.40,
        safeZoneHalfWidth = -0.75,
        progressGain = -0.30,
    },

    minReelDuration = 2200,
}

CFG.NpcModel = `a_m_m_rurmeth_01`

if MAP == 'london' then
    CFG.Npcs = {}
else
    CFG.Npcs = {
        { coords = vector4(-1592.777, 5198.929, 3.364, 114.118) }
    }
end

CFG.Rarities = {
    ['common']    = { label = 'Commun',     order = 1, color = '~s~', uiColor = '#d7dde3', dropWeight = 1000, luckBoosted = false, difficulty = 0.80 },
    ['uncommon']  = { label = 'Peu commun', order = 2, color = '~g~', uiColor = '#7fd17a', dropWeight = 350,  luckBoosted = true,  difficulty = 0.95 },
    ['rare']      = { label = 'Rare',       order = 3, color = '~b~', uiColor = '#6fa8ff', dropWeight = 90,   luckBoosted = true,  difficulty = 1.10 },
    ['veryrare']  = { label = 'Très rare',  order = 4, color = '~p~', uiColor = '#b57ff0', dropWeight = 18,   luckBoosted = true,  difficulty = 1.30 },
    ['legendary'] = { label = 'Légendaire', order = 5, color = '~o~', uiColor = '#ffa63d', dropWeight = 5,    luckBoosted = true,  difficulty = 1.55 },
}

CFG.DefaultDifficulty = 1.0

CFG.DefaultRarity = 'common'

CFG.Zones = {
    ['alamo_sea']    = { label = 'Alamo Sea',      center = vector3(1050.0, 4150.0, 30.0),   radius = 1400.0 },
    ['paleto_coast'] = { label = 'Côte de Paleto', center = vector3(-1600.0, 5250.0, 0.0),   radius = 900.0 },
    ['deep_sea']     = { label = 'Haute mer',      center = vector3(-3100.0, 500.0, 0.0),    radius = 2200.0 },
}

CFG.Fish = {
    ["sardine"]     = { name = "Sardine", icon = "sardine",       rarity = 'common',    price = 100,  weight = 0.20, description = "Une sardine. Petite mais courageuse, jusqu'à la boîte.", buttonLabel = "Vendre des Sardines" },
    ["mackerel"]    = { name = "Maquereau", icon = "mackerel",     rarity = 'common',    price = 130,  weight = 0.30, description = "Un maquereau. Rapide dans l'eau, odorant partout ailleurs.", buttonLabel = "Vendre des Maquereaux" },
    ["herring"]     = { name = "Hareng", icon = "herring",        rarity = 'common',    price = 110,  weight = 0.25, description = "Un hareng. Il sent la mer, et votre poche le sentira longtemps.", buttonLabel = "Vendre des Harengs" },

    ["shrimp"]      = { name = "Crevette", icon = "shrimp",      rarity = 'uncommon',  price = 280,  weight = 0.45, description = "Une crevette. Petite, rose, et toujours décortiquée sans ménagement.", buttonLabel = "Vendre des Crevettes" },
    ["mullet"]      = { name = "Mulet", icon = "mullet",         rarity = 'uncommon',  price = 240,  weight = 0.40, description = "Un mulet. Rien à voir avec la coupe de cheveux, malheureusement pour lui.", buttonLabel = "Vendre des Mulets" },
    ["bass"]        = { name = "Bar", icon = "bass",           rarity = 'uncommon',  price = 320,  weight = 0.55, description = "Un bar. Il a mordu, il le regrette.", buttonLabel = "Vendre des Bars" },

    ["tuna"]        = { name = "Thon", icon = "tuna",          rarity = 'rare',      price = 620,  weight = 0.85, description = "Un thon. Costaud au bout de la ligne, discret dans une boîte.", buttonLabel = "Vendre du Thon" },
    ["salmon"]      = { name = "Saumon", icon = "salmon",        rarity = 'rare',      price = 560,  weight = 0.75, description = "Un saumon. Il remonte le courant, vous remontez votre canne.", buttonLabel = "Vendre du Saumon" },
    ["seabream"]    = { name = "Dorade", icon = "seabream",        rarity = 'rare',      price = 680,  weight = 0.90, description = "Une dorade. Elle brille, elle est fière, et elle finit au four.", buttonLabel = "Vendre des Dorades" },
    ["catfish"]     = { name = "Poisson-chat", icon = "catfish",  rarity = 'rare',      price = 520,  weight = 0.70, description = "Un poisson-chat. Il a des moustaches, mais ne ronronne pas.", buttonLabel = "Vendre des Poissons-chats", zones = { 'alamo_sea' } },
    ["halibut"]     = { name = "Flétan", icon = "halibut",        rarity = 'rare',      price = 600,  weight = 0.80, description = "Un flétan. Plat comme un lundi matin.", buttonLabel = "Vendre des Flétans", zones = { 'paleto_coast' } },

    ["stingray"]    = { name = "Raie", icon = "stingray",          rarity = 'veryrare',  price = 1250, weight = 1.25, description = "Une raie. Elle plane sous l'eau, mieux vaut ne pas lui marcher dessus.", buttonLabel = "Vendre des Raies" },
    ["swordfish"]   = { name = "Espadon", icon = "swordfish",       rarity = 'veryrare',  price = 1400, weight = 1.40, description = "Un espadon. Il a une épée, vous une canne à pêche : duel équitable.", buttonLabel = "Vendre des Espadons", zones = { 'deep_sea' } },

    ["marlin"]      = { name = "Marlin bleu", icon = "marlin",   rarity = 'legendary', price = 4200, weight = 2.20, description = "Un marlin bleu. Le trophée des pêcheurs, et la raison de leurs plus beaux mensonges.", buttonLabel = "Vendre des Marlins bleus", zones = { 'deep_sea' } },
    ["coelacanth"]  = { name = "Cœlacanthe", icon = "coelacanth",    rarity = 'legendary', price = 5000, weight = 2.50, description = "Un cœlacanthe. Un fossile vivant qui n'a pas demandé à être pêché.", buttonLabel = "Vendre des Cœlacanthes", zones = { 'deep_sea' } },
}

CFG.Boosts = {
    yield = { multiplier = 2 },
    speed = { multiplier = 2 },
    luck  = { multiplier = 2 },
}

CFG.Blip = {
    sprite = 317,
    name = 'Revente de poissons'
}

Modules.Get("fishing-gta5"):CFG(CFG)
