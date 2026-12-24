--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-shop-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPetsShopPet = m.PublicPetsShopPet

function PublicPetsShopPet.New(baseNode, uniqueId, model, label, price, female, interactingScenario, idlingScenario, category)
    local self = PublicPetsShopPet:Adopt(baseNode)
    self.uniqueId = uniqueId
    self.model = model
    self.label = label
    self.price = price
    self.female = female
    self.interactingScenario = interactingScenario
    self.idlingScenario = idlingScenario
    self.category = category
    return self
end

function PublicPetsShopPet.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicPetsShopPet.New(baseNode, clData.uniqueId, clData.model, clData.label, clData.price, clData.female, clData.interactingScenario, clData.idlingScenario, clData.category)
end
