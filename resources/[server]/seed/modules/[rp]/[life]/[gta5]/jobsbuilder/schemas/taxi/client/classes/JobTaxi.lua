--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local JobTaxi = m.JobTaxi

function JobTaxi.New(jobNode, employeeRideRewardPercentage)
    local self = JobTaxi:Adopt(jobNode)
    self.employeeRideRewardPercentage = employeeRideRewardPercentage
    return self
end

function JobTaxi.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobTaxi.New(jobNode, memberData.employeeRideRewardPercentage)
end

m.JobTaxi = JobTaxi