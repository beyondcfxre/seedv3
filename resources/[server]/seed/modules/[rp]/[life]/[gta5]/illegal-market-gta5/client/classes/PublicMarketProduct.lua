--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-market-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicMarketProduct = m.PublicMarketProduct

function PublicMarketProduct.New(baseNode, itemId, price, description, preset, chemistIndex, name, weight)
    local self = PublicMarketProduct:Adopt(baseNode)
    self.itemId = itemId
    self.price = price
    self.description = description
    self.preset = preset
    self.chemistIndex = chemistIndex
    self.name = name
    self.weight = weight

    m.OnProductLoaded(self)

    return self
end

function PublicMarketProduct:Destroy()
    PublicMarketProduct.Super.Destroy(self)
    m.OnProductRemoved(self.id)
end

function PublicMarketProduct.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicMarketProduct.New(baseNode, clData.itemId, clData.price, clData.description, clData.preset, clData.chemistIndex, clData.name, clData.weight)
end

m.PublicMarketProduct = PublicMarketProduct