--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('car-rental-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicCarRental = m.PublicCarRental

function PublicCarRental.New(baseNode, npc, outCoords, vehicles, blip)
    local self = PublicCarRental:Adopt(baseNode)
    self.npc = npc
    self.outCoords = outCoords
    self.vehicles = vehicles or {}
    self.blip = blip

    self:Spawn()

    return self
end

function PublicCarRental:Spawn()
    self.npc.hintDistance = self.npc.interactionDistance * 2
    self.npc:SetInteractions({
        {
            label = i18n('vehicles_rental_npc'),
            onSelect = function()
                m.OpenCarRentalUI(self)
            end
        }
    })

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(), -1, false)
    end)
end

function PublicCarRental:Destroy()
    PublicCarRental.Super.Destroy(self)

    m.CloseCarRentalUI(self)
end

function PublicCarRental.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicCarRental.New(baseNode, npc, clData.outCoords, clData.vehicles, blip)
end
