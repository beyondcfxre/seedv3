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

local PublicFlight = m.PublicFlight

function PublicFlight.New(baseNode, npc, to, spawnCoords, takeoff, flight, landing, landingCamCoords, planeModel, passengerModel, takeoffTime, flightTime, landingTime, price, blip)
    local self = PublicFlight:Adopt(baseNode)
    self.npc = npc
    self.to = to
    self.spawnCoords = spawnCoords
    self.takeoff = takeoff
    self.flight = flight
    self.landing = landing
    self.landingCamCoords = landingCamCoords
    self.planeModel = planeModel
    self.passengerModel = passengerModel
    self.takeoffTime = takeoffTime
    self.flightTime = flightTime
    self.landingTime = landingTime
    self.price = price
    self.blip = blip

    self:Spawn()

    return self
end

function PublicFlight:Spawn()
    self.npc.interactionTitle = i18n('travel')
    self.npc.interactions = {
        {
            label = i18n('cayo_travel'),
            icon = 'user',
            onSelect = function()
                m.OpenTravelMenu(self)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, 'WORLD_HUMAN_GUARD_STAND', -1, false)
    end)
end

function PublicFlight.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicFlight.New(
        baseNode,
        npc,
        clData.to,
        clData.spawnCoords and vector3(clData.spawnCoords.x, clData.spawnCoords.y, clData.spawnCoords.z) or nil,
        clData.takeoff and vector4(clData.takeoff.x, clData.takeoff.y, clData.takeoff.z, clData.takeoff.w or 0.0) or nil,
        clData.flight and vector4(clData.flight.x, clData.flight.y, clData.flight.z, clData.flight.w or 0.0) or nil,
        clData.landing and vector4(clData.landing.x, clData.landing.y, clData.landing.z, clData.landing.w or 0.0) or nil,
        clData.landingCamCoords and vector3(clData.landingCamCoords.x, clData.landingCamCoords.y, clData.landingCamCoords.z) or nil,
        clData.planeModel,
        clData.passengerModel,
        clData.takeoffTime,
        clData.flightTime,
        clData.landingTime,
        clData.price,
        blip
    )
end
