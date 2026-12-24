--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-doctors-gta5")

local worldEditorMod = Modules.Get("world-editor")

local npcsMod = Modules.Get("npcs")

local PublicIllegalDoctor = m.PublicIllegalDoctor

function PublicIllegalDoctor.New(baseNode, npc, healPrice, revivePrice)
    local self = PublicIllegalDoctor:Adopt(baseNode)
    self.npc = npc
    self.healPrice = healPrice
    self.revivePrice = revivePrice

    self:Spawn()

    return self
end

function PublicIllegalDoctor:Spawn()
    self.npc.interactions = {
        {
            label = i18n("illegal_doctor_npc"),
            onSelect = function()
                m.OpenDoctorMenu(self)
            end
        }
    }

    self.npc:on("streamedIn", function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
    end)
end

function PublicIllegalDoctor.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    return PublicIllegalDoctor.New(baseNode, npc, clData.healPrice, clData.revivePrice)
end
