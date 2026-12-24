--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicDrugSeller = m.PublicDrugSeller

function PublicDrugSeller.New(baseNode, coords, model)
    local self = PublicDrugSeller:Adopt(baseNode)
    self.coords = coords
    self.model = model

    self:Spawn()

    return self
end

function PublicDrugSeller:Spawn()
    self.npc = npcsMod.CreateLocalNpc(self.model, self.coords.xyz, self.coords.w, i18n("seed_seller"), function(npc)
        m.OpenSellerBuyMenu(self.id, self.npc)
    end)
end

function PublicDrugSeller:Destroy()
    PublicDrugSeller.Super.Destroy(self)

    if self.npc then
        self.npc:Destroy()
        self.npc = nil
    end
end

function PublicDrugSeller.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    local model = clData.model
    if not model and type(clData.models) == 'table' and #clData.models > 0 then
        model = clData.models[math.random(1, #clData.models)]
    end

    return PublicDrugSeller.New(baseNode, vector4(coords.x, coords.y, coords.z, coords.w or 0.0), model or 'g_m_y_ballaorig_01')
end
