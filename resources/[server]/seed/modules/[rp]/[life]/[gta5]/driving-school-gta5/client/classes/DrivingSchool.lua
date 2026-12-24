--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local DrivingSchool = m.DrivingSchool

function DrivingSchool.New(baseNode, npc, vehicleSpawn, instructorSpawn, licenses, blip)
    local self = DrivingSchool:Adopt(baseNode)
    self.npc = npc
    self.vehicleSpawn = vehicleSpawn
    self.instructorSpawn = instructorSpawn
    self.licenses = licenses or {}
    self.blip = blip

    self:Spawn()

    return self
end

function DrivingSchool:Spawn()
    self.npc.interactions = {
        {
            label = i18n('driving_school'),
            onSelect = function()
                m.OpenDrivingMenu(self)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
    end)
end

function DrivingSchool.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)

    local licenses = {}
    for i = 1, #(clData.licenses or {}) do
        licenses[i] = m.DrivingLicense.FromClientData(clData.licenses[i])
    end

    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return DrivingSchool.New(baseNode, npc, clData.vehicleSpawn, clData.instructorSpawn, licenses, blip)
end

function DrivingSchool:GetLicense(licenseType)
    for i = 1, #self.licenses do
        if self.licenses[i].licenseType == licenseType then
            return self.licenses[i]
        end
    end

    return nil
end
