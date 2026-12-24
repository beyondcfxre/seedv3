--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local worldEditorMod = Modules.Get("world-editor")

local AchievementEasterEgg = m.AchievementEasterEgg

function AchievementEasterEgg.New(baseNode, prop, label)
    local self = AchievementEasterEgg:Adopt(baseNode)
    self.prop = prop
    self.label = label

    self.prop.interactions = {
        {
            icon = "search",
            label = label,
            onSelect = function()
                m:EmitServer("foundEasterEgg", self.id)
            end
        }
    }

    return self
end

function AchievementEasterEgg:Destroy()
    AchievementEasterEgg.Super.Destroy(self)

    if self.prop then
        self.prop:Destroy()
        self.prop = nil
    end
end

function AchievementEasterEgg.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local prop = worldEditorMod.WorldObject.FromClientData(clData.prop)
    return AchievementEasterEgg(baseNode, prop, clData.label)
end

m.AchievementEasterEgg = AchievementEasterEgg
