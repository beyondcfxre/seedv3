--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCraftingRecipe = m.PublicCraftingRecipe

function PublicCraftingRecipe.New(baseNode, name, description, timeSecs, failRate, cost, result, ingredients, repair)
    local self = PublicCraftingRecipe:Adopt(baseNode)
    self.name = name
    self.description = description
    self.timeSecs = timeSecs
    self.failRate = failRate
    self.cost = cost
    self.result = result
    self.ingredients = ingredients
    self.repair = repair == true
    return self
end

function PublicCraftingRecipe.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicCraftingRecipe.New(baseNode, clData.name, clData.description, clData.timeSecs, clData.failRate, clData.cost, clData.result, clData.ingredients, clData.repair)
end

m.PublicCraftingRecipe = PublicCraftingRecipe