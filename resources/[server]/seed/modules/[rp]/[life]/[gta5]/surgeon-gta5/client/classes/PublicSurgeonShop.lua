--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('surgeon-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicSurgeonShop = m.PublicSurgeonShop

function PublicSurgeonShop.New(baseNode, npc, blip)
    local self = PublicSurgeonShop:Adopt(baseNode)
    self.npc = npc
    self.blip = blip

    self:Spawn()

    return self
end

function PublicSurgeonShop:Spawn()
    self.npc.interactions = {
        {
            label = i18n('surgeon'),
            onSelect = function()
                m.OpenSurgeon(self.id)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
    end)
end

function PublicSurgeonShop.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicSurgeonShop.New(baseNode, npc, blip)
end

m.PublicSurgeonShop = PublicSurgeonShop