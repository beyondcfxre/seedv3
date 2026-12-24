--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local target = Modules.Get("target")

local AchievementHiddenSpot = m.AchievementHiddenSpot

function AchievementHiddenSpot.New(baseNode, coords, radius)
    local self = AchievementHiddenSpot:Adopt(baseNode)
    self.coords = coords
    self.radius = radius

    self.zone = target.Sphere({ coords = coords, radius = radius })
    self.zone:on("entered", function()
        m:EmitServer("enteredHiddenSpot", self.id)
    end)

    return self
end

function AchievementHiddenSpot:Destroy()
    AchievementHiddenSpot.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function AchievementHiddenSpot.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return AchievementHiddenSpot(baseNode, coords, clData.radius)
end

m.AchievementHiddenSpot = AchievementHiddenSpot
