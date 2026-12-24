--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local RestaurantPreset = m.RestaurantPreset

function RestaurantPreset.New(baseNode, label, recipes, itemLabels)
    local self = RestaurantPreset:Adopt(baseNode)
    self.label = label
    self.recipes = recipes or {}
    self.itemLabels = itemLabels or {}
    return self
end

function RestaurantPreset.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return RestaurantPreset.New(baseNode, clData.label, clData.recipes, clData.itemLabels)
end
