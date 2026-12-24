--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('autobus-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicBusStation = m.PublicBusStation

function PublicBusStation.New(baseNode, stationName, coords, blip)
    local self = PublicBusStation:Adopt(baseNode)
    self.stationName = stationName
    self.coords = coords
    self.blip = blip

    self:Spawn()

    return self
end

function PublicBusStation:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = 1.0 }, { mode = 'prompt' })

    self.zone:AddOption('Prendre le bus'):on('select', function()
        m.OpenBusStationMenu(self)
    end)

    self.zone:on('exited', function()
        m.CloseBusStationMenu()
    end)
end

function PublicBusStation:Destroy()
    PublicBusStation.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicBusStation.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicBusStation.New(
        baseNode,
        clData.stationName,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        blip
    )
end
