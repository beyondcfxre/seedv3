--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('society')

local MEMBERS_SERVICES_REQUEST_TIMEOUT = 10000

local lastMembersServicesTimeRequests = {}
local cachedMembersServicesTime = {}

function m.GetLastMembersServicesTime(currentSocietyId)
    local currentTimer = GetGameTimer()
    local lastRequest = lastMembersServicesTimeRequests[currentSocietyId] or 0

    if lastRequest == 0 or (currentTimer - lastRequest) > MEMBERS_SERVICES_REQUEST_TIMEOUT then
        local p = promise.new()

        IO.Debug('Refresh members services time from server', currentSocietyId)
        lastMembersServicesTimeRequests[currentSocietyId] = currentTimer
        m:TriggerServerCallback('getSocietyMembersServicesTime', function(membersServicesTime)
            cachedMembersServicesTime[currentSocietyId] = membersServicesTime
            p:resolve()
        end, currentSocietyId)

        Citizen.Await(p)
    end

    return cachedMembersServicesTime[currentSocietyId] or {}
end

function m.ClearMembersServicesTimeCache(currentSocietyId)
    cachedMembersServicesTime[currentSocietyId] = nil
    lastMembersServicesTimeRequests[currentSocietyId] = nil
end