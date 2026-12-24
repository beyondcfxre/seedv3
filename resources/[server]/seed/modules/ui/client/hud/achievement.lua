--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local ACHIEVEMENT_TIERS <const> = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }

local heldAchievements = {}

local function isHudOnScreen()
    return m.hudVisible and not SEED.IsScreenFadedOut() and not SEED.IsScreenFadingOut()
end

function m.ShowHeldAchievements()
    if not isHudOnScreen() then
        return
    end

    local held <const> = heldAchievements
    heldAchievements = {}

    for i = 1, #held do
        m.SendHud({ action = "hud_pushAchievement", achievement = held[i] })
    end
end

function m.PushAchievement(achievement)
    if not isHudOnScreen() then
        heldAchievements[#heldAchievements + 1] = achievement
        return
    end

    m.SendHud({ action = "hud_pushAchievement", achievement = achievement })
end

if DEV then
    SEED.AddCommand("achievement", function(_, args)
        m.PushAchievement({
            tier = ACHIEVEMENT_TIERS[args[1]] or ACHIEVEMENT_TIERS.rare,
            title = #args > 1 and table.concat(args, " ", 2) or "Maître de Los Santos",
            description = "Vous avez exploré l'intégralité des quartiers et secrets de la ville.",
            icon = m:GetCfxNuiPath("vue-ui/dist/hud/trophy.png"),
            duration = 8000
        })
    end, {
        help = "Affiche un succès dans le HUD.",
        params = {
            { name = "tier", help = "common | uncommon | rare | epic | legendary", optional = true },
            { name = "titre", help = "Titre du succès", optional = true, spaced = true }
        }
    }, { everyone = true })
end
