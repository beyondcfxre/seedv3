--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")

local worldEditorMod = Modules.Get("world-editor")

local JobAccessPoint = m.JobAccessPoint

function JobAccessPoint.New(baseNode, coords, societies)
    local self = JobAccessPoint:Adopt(baseNode)
    self.coords = coords
    self.societies = societies or {}

    return self
end

function JobAccessPoint.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return JobAccessPoint.New(baseNode, clData.coords, clData.societies)
end

function JobAccessPoint:IsGuest()
    for i = 1, #self.societies do
        if CPlayer.IsCharacterInSociety(self.societies[i]) then
            return true
        end
    end

    return false
end

m.JobAccessPoint = JobAccessPoint
