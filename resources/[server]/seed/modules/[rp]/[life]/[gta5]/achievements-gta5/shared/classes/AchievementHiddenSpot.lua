--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local AchievementHiddenSpot = Class.Define("AchievementHiddenSpot", { extends = worldEditorMod.WorldNode, manual = true })

function AchievementHiddenSpot.GetEditorFields()
    return {
        { name = "coords", label = 'editor_label_position', type = "vector3", spawnPosition = true },
        { name = "radius", label = 'radius', type = "number", min = 0, default = 3.0 }
    }
end

function AchievementHiddenSpot.GetEditorMarkers(values)
    return {
        { type = "sphere", coords = values.coords, radius = values.radius }
    }
end

function AchievementHiddenSpot.GetEditorProperties()
    return {
        label = i18n('node_type_achievement_hidden_spots_label'),
        icon = "visibility_off",
        description = i18n('node_type_achievement_hidden_spots_description')
    }
end

m.AchievementHiddenSpot = AchievementHiddenSpot
worldEditorMod.RegisterNodeType("achievement-hidden-spots", AchievementHiddenSpot)
