--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local AchievementRooftopZone = m.AchievementRooftopZone

function AchievementRooftopZone.New(baseNode, coords, radius)
    local self = AchievementRooftopZone:Adopt(baseNode)
    self.coords = coords
    self.radius = radius

    return self
end

function AchievementRooftopZone.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return AchievementRooftopZone(baseNode, coords, clData.radius)
end

m.AchievementRooftopZone = AchievementRooftopZone
