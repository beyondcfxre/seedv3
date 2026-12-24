--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('stop-zones')

local worldEditorMod = Modules.Get('world-editor')

local function isVehicleNodeFlagSet(nodeFlagsSourceValue, flag)
    return nodeFlagsSourceValue % (2 * flag) >= flag
end

local PublicStopZone = m.PublicStopZone

function PublicStopZone.New(baseNode, name, coords, radius)
    local self = PublicStopZone:Adopt(baseNode)
    self.name = name
    self.coords = coords
    self.radius = radius

    self:Spawn()

    return self
end

function PublicStopZone:Spawn()
    local coords = self.coords
    local radius = self.radius

    local nodeFound, _, nodeFlags = GetVehicleNodeProperties(coords.x, coords.y, coords.z)
    local adaptativeProgressiveStopZone = nodeFound and isVehicleNodeFlagSet(nodeFlags, rageE.VehicleNodeFlags.FREEWAY) and 12.0 or 5.0

    self.speedZones = {
        AddRoadNodeSpeedZone(coords.x, coords.y, coords.z, radius, 0.0, true),
        AddRoadNodeSpeedZone(coords.x, coords.y, coords.z, radius + adaptativeProgressiveStopZone, 10.0, true)
    }

    ClearAreaOfVehicles(coords.x, coords.y, coords.z, radius - 1.5, false, false, false, false, false)
end

function PublicStopZone:Destroy()
    PublicStopZone.Super.Destroy(self)

    if self.speedZones then
        for i = 1, #self.speedZones do
            RemoveRoadNodeSpeedZone(self.speedZones[i])
        end
        self.speedZones = nil
    end
end

function PublicStopZone.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return PublicStopZone.New(baseNode, clData.name, coords, clData.radius)
end

m.PublicStopZone = PublicStopZone