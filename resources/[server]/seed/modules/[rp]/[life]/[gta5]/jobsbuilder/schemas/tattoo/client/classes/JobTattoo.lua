--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('tattoo')

local JobTattoo = m.JobTattoo

function JobTattoo.New(jobNode, chairs)
    local self = JobTattoo:Adopt(jobNode)
    self.chairs = chairs

    self:Spawn()

    return self
end

function JobTattoo:Spawn()
    if not self.societyId then
        return
    end

    for i = 1, #(self.chairs or {}) do
        local coords = self.chairs[i]
        if coords then
            s.RegisterChair(self.societyId, i, coords)
        end
    end
end

function JobTattoo:Destroy()
    JobTattoo.Super.Destroy(self)
    s.UnregisterChairs(self.societyId)
end

function JobTattoo.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)

    local chairs = {}
    for i, coords in ipairs(clData.chairs or {}) do
        if coords then
            chairs[i] = vector4(coords.x, coords.y, coords.z, coords.w or 0.0)
        end
    end

    return JobTattoo.New(jobNode, chairs)
end

function JobTattoo:GetChairs()
    return self.chairs or {}
end

m.JobTattoo = JobTattoo