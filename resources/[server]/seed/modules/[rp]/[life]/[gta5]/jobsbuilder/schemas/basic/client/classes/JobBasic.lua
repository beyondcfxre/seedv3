--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local JobBasic = m.JobBasic

function JobBasic.New(jobNode)
    return JobBasic:Adopt(jobNode)
end

function JobBasic.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)

    return JobBasic.New(jobNode)
end

m.JobBasic = JobBasic
