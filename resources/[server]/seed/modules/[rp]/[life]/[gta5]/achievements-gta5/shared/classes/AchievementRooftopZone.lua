--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local AchievementRooftopZone = Class.Define("AchievementRooftopZone", { extends = worldEditorMod.WorldNode, manual = true })

function AchievementRooftopZone.GetEditorFields()
    return {
        { name = "coords", label = 'editor_label_position', type = "vector3", spawnPosition = true },
        { name = "radius", label = 'radius', type = "number", min = 0, default = 25.0 }
    }
end

function AchievementRooftopZone.GetEditorProperties()
    return {
        label = i18n('node_type_achievement_rooftop_zones_label'),
        icon = "roofing",
        description = i18n('node_type_achievement_rooftop_zones_description')
    }
end

m.AchievementRooftopZone = AchievementRooftopZone
worldEditorMod.RegisterNodeType("achievement-rooftop-zones", AchievementRooftopZone)
