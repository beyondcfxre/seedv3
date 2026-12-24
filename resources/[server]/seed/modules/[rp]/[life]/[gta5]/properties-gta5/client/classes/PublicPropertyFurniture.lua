--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('properties-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPropertyFurniture = m.PublicPropertyFurniture

function PublicPropertyFurniture.New(baseNode, label, items)
    local self = PublicPropertyFurniture:Adopt(baseNode)
    self.label = label
    self.items = items or {}

    m.InvalidateFurnitures()

    return self
end

function PublicPropertyFurniture:Destroy()
    PublicPropertyFurniture.Super.Destroy(self)
    m.InvalidateFurnitures()
end

function PublicPropertyFurniture.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicPropertyFurniture.New(baseNode, clData.label, clData.items)
end