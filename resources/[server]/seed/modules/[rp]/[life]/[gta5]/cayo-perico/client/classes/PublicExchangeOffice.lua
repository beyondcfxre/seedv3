--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cayo-perico')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicExchangeOffice = m.PublicExchangeOffice

function PublicExchangeOffice.New(baseNode, npc, exchanges, blip)
    local self = PublicExchangeOffice:Adopt(baseNode)
    self.npc = npc
    self.exchanges = exchanges or {}
    self.blip = blip

    self:Spawn()

    return self
end

function PublicExchangeOffice:Spawn()
    self.npc.interactions = {
        {
            label = i18n("currency_exchange"),
            onSelect = function()
                m.OpenExchangeOfficeMenu(self)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
    end)
end

function PublicExchangeOffice.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicExchangeOffice.New(baseNode, npc, clData.exchanges, blip)
end
