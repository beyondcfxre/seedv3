--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.PreviewCamCoords = vec3(953.60, 39.35, 130.0)
CFG.PreviewCoords = vec3(965.62, 42.51, 123.13)

CFG.TryVehicleCoords = vec4(-962.61, -3359.15, -962.61, 60.0)

CFG.FarmBoostPotionItems = {
    {
        name = 'farm_boost_potion_t1',
        label = 'Potion de farm T1',
        description = "Une potion de pousse. Les plantes la boivent, vous, évitez.",
        icon = 'farm_boost_potion_t1',
        weight = 0,
        effectDuration = 2 * 60 * 60
    },
    {
        name = 'farm_boost_potion_t2',
        label = 'Potion de farm T2',
        description = "Une potion de pousse concentrée. À consommer… par vos plantes.",
        icon = 'farm_boost_potion_t2',
        weight = 0,
        effectDuration = 6 * 60 * 60
    }
}

CFG.SkinChangePotionItem = {
    name = 'skin_change_potion',
    label = 'Potion de chirurgie',
    description = 'Permet de refaire l\'apparence de votre personnage chez le chirurgien, sans rien payer.',
    icon = 'skin_change_potion',
    weight = 0
}

CFG.NameChangePotionItem = {
    name = 'name_change_potion',
    label = 'Potion de changement de nom',
    description = 'Permet de changer le prénom et le nom de votre personnage.',
    icon = 'name_change_potion',
    weight = 0,
    minNameLength = 1,
    maxNameLength = 50
}

if MATCH_PROJECT('rp:life') then
    CFG.FishingBoostPotionItems = {
        {
            name = 'fishing_yield_potion',
            label = 'Potion de rendement de pêche',
            description = 'Double le nombre de poissons pêchés pendant 2h.',
            boost = 'FISHING_YIELD',
            icon = 'fishing_yield_potion',
            weight = 0,
            effectDuration = 2 * 60 * 60
        },
        {
            name = 'fishing_speed_potion',
            label = 'Potion de vitesse de pêche',
            description = "Divise par deux le temps d'attente avant qu'un poisson morde, pendant 2h.",
            boost = 'FISHING_SPEED',
            icon = 'fishing_speed_potion',
            weight = 0,
            effectDuration = 2 * 60 * 60
        },
        {
            name = 'fishing_luck_potion',
            label = 'Potion de chance de pêche',
            description = 'Double les chances de pêcher un poisson rare pendant 2h.',
            boost = 'FISHING_LUCK',
            icon = 'fishing_luck_potion',
            weight = 0,
            effectDuration = 2 * 60 * 60
        },
    }
end

if MATCH_PROJECT('rp:ninja') then
    CFG.XPBottle = {
        {
            name = 'double_xp_potion_t1',
            label = 'Potion de double XP T1',
            icon = 'double_xp_potion_t1',
            weight = 0,
            effectDuration = 2 * 60 * 60
        },
        {
            name = 'double_xp_potion_t2',
            label = 'Potion de double XP T2',
            icon = 'double_xp_potion_t2',
            weight = 0,
            effectDuration = 6 * 60 * 60
        }
    }
    
    CFG.XPJutsuBottle = {
        {
            name = 'double_xp_jutsu_potion_t1',
            label = 'Potion de double XP Jutsu T1',
            icon = 'double_xp_jutsu_potion_t1',
            weight = 0,
            effectDuration = 2 * 60 * 60
        },
        {
            name = 'double_xp_jutsu_potion_t2',
            label = 'Potion de double XP Jutsu T2',
            icon = 'double_xp_jutsu_potion_t2',
            weight = 0,
            effectDuration = 6 * 60 * 60
        }
    }
end

Modules.Get('shop'):CFG(CFG)