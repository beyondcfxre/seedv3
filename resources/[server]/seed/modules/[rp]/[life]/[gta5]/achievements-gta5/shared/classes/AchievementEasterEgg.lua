--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local AchievementEasterEgg = Class.Define("AchievementEasterEgg", { extends = worldEditorMod.WorldNode, manual = true })

function AchievementEasterEgg.GetEditorFields()
    return {
        { name = "prop", label = 'object', type = "node", nodeType = "objects" },
        { name = "label", label = 'editor_label_interaction_text', type = "string" }
    }
end

function AchievementEasterEgg.GetEditorProperties()
    return {
        label = i18n('node_type_achievement_easter_eggs_label'),
        icon = "egg",
        description = i18n('node_type_achievement_easter_eggs_description')
    }
end

m.AchievementEasterEgg = AchievementEasterEgg
worldEditorMod.RegisterNodeType("achievement-easter-eggs", AchievementEasterEgg)
