--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banking-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicBank = m.PublicBank

function PublicBank.New(baseNode, coords, isMain, interactionDistance, advisors, blip)
    local self = PublicBank:Adopt(baseNode)
    self.coords = coords
    self.isMain = isMain
    self.interactionDistance = interactionDistance
    self.advisors = advisors or {}
    self.blip = blip

    self:Spawn()

    return self
end

local ADVISOR_INTERACTION_DISTANCE <const> = 4.0

function PublicBank:Spawn()
    local interactionLabel = i18n(self.isMain and 'banker' or 'advisor')

    for i = 1, #self.advisors do
        local advisor = self.advisors[i]
        advisor.interactionDistance = self.interactionDistance or ADVISOR_INTERACTION_DISTANCE

        advisor.interactions = {
            {
                label = interactionLabel,
                onSelect = function()
                    m.OpenBankingMenu(self, advisor)
                end
            }
        }

        advisor:on('streamedIn', function(pedHandle)
            TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
        end)
    end
end

function PublicBank.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    local advisors = {}
    for i = 1, #clData.advisors do
        local advisorData = clData.advisors[i]
        advisors[i] = npcsMod.WorldNpc.FromClientData(advisorData)
    end

    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicBank.New(baseNode, clData.coords, clData.isMain, clData.interactionDistance, advisors, blip)
end
