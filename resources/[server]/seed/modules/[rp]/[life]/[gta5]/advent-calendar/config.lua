--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

local CHRISTMAS_CHAMELEON <const> = { Type = "item", Name = "chameleon_spray", Label = "C'est Noël !", Extra = { chameleonId = 15 } }

local CLASSIC_REWARDS <const> = {
    { { Type = "bank", Amount = 25000 } },
    { { Type = "shop_tokens", Amount = 25 } },
    { { Type = "item", Name = "repairkit", Amount = 2 } },
    { { Type = "shop_tokens", Amount = 25 } },
    { { Type = "shop_tokens", Amount = 50 } },
    { { Type = "item", Name = "chess_set", Amount = 1 } },
    { { Type = "item", Name = "graffiti_kit", Amount = 1 } },
    { { Type = "shop_tokens", Amount = 75 } },
    { { Type = "item", Name = "advanced_lockpick", Amount = 2 } },
    { { Type = "shop_tokens", Amount = 75 } },
    { { Type = "shop_tokens", Amount = 100 } },
    { { Type = "bank", Amount = 18000 } },
    { { Type = "shop_tokens", Amount = 125 } },
    { { Type = "item", Name = "monopoly_box", Amount = 1 } },
    { { Type = "shop_tokens", Amount = 125 } },
    { { Type = "item", Name = "boombox", Amount = 1 } },
    { { Type = "shop_tokens", Amount = 150 } },
    { { Type = "bank", Amount = 30000 } },
    { { Type = "shop_tokens", Amount = 175 } },
    { { Type = "item", Name = "pistol_clip", Amount = 20 } },
    { { Type = "shop_tokens", Amount = 200 } },
    { { Type = "item", Name = "connect4_set", Amount = 1 } },
    { { Type = "item", Name = "lucky_scratch", Amount = 5 } },
    { { Type = "shop_tokens", Amount = 375 } },
}

local PRESTIGE_REWARDS = {
    { { Type = "item", Name = "repairkit", Amount = 3 } },
    { { Type = "shop_tokens", Amount = 100 } },
    { { Type = "shop_tokens", Amount = 150 } },
    { { Type = "shop_tokens", Amount = 170 } },
    { { Type = "item", Name = "lucky_scratch", Amount = 5 } },
    { { Type = "bank", Amount = 45000 } },
    { { Type = "shop_tokens", Amount = 200 } },
    { { Type = "item", Name = "kevlar", Amount = 1 }, { Type = "item", Name = "kevlar", Amount = 1 } },
    { { Type = "item", Name = "weapon_candycane", Amount = 1 } },
    { { Type = "shop_tokens", Amount = 250 } },
    { { Type = "item", Name = "bandage", Amount = 5 } },
    { { Type = "bank", Amount = 25000 } },
    { { Type = "shop_tokens", Amount = 270 } },
    { { Type = "item", Name = "weapon_pistolxmas", Amount = 1 } },
    { { Type = "shop_tokens", Amount = 320 } },
    { { Type = "item", Name = "camera", Amount = 1 }, { Type = "item", Name = "armor_plate", Amount = 2 } },
    { { Type = "item", Name = "boombox", Amount = 1 }, { Type = "item", Name = "booster-pack", Amount = 10 } },
    { { Type = "shop_tokens", Amount = 375 } },
    { { Type = "item", Name = "pistol_clip", Amount = 10 } },
    { { Type = "shop_tokens", Amount = 420 } },
    { { Type = "item", Name = "metal_detector", Amount = 1 } },
    { { Type = "item", Name = "name_change_potion", Amount = 1 } },
    { { Type = "vehicle", Model = "skart", Label = "Kart" } },
    { { Type = "shop_tokens", Amount = 1000 } },
}

if CHECK_SERVER_ID("unity_legacy") then
    PRESTIGE_REWARDS = {
        { { Type = "item", Name = "repairkit", Amount = 5 } },
        { { Type = "shop_tokens", Amount = 100 } },
        { { Type = "shop_tokens", Amount = 150 } },
        { { Type = "shop_tokens", Amount = 170 } },
        { { Type = "item", Name = "lucky_scratch", Amount = 3 } },
        { CHRISTMAS_CHAMELEON },
        { { Type = "item", Name = "kevlar", Amount = 1 }, { Type = "item", Name = "kevlar", Amount = 1 } },
        { { Type = "shop_tokens", Amount = 200 } },
        { { Type = "item", Name = "weapon_candycane", Amount = 1 } },
        { { Type = "shop_tokens", Amount = 270 } },
        { { Type = "shop_tokens", Amount = 320 } },
        { { Type = "item", Name = "robbed_watch", Amount = 1 } },
        { { Type = "shop_tokens", Amount = 375 } },
        { { Type = "vehicle", Model = "skart", Label = "Kart" } },
        { { Type = "item", Name = "graffiti_kit", Amount = 1 } },
        { { Type = "item", Name = "metal_detector", Amount = 1 } },
        { { Type = "item", Name = "boombox", Amount = 1 }, { Type = "item", Name = "lucky_scratch", Amount = 5 } },
        { { Type = "shop_tokens", Amount = 420 } },
        { { Type = "item", Name = "camera", Amount = 1 }, { Type = "item", Name = "armor_plate", Amount = 2 } },
        { { Type = "item", Name = "bandage", Amount = 3 } },
        { { Type = "clothing", Name = "bag", Weight = 50 } },
        { { Type = "shop_tokens", Amount = 575 } },
        { { Type = "instapic" } },
        { { Type = "item", Name = "weapon_deaglexmas", Amount = 1 }, { Type = "item", Name = "pistol_clip", Amount = 15 } },
    }
end

CFG.Calendars = {
    {
        Id = "classic",
        Item = "advent_calendar",
        OpenedItem = "advent_calendar_opened",
        Label = "Calendrier de l'Avent",
        Description = "Une case à ouvrir chaque jour de décembre, jusqu'au 24.",
        Rewards = CLASSIC_REWARDS,
    },
    {
        Id = "prestige",
        Item = "advent_calendar_prestige",
        OpenedItem = "advent_calendar_prestige_opened",
        Label = "Calendrier de l'Avent Prestige",
        Description = "Le calendrier doré : une case par jour de décembre, avec de plus beaux cadeaux.",
        Rewards = PRESTIGE_REWARDS,
    },
}

Modules.Get("advent-calendar"):CFG(CFG)
