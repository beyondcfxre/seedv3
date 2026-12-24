--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("items-ovens-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicItemsOven = m.PublicItemsOven

local OVEN_MODEL <const> = "bzzz_prop_recycler_a"

function PublicItemsOven.New(baseNode, coords, societies)
    local self = PublicItemsOven:Adopt(baseNode)
    self.model = OVEN_MODEL
    self.coords = coords
    self.societies = societies
    self.interactionDistance = 2.0

    self.interactions = {
        {
            label = i18n("ovens_open"),
            icon = "cooking-pot",
            showWhen = function()
                return m.FindMemberSociety(self.societies) ~= nil
            end,
            onSelect = function()
                m.OpenOven(self)
            end,
        }
    }

    return self
end

function PublicItemsOven:MoveEditorEntity(clData)
    return PublicItemsOven.Super.MoveEditorEntity(self, { model = OVEN_MODEL, coords = clData.coords })
end

function PublicItemsOven.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w)
    local self = PublicItemsOven.New(baseNode, coords, clData.societies)

    self:CreateStreamableObject()

    return self
end

m.PublicItemsOven = PublicItemsOven
