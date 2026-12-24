--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prospecting-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local PublicProspectingZone = m.PublicProspectingZone

function PublicProspectingZone.New(baseNode, coords, radius, blip)
    local self = PublicProspectingZone:Adopt(baseNode)
    self.coords = coords
    self.radius = radius
    self.blip = blip

    self:Spawn()

    return self
end

function PublicProspectingZone:Spawn()
    self.radiusBlip = GAME.RegisterBlip(self.coords, true)
        :SetColour(CFG.ZoneBlip.colour)
        :SetAlpha(CFG.ZoneBlip.radiusAlpha)
        :SetRadius(self.radius)
        :SetDisplay(CFG.ZoneBlip.radiusDisplay)
        :SetAsShortRange(false)
        :Init()
end

function PublicProspectingZone:Destroy()
    PublicProspectingZone.Super.Destroy(self)

    if self.radiusBlip then
        self.radiusBlip:Destroy()
        self.radiusBlip = nil
    end
end

function PublicProspectingZone.FromClientData(clData)
    if not clData.coords or not clData.radius then
        return nil
    end

    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicProspectingZone.New(baseNode, vector3(clData.coords.x, clData.coords.y, clData.coords.z), clData.radius, blip)
end

m.PublicProspectingZone = PublicProspectingZone
