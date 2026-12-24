--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobFirefighter = m.JobFirefighter

function JobFirefighter.New(jobNode, alarmStations)
    local self = JobFirefighter:Adopt(jobNode)
    self.alarmStations = alarmStations or {}

    return self
end

function JobFirefighter.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobFirefighter.New(jobNode, memberData.alarmStations)
end

function JobFirefighter.CollectAlarmStations()
    local manager = worldEditorMod.GetNodeManager('firefighter')
    if not manager then
        return {}
    end

    local stations = {}

    for _, node in pairs(manager:GetAllNodes()) do
        for i = 1, #(node.alarmStations or {}) do
            stations[#stations + 1] = node.alarmStations[i]
        end
    end

    return stations
end

m.JobFirefighter = JobFirefighter