--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('diving-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicDivingZone = m.PublicDivingZone

function PublicDivingZone.New(baseNode, coords, radius, blip)
    local self = PublicDivingZone:Adopt(baseNode)
    self.coords = coords
    self.radius = radius
    self.blip = blip

    self:Spawn()

    return self
end

function PublicDivingZone:Spawn()
    local zoneId = self.id
    local coords = self.coords

    self.zone = target.Circle({ coords = coords - vec3(0.0, 0.0, 1.0), radius = self.radius, z = { -200.0, 200.0 } })

    self.radiusBlip = GAME.RegisterBlip(coords, true)
        :SetColour(3)
        :SetAlpha(110)
        :SetRadius(self.radius)
        :Init()

    self.zone:on("entered", function()
        m.currentZoneIdx = zoneId
        m.StartDivingThread()
    end)

    self.zone:on("exited", function()
        m.currentZoneIdx = nil
    end)
end

function PublicDivingZone:Destroy()
    PublicDivingZone.Super.Destroy(self)

    if m.currentZoneIdx == self.id then
        m.currentZoneIdx = nil
    end

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
    if self.radiusBlip then
        self.radiusBlip:Destroy()
        self.radiusBlip = nil
    end
end

function PublicDivingZone.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicDivingZone.New(
        baseNode,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        clData.radius,
        blip
    )
end
