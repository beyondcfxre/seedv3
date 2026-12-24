--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local JobTaxation = m.JobTaxation

function JobTaxation.New(jobNode)
    return JobTaxation:Adopt(jobNode)
end

function JobTaxation.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    return JobTaxation.New(jobNode)
end

m.JobTaxation = JobTaxation