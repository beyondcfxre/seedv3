--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicGasStation = m.PublicGasStation

function PublicGasStation.New(baseNode, coords, type, blip, pumps)
    local self = PublicGasStation:Adopt(baseNode)
    self.coords = coords
    self.type = type
    self.blip = blip
    self.pumps = pumps

    self:Spawn()

    return self
end

function PublicGasStation:Spawn()
    m.SetStation(self, self.coords)
end

function PublicGasStation:Destroy()
    PublicGasStation.Super.Destroy(self)

    m.SetStation(self, nil)

    for i = 1, #self.pumps do
        self.pumps[i]:Destroy()
    end
end

function PublicGasStation.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil
    local pumps = {}

    for i = 1, #clData.pumps do
        pumps[i] = worldEditorMod.WorldObject.FromClientData(clData.pumps[i])
    end

    return PublicGasStation.New(baseNode, clData.coords, clData.type, blip, pumps)
end
