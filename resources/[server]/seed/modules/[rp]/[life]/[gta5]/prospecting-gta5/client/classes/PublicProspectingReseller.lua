--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prospecting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicProspectingReseller = m.PublicProspectingReseller

function PublicProspectingReseller.New(baseNode, npc, blip)
    local self = PublicProspectingReseller:Adopt(baseNode)
    self.npc = npc
    self.blip = blip

    self:Spawn()

    return self
end

function PublicProspectingReseller:Spawn()
    self.npc.interactions = {
        {
            label = i18nU('prospecting_dealer'),
            onSelect = function()
                m.currentNpc = self.npc

                if not m.OpenDealerMenu(self.id, self.npc) then
                    m.currentNpc = nil
                end
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(false), -1, false)
    end)
end

function PublicProspectingReseller.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicProspectingReseller.New(baseNode, npc, blip)
end

m.PublicProspectingReseller = PublicProspectingReseller
