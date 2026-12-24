--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DetectorItem = 'metal_detector'
CFG.DetectorModel = `w_am_metaldetector`
CFG.DetectorGroup = `prospecting_detector`

CFG.DetectorAttach = {
    boneTag = 18905,
    offset = vec3(0.15, 0.1, 0.0),
    rotation = vec3(270.0, 90.0, 80.0)
}

CFG.ScanAnim = { dict = 'mini@golfai', anim = 'wood_idle_a' }

CFG.DigAnims = {
    { dict = 'amb@world_human_gardener_plant@male@enter', anim = 'enter', maxMs = 800 },
    { dict = 'amb@world_human_gardener_plant@male@base',  anim = 'base',  maxMs = 900 },
    { dict = 'amb@world_human_gardener_plant@male@exit',  anim = 'exit' }
}

CFG.DigAnimBlendMs = 150

CFG.CoilForwardOffset = 0.75
CFG.CoilHeightOffset = -0.75

CFG.ScanRefreshIntervalMs = 100

CFG.WalkMoveRate = 1.35

CFG.DefaultDifficulty = 1.0

CFG.DigDistance = 1.2
CFG.DigDistanceTolerance = 1.5
CFG.DigCooldownMs = 2000
CFG.DigTimeoutMs = 15000

CFG.DigMinDurationMs = 1200

CFG.SpotSyncRange = 35.0

CFG.SectorCheckIntervalMs = 1000
CFG.IdleCheckIntervalMs = 5000

CFG.RespawnDelayMs = 3 * 60 * 1000
CFG.RespawnJitterMs = 2 * 60 * 1000
CFG.RespawnCheckIntervalMs = 15000

CFG.SpotLifetimeMs = 30 * 60 * 1000
CFG.SpotLifetimeJitterMs = 30 * 60 * 1000

CFG.ZoneBlip = {
    sprite = 472,
    scale = 1.2,
    colour = 46,
    radiusAlpha = 110,
    radiusDisplay = 8
}

if MAP == 'london' then
    CFG.Zones = {}
    CFG.Npcs = {}
else
    CFG.Zones = {
        {
            name = 'vespucci',
            coords = vec3(-1235.0, -1500.0, 4.0),
            radius = 220.0,
            spotCount = 12,
            loot = 'beach'
        },
        {
            name = 'del_perro',
            coords = vec3(-1700.0, -1080.0, 6.0),
            radius = 170.0,
            spotCount = 10,
            loot = 'beach'
        },
        {
            name = 'paleto',
            coords = vec3(-120.0, 6480.0, 2.0),
            radius = 200.0,
            spotCount = 12,
            loot = 'beach'
        },
        {
            name = 'mount_gordo',
            coords = vec3(1580.0, 6620.0, 5.0),
            radius = 200.0,
            spotCount = 10,
            loot = 'wreck'
        }
    }

    CFG.Npcs = {
        { coords = vector4(-1229.580, -1446.436, 3.300, 217.484) },
    }
end

CFG.NpcModel = `a_m_m_hillbilly_02`

CFG.LootTables = {
    beach = {
        { item = 'rusty_can',     chance = 40 },
        { item = 'old_coin',      chance = 25, amount = { 1, 3 } },
        { item = 'silver_ring',   chance = 18 },
        { item = 'antique_watch', chance = 12 },
        { item = 'gold_nugget',   chance = 4 },
        { item = 'war_medal',     chance = 1 }
    },
    wreck = {
        { item = 'rusty_can',     chance = 30 },
        { item = 'old_coin',      chance = 20, amount = { 1, 4 } },
        { item = 'silver_ring',   chance = 15 },
        { item = 'antique_watch', chance = 18 },
        { item = 'gold_nugget',   chance = 12 },
        { item = 'war_medal',     chance = 5 }
    }
}

CFG.Items = {
    ['rusty_can'] = { labelKey = 'prospecting_item_rusty_can', icon = 'rusty_can', weight = 0.2, price = 30, description = "Une canette rouillée. Le trésor du jour, hélas." },
    ['old_coin'] = { labelKey = 'prospecting_item_old_coin', icon = 'old_coin', weight = 0.1, price = 210, description = "Une vieille pièce. Elle a vu passer plus de mains que vous." },
    ['silver_ring'] = { labelKey = 'prospecting_item_silver_ring', icon = 'silver_ring', weight = 0.1, price = 480, description = "Une bague en argent. Quelqu'un la cherche peut-être… ou pas." },
    ['antique_watch'] = { labelKey = 'prospecting_item_antique_watch', icon = 'antique_watch', weight = 0.3, price = 930, description = "Une montre ancienne. Elle ne donne plus l'heure, mais se revend bien." },
    ['gold_nugget'] = { labelKey = 'prospecting_item_gold_nugget', icon = 'gold_nugget', weight = 0.5, price = 1750, description = "Une pépite d'or. Bien plus brillante que votre compte en banque." },
    ['war_medal'] = { labelKey = 'prospecting_item_war_medal', icon = 'war_medal', weight = 0.2, price = 2600, description = "Une médaille de guerre. Un morceau d'histoire à ne pas vendre au kilo." }
}

Modules.Get("prospecting-gta5"):CFG(CFG)
