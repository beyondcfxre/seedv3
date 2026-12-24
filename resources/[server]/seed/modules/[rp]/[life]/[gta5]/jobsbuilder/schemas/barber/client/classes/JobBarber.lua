--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('barber')

local JobBarber = m.JobBarber

function JobBarber.New(jobNode, chairs)
    local self = JobBarber:Adopt(jobNode)
    self.chairs = chairs

    self:Spawn()

    return self
end

function JobBarber:Spawn()
    if not self.societyId then
        return
    end

    for i, coords in ipairs(self.chairs or {}) do
        if coords then
            s.RegisterChair(self.societyId, i, coords)
        end
    end
end

function JobBarber:Destroy()
    JobBarber.Super.Destroy(self)
    s.UnregisterChairs(self.societyId)
end

function JobBarber.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)

    local chairs = {}
    for i, coords in ipairs(clData.chairs or {}) do
        if coords then
            chairs[i] = vector4(coords.x, coords.y, coords.z, coords.w or 0.0)
        end
    end

    return JobBarber.New(jobNode, chairs)
end

function JobBarber:GetChairs()
    return self.chairs or {}
end

m.JobBarber = JobBarber