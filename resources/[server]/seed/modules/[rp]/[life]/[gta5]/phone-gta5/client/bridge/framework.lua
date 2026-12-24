--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local ui <const> = Modules.Get('ui')

local jobsbuilder <const> = Modules.Get('jobsbuilder')

m.bridge = m.bridge or {}

function m.bridge.IsReady()
    return CPlayer.GetCharacterInventory() ~= nil and ui.IsReady()
end

function m.bridge.HasJob(jobs)
    local currentJobs <const> = jobsbuilder.GetCurrentJobs()

    for i = 1, #currentJobs do
        local jobId <const> = tostring(currentJobs[i].id)

        for j = 1, #jobs do
            if tostring(jobs[j]) == jobId then
                return true
            end
        end
    end

    return false
end

function m.bridge.GetCompanyData()
    local job <const> = jobsbuilder.GetCurrentJobs()[1]

    if not job then
        return {}
    end

    return { job = tostring(job.id), jobLabel = job.name, isBoss = false }
end

m.bridge.CreateCam = SEED.CreateCam
m.bridge.DestroyCam = SEED.DestroyCam
