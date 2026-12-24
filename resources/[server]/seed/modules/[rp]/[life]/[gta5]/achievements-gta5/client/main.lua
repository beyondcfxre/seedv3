--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local ui = Modules.Get("ui")

m:OnNet("loaded", function(achievements, playTime)
    m.StartTracking(achievements, playTime)
    ui.SendHud({ action = "pauseMenu_setAchievements", achievements = achievements })
end)

m:OnNet("unlocked", function(tierGoal, rarity, entry)
    m.OnUnlocked(entry)
    ui.SendHud({ action = "pauseMenu_unlockAchievement", achievement = entry })
    ui.PushAchievement({ tier = rarity, achievement = entry.id, goal = tierGoal, icon = entry.icon })
end)

m:OnNet("progressed", function(entries)
    ui.SendHud({ action = "pauseMenu_updateAchievements", achievements = entries })
end)

m:OnNet("firstLegendary", function(playerName, achievementId)
    ui.SendHud({ action = "pauseMenu_firstLegendary", title = SERVER_NAME, name = playerName, id = achievementId })
end)
