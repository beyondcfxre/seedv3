--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicArmoryShop = m.PublicArmoryShop

function PublicArmoryShop.New(baseNode, npc, blip, clData)
    local self = PublicArmoryShop:Adopt(baseNode)
    self.npc = npc
    self.blip = blip
    self.coords = clData.coords
    self.gunPreviewCoords = clData.gunPreviewCoords
    self.categories = clData.categories or {}
    self.canSellParachutes = clData.canSellParachutes
    self.exclusiveParachutes = clData.exclusiveParachutes
    self.cashOnly = clData.cashOnly
    self.sellsSuppressors = clData.sellsSuppressors
    self.blockedComponents = clData.blockedComponents or {}
    self.blockedTints = clData.blockedTints or {}

    self:Spawn()

    return self
end

function PublicArmoryShop:Spawn()
    self.npc.interactions = {
        {
            label = i18n('armory'),
            onSelect = function()
                if not self:CanInteract() then
                    GAME.Notification(i18n("armories_no_access"))

                    return
                end

                m.OpenArmory(self)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
    end)
end

function PublicArmoryShop:CanInteract()
    return true
end

function PublicArmoryShop:Destroy()
    PublicArmoryShop.Super.Destroy(self)

    if self.blip then
        self.blip:emit('destroying')
        self.blip = nil
    end
end

function PublicArmoryShop.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicArmoryShop.New(baseNode, npc, blip, clData)
end

m.PublicArmoryShop = PublicArmoryShop