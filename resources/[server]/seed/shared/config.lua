--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Maps = {
    ['rdr3'] = {
        SpawnCoords = vector3(-716.288, -1243.008, 43.750),
        LoginCamInfos = {
            { coords = vec3(2569.996, -1486.151, 60.0), rotation = vec3(0.0, 0.0, 0.0) },
            { coords = vec3(-1986.21, 1735.8, 281.35), rotation = vec3(-14.84, 0.0, -70.12) }
        }
    },
    ['ninja'] = {
        SpawnCoords = vector3(2427.138, 759.099, 515.368),
        SpawnPoints = {
            { coords = vec3(2427.138, 759.099, 515.368) },
            { coords = vec3(-881.898, 1400.229, 520.666) },
        },
        LoginCamInfos = {
            { coords = vec3(2298.724, 663.342, 543.489), rotation = vec3(0.0, 0.0, 292.788) }
        }
    },
    ['london'] = {
        SpawnCoords = vector3(853.234, 773.936, 5.439),
        LoginCamInfos = {
            { coords = vec3(-607.158, 484.356, 54.397), rotation = vec3(-1.69, 0.0, -107.08) }
        }
    }
}

Maps['gta5'] = {
    LoginCamInfos = {
        { coords = vec3(2569.996, -1486.151, 60.0), rotation = vec3(0.0, 0.0, 0.0) },
        { coords = vec3(-1986.21, 1735.8, 281.35), rotation = vec3(-14.84, 0.0, -70.12) },
        { coords = vec3(-766.618, 4454.368, 104.997), rotation = vec3(-10.94, 0.0, -97.29) },
        { coords = vec3(-1474.536, -1015.875, 40.524), rotation = vec3(-9.0, 0.0, 92.0) },
        { coords = vec3(-1640.284, 5375.045, 124.407), rotation = vec3(-3.47, 0.0, -25.0) },
        { coords = vec3(84.202, 6440.221, 85.871), rotation = vec3(-8.65, 0.0, -65.41) },
        { coords = vec3(2041.217, 3962.764, 67.205), rotation = vec3(-3.87, 0.0, 133.61) }
    }
}

Maps['gta5'].SpawnPoints = {
    { coords = vec3(-1038.832, -2741.826, 19.169), heading = 327.0 },
    { coords = vec3(1909.598, 3570.124, 37.818), heading = 29.9 },
    { coords = vec3(172.595, 6356.306, 31.327), heading = 29.3 },
    { coords = vec3(4482.347, -4513.364, 3.182), heading = 270.0 },
    { coords = vec3(-455.140, 7630.710, 5.651) }
}

LoadingScreen = {
    ui = 'panel',
    images = {
        urls = {
            'loadingscreen/v3/1.webp', 'loadingscreen/v3/2.webp', 'loadingscreen/v3/3.webp', 'loadingscreen/v3/4.webp',
            'loadingscreen/v3/5.webp', 'loadingscreen/v3/6.webp', 'loadingscreen/v3/7.webp',
        },
        holdMs = 6500,
        fadeMs = 1200,
        shuffle = true,
    },
    logo = { url = 'loadingscreen/v3/logo.svg' },
    tips = {
        "Toute interaction hostile doit être précédée d'un jeu de rôle clair.",
        'Votre personnage tient à la vie : fuyez un danger que vous ne pouvez pas gagner.',
        "Le métagaming, c'est utiliser hors RP une information que votre personnage ignore.",
        "Un braquage se prépare, se joue et s'assume. Les conséquences font partie du scénario.",
        'Restez dans votre personnage même quand la scène tourne à votre désavantage.',
        'Un accident de voiture blesse : jouez la douleur, pas le redémarrage immédiat.',
        "Utilisez /me pour décrire ce que les autres ne peuvent pas voir à l'écran.",
        'Une arme sortie change toute la scène. Sortez-la seulement si vous êtes prêt à assumer.',
        "Les forces de l'ordre jouent un rôle, pas un camp. Le respect va dans les deux sens.",
        "Besoin d'aide ? Un membre du staff est joignable à tout moment via le menu de signalement.",
        'Votre personnage peut évoluer : un passé, des habitudes, des défauts rendent le RP crédible.',
        "Le powergaming consiste à imposer une action sans laisser l'autre joueur réagir.",
        'Un désaccord se règle après la scène, jamais en cassant le RP en cours.',
        "Les entreprises recrutent en permanence : passez au centre d'emploi pour débuter.",
        'Pensez à verrouiller votre véhicule : les vols de voiture font partie du jeu.',
        'La radio et le téléphone sont des outils RP : utilisez-les plutôt que le chat vocal global.',
        "Un personnage mort reste mort. Le nouveau départ ne connaît rien de l'ancien.",
        'Signalez un comportement problématique avec une preuve : capture ou enregistrement.',
        'Explorer la carte hors des zones connues réserve souvent les meilleures rencontres.',
        "Le respect entre joueurs passe avant la victoire d'une scène.",
    },
    tipHoldMs = 8500,
    music = {
        urls = { 'loadingscreen/v3/music.weba' },
        volume = 0.28,
        fadeInMs = 2600,
    },
}

if CHECK_SERVER_ID('unity_legacy') then
    LoadingScreen = {
        ui = 'panel',
        videoUrl = 'loadingscreen/v3/video.webm?v=5',
        logo = false,
        tips = {
        "Bienvenue sur Unity Legacy : toute interaction hostile doit être précédée d'un jeu de rôle clair.",
        'Votre personnage tient à la vie : fuyez un danger que vous ne pouvez pas gagner.',
        "Le métagaming, c'est utiliser en jeu une information que votre personnage ignore.",
        "Un braquage se prépare, se joue et s'assume. La SASP et les saisies font partie du scénario.",
        'Restez dans votre personnage même quand la scène tourne à votre désavantage.',
        "Utilisez /me pour décrire ce que les autres ne peuvent pas voir à l'écran.",
        "Un personnage mort reste mort. Le nouveau départ ne connaît rien de l'ancien.",
        "Besoin d'aide ? Un membre du staff est joignable à tout moment via le menu de signalement.",
        'Un problème, un bug, un remboursement ? Ouvrez un ticket sur le Discord : discord.gg/UnityLegacy.',
        "Les entreprises recrutent en permanence : passez au centre d'emploi pour débuter.",
        'Gang, cartel ou mafia : rejoignez une organisation ou montez votre propre groupe indépendant.',
        "Les territoires se gagnent et se perdent : l'influence de votre organisation dépend de votre activité.",
        "L'argent de la drogue est de l'argent sale. Il faut le blanchir avant de pouvoir le dépenser.",
        'Armes, coke, meth, weed : chaque laboratoire a sa production. Protégez le vôtre.',
        "L'IRS surveille les fortunes : contrôles fiscaux, amendes impayées et transactions suspectes.",
        'Au casino, tout se joue en jetons. Ne misez que ce que votre personnage peut perdre.',
        "À Cayo Perico, on ne paie pas en dollars : là-bas, la monnaie c'est le peso.",
        'La boutique fonctionne en unions : armes, véhicules et packs sur shop.unityrp.io.',
        'Le daily shop change chaque jour. Relancez-le pour tenter de tomber sur les objets les plus rares.',
        'Un désaccord se règle après la scène, en ticket avec une preuve, jamais en cassant le RP en cours.',
        },
        tipHoldMs = 8500,
        music = {
            urls = { 'loadingscreen/v3/music.weba' },
            volume = 0.28,
            fadeInMs = 2600,
        },
    }
end

if CHECK_SERVER_ID('75w2jsub') then
    LoadingScreen = {
        ui = 'plain',
        videoUrl = 'loadingscreen/video.webm',
        logo = { url = 'loadingscreen/logo.png' },
    }
end

PermanentAccountShopTokensReward = 400
if GAMENAME == 'rdr3' then
    SwitchInOnSpawn = not DEV
else
    SwitchInOnSpawn = false
end

if GAMENAME == 'gta5' then
    DefaultBlip = {
        Sprite = 0,
        Scale = 0.8,
        Colour = 0,
        Alpha = 255,
        Display = 4,
        Name = "UNKNOWN",
        RadiusSize = 350.0
    }
else
    DefaultBlip = {
        Sprite = `blip_ambient_companion`,
        Scale = 0.8,
        Name = 'Inconnu',
        RadiusSize = 350.0
    }
end

Statuses = GAMENAME == 'rdr3' and {
    ['hunger'] = { default = 100, maximum = 100 },
    ['thirst'] = { default = 100, maximum = 100 }
} or {
    ['hunger'] = { default = 100, maximum = 100 },
    ['thirst'] = { default = 100, maximum = 100 },
    ['alcohol'] = { default = 0, maximum = 100, resetValue = 0 }
}

if PROJECT == "rp:ninja" then
    Statuses['life'] = { default = 100, maximum = 100 }
    Statuses['chakra'] = { default = 100, maximum = 100 }
    Statuses['stamina'] = { default = 100, maximum = 100 }

    DefaultItemRarity = 'D'
    ItemRarities = {
        ['D'] = { id = 0, name = 'D', icon = 'd', color = '#A0A0A0' },
        ['C'] = { id = 1, name = 'C', icon = 'c', color = '#2ECC71' },
        ['B'] = { id = 2, name = 'B', icon = 'b', color = '#3498DB' },
        ['A'] = { id = 3, name = 'A', icon = 'a', color = '#9B59B6' },
        ['S'] = { id = 4, name = 'S', icon = 's', color = '#F1C40F' },
        ['S+'] = { id = 5, name = 'S+', icon = 's+', color = '#E67E22' }
    }
end

StatusesBoostDuration = 60 * 60 * 2 * 1000

MaxCashPaymentLimit = 150

OverloadLightWeight = 2.0

OverloadHeavyWeight = 2.0

if MAP == 'gta5' then
    Currencies = {
        ["cash"] = {
            label = i18n('money'),
            symbol = '$',
            start = CHECK_SERVER(eServerType.HURRICANE) and 2000 or 20000,
            minimum = 0,
            maximum = 1000000000,
            item = {
                category = "liquidity",
                icon = "cash",
                weight = 0.00001,
                description = i18n("core_currency_cash_desc"),
                objectModel = `prop_cash_pile_02`
            }
        },
        ["black_cash"] = {
            label = i18n('layouts.words.dirty_money'),
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = {
                category = "liquidity",
                icon = "black_cash",
                weight = 0.00001,
                description = i18n("core_currency_black_cash_desc"),
                objectModel = `prop_cash_pile_02`
            }
        },
        ["peso"] = {
            label = i18n('core_currency_peso'),
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            cashValue = 0.05,
            item = {
                category = "liquidity",
                icon = "peso",
                weight = 0.0000005,
                description = i18n("core_currency_peso_desc"),
                objectModel = `prop_cash_pile_02`
            }
        },
        ["casino_chips"] = {
            label = i18n('core_currency_casino_chips'),
            symbol = '',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = {
                category = "liquidity",
                icon = "casino_chips",
                weight = 0.00001,
                description = i18n("core_currency_casino_chips_desc"),
                objectModel = `prop_cash_pile_02`
            }
        },
    }
elseif MAP == 'rdr3' then
    Currencies = {
        ["cash"] = {
            label = i18n('money'),
            symbol = '$',
            start = 25000,
            minimum = 0,
            maximum = 1000000000,
            localeDivisor = 100,
            item = { category = "liquidity", icon = "cash_dollar", weight = 0.00001 }
        },
        ["black_cash"] = {
            label = i18n('layouts.words.dirty_money'),
            symbol = '$',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            localeDivisor = 100,
            item = { category = "liquidity", icon = "black_cash_dollar", weight = 0.00001 }
        }
    }
elseif MAP == 'london' then
    Currencies = {
        ["cash"] = {
            label = i18n('money'),
            symbol = '£',
            start = CHECK_SERVER_ID("unity_london_wl") and 5000 or 2500,
            minimum = 0,
            maximum = 1000000000,
            item = {
                category = "liquidity",
                icon = "cash_pound",
                weight = 0.00001,
                description = i18n("core_currency_cash_desc"),
                objectModel = `prop_cash_pile_02`
            }
        },
        ["black_cash"] = {
            label = i18n('layouts.words.dirty_money'),
            symbol = '£',
            start = 0,
            minimum = 0,
            maximum = 1000000000,
            item = {
                category = "liquidity",
                icon = "black_cash_pound",
                weight = 0.00001,
                description = i18n("core_currency_black_cash_desc"),
                objectModel = `prop_cash_pile_02`
            }
        }
    }
elseif MAP == 'ninja' then
    Currencies = {
        ["cash"] = {
            label = 'Ryo',
            symbol = 'Ryo',
            start = 1800,
            minimum = 0,
            maximum = 100000000,
            item = { category = "liquidity", icon = "ryo", weight = 0.00001 }
        }
    }
else
    Currencies = {}
end

ItemsCategoriesNames = {
    ['liquidity'] = 'liquidities',
    ['consumable'] = 'consumables',
    ['weapon'] = 'weapons',
    ['weapon_clip'] = 'weapons_clips',
    ['weapon_component'] = 'weapons_components',
    ['clothes'] = 'clothes',
    ['documents'] = 'documents',
    ['keys'] = 'keys',
    ['case'] = 'cases',
    ["tool"] = "tools",
    ['device'] = 'devices',
    ['medic'] = 'medics',
    ['material'] = 'materials',
    ['valuable'] = 'valuables',
    ['drug'] = 'drugs',
    ['other'] = 'others'
}

if MATCH_PROJECT('rp:ninja') then
    ItemsCategoriesNames['jutsu_scroll'] = 'jutsu_scrolls'
end

StorageSlotsBonusPerRank = {
    { rank = 'mvp', slots = 4 },
    { rank = 'elite', slots = 4 },
    { rank = 'prestige', slots = 4 }
}

local WEP_WEIGHT_MULT = 2.0

if GAMENAME == 'gta5' then
    DefaultPed = `mp_m_freemode_01`
    Peds = {
        { hash = `mp_m_freemode_01`, name = 'male', public = true, freemode = true, male = true },
        { hash = `mp_f_freemode_01`, name = 'female', public = true, freemode = true, female = true },
    }

    WeaponsGroups = {
        ['group_unknown'] = { weight = 0.1, noAmmo = true },
        ['group_unarmed'] = { weight = 0.1, noAmmo = true },
        ['group_melee'] = { weight = 0.2, noAmmo = true },
        ['group_shotgun'] = { weight = 2.2 * WEP_WEIGHT_MULT },
        ['group_pistol'] = { weight = 0.6 * WEP_WEIGHT_MULT },
        ['group_smg'] = { weight = 2.0 * WEP_WEIGHT_MULT },
        ['group_rifle'] = { weight = 2.8 * WEP_WEIGHT_MULT },
        ['group_mg'] = { weight = 3.6 * WEP_WEIGHT_MULT },
        ['group_sniper'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_heavy'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_thrown'] = { weight = 0.1, noAmmo = true },
        ['group_stungun'] = { weight = 0.1, noAmmo = true },
        ['group_petrolcan'] = { weight = 0.4, noAmmo = true },
        ['group_fireextinguisher'] = { weight = 0.6, noAmmo = false },
        ['group_metaldetector'] = { weight = 0.2, noAmmo = true },
        ['group_digiscanner'] = { weight = 0.2, noAmmo = true },
        ['group_hackingdevice'] = { weight = 0.2, noAmmo = true },
        ['group_tranqilizer'] = { weight = 0.2, noAmmo = true }
    }

    WeaponsClips = {
        ['pistol_clip'] = { ammo = 'AMMO_PISTOL', group = 'group_pistol', label = i18n('core_clip_pistol'), icon = 'pistol_clip', description = i18n("core_clip_pistol_desc") },
        ['smg_clip'] = { ammo = 'AMMO_SMG', group = 'group_smg', label = i18n('core_clip_smg'), icon = 'smg_clip', description = i18n("core_clip_smg_desc") },
        ['rifle_clip'] = { ammo = 'AMMO_RIFLE', group = 'group_rifle', label = i18n('core_clip_rifle'), icon = 'rifle_clip', description = i18n("core_clip_rifle_desc") },
        ['mg_clip'] = { ammo = 'AMMO_MG', group = 'group_mg', label = i18n('core_clip_mg'), icon = 'mg_clip', description = i18n("core_clip_mg_desc") },
        ['shotgun_clip'] = { ammo = 'AMMO_SHOTGUN', group = 'group_shotgun', label = i18n('core_clip_shotgun'), icon = 'shotgun_clip', description = i18n("core_clip_shotgun_desc") },
        ['sniper_clip'] = { ammo = 'AMMO_SNIPER', group = 'group_sniper', label = i18n('core_clip_sniper'), icon = 'sniper_clip', description = i18n("core_clip_sniper_desc") },
        ['flaregun_clip'] = { ammo = 'AMMO_FLAREGUN', group = 'group_pistol', label = i18n('core_clip_flaregun'), icon = 'flaregun_clip', description = i18n("core_clip_flaregun_desc") },
        ['rpg_clip'] = { ammo = 'AMMO_RPG', group = 'group_heavy', label = i18n('core_clip_rpg'), description = i18n("core_clip_rpg_desc") },
        ['minigun_clip'] = { ammo = 'AMMO_MINIGUN', group = 'group_heavy', label = i18n('core_clip_minigun'), description = i18n("core_clip_minigun_desc") },
        ['smoke_grenade_clip'] = { ammo = 'AMMO_GRENADELAUNCHER_SMOKE', group = 'group_thrown', label = i18n('core_clip_smoke_grenade'), description = i18n("core_clip_smoke_grenade_desc") },
        ['paintball_clip'] = { ammo = 'AMMO_PBALL', weapons = { 'weapon_destroyer', 'weapon_destroyer2', 'weapon_tarantula' }, group = 'group_pistol', label = i18n('core_clip_paintball'), icon = 'pistol_clip', description = i18n("core_clip_paintball_desc") }
    }

    Skills = {}
elseif GAMENAME == 'rdr3' then
    DefaultPed = `mp_male`
    Peds = {
        { hash = `mp_male`, name = "Homme", public = true, freemode = true, male = true },
        { hash = `mp_female`, name = "Femme", public = true, freemode = true, female = true }
    }

    WeaponsGroups = {
        ['group_melee'] = { weight = 0.2, noAmmo = true },
        ['group_bow'] = { weight = 0.2 * WEP_WEIGHT_MULT },
        ['group_shotgun'] = { weight = 2.2 * WEP_WEIGHT_MULT },
        ['group_pistol'] = { weight = 0.6 * WEP_WEIGHT_MULT },
        ['group_revolver'] = { weight = 0.8 * WEP_WEIGHT_MULT },
        ['group_repeater'] = { weight = 2.0 * WEP_WEIGHT_MULT },
        ['group_rifle'] = { weight = 2.8 * WEP_WEIGHT_MULT },
        ['group_sniper'] = { weight = 4.2 * WEP_WEIGHT_MULT },
        ['group_thrown'] = { weight = 0.1, noAmmo = true },
        ['group_fishingrod'] = { weight = 0.1, noAmmo = true },
        ['group_lasso'] = { weight = 0.1, noAmmo = true },
        ['group_held'] = { weight = 0.4, noAmmo = true },
        ['group_petrolcan'] = { weight = 0.4, noAmmo = true }
    }

    WeaponsClips = {
        ['pistol_clip'] = { ammo = 'AMMO_PISTOL', group = 'group_pistol', label = i18n('core_clip_pistol') },
        ['revolver_clip'] = { ammo = 'AMMO_REVOLVER', group = 'group_revolver', label = 'Chargeur de revolver' },
        ['rifle_clip'] = { ammo = 'AMMO_RIFLE', group = 'group_rifle', label = i18n('core_clip_rifle') },
        ['repeater_clip'] = { ammo = 'AMMO_REPEATER', group = 'group_repeater', label = 'Chargeur d\'arme à répétition' },
        ['shotgun_clip'] = { ammo = 'AMMO_SHOTGUN', group = 'group_shotgun', label = i18n('core_clip_shotgun'), icon = 'shotgun_clip' },
        ['shotgun_slug_explosive_clip'] = { ammo = 'AMMO_SHOTGUN_SLUG_EXPLOSIVE', weapons = { 'weapon_shotgun_sawedoff' }, label = 'Chargeur explosif de fusil à pompe', icon = 'shotgun_slug_explosive_clip' },
        ['arrow_pack'] = { ammo = 'AMMO_ARROW', group = 'group_bow', label = 'Carquois de flèches', icon = 'arrow_pack' },
        ['22_clip'] = { ammo = 'AMMO_22', label = 'Chargeur de fusil .22' },
        ['rifle_elephant_clip'] = { ammo = 'AMMO_RIFLE_ELEPHANT', label = 'Chargeur de fusil éléphant' },
        ['rifle_springfield_clip'] = { ammo = 'AMMO_RIFLE', weapons = { 'weapon_rifle_springfield' }, label = 'Chargeur de fusil springfield' },
    }

    CustomClipSizes = {
        ['weapon_bow'] = 10,
        ['weapon_rifle_springfield'] = 10
    }

    Skills = {
        ['medicine'] = { label = 'Médecine', maximum = 100, description = 'Être expert(e) en médecine vous donne la possibilité de réanimer.' },
        ['logging'] = { label = 'Bûcheronnage', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à obtenir du bois.' },
        ['craft'] = { label = 'Artisanat', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à fabriquer.' },
        ['farmer'] = { label = 'Ferme', maximum = 100, description = 'Plus vous maîtrisez cette compétence et plus vous devenez un(e) fermier/ère performant(e).' },
        ['horse_trainer'] = { label = 'Dressage de chevaux', maximum = 100, description = 'Plus vous maîtrisez cette compétence et moins vous mettez de temps à apprivoiser des chevaux.' },
    }
end

SkillsStages = {
    [0] = 'Novice',
    [25] = 'Amateur',
    [50] = 'Intermédiaire',
    [75] = 'Professionnel',
    [100] = 'Expert'
}

Documents = {
    {
        label = i18n('core_doc_visa_work'),
        name = 'visa_work',
        icon = 'visa_work',
        description = i18n("core_doc_visa_work_desc"),
        price = 15000,
        duration = 7 * (24 * 60 * 60)
    },
    {
        label = i18n('core_doc_visa_tourist'),
        name = 'visa_tourist',
        icon = 'visa_tourist',
        description = i18n("core_doc_visa_tourist_desc"),
        price = 15000,
        duration = 1 * (24 * 60 * 60)
    },
    {
        label = i18n('core_doc_green_card'),
        name = 'green_card',
        icon = 'green_card',
        description = i18n("core_doc_green_card_desc"),
        price = 15000
    },
    {
        label = i18n('layouts.words.id_card'),
        name = 'id_card',
        icon = 'id_card',
        description = i18n("core_doc_id_card_desc"),
        price = 15000
    },
    {
        label = i18n('core_doc_driver_license'),
        name = 'driver_license',
        icon = 'driver_license',
        description = i18n("core_doc_driver_license_desc"),
        disableRemoval = true,
        disableCreation = true
    },
    {
        label = i18n('weapon_permit'),
        name = 'weapon_license',
        icon = 'weapon_license',
        description = i18n("core_doc_weapon_license_desc"),
        disableRemoval = true,
        disableCreation = true
    }
}
