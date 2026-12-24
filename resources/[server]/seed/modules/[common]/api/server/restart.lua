--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

API.RestartState = API.RestartState or {
    running = false,
    at = 0,
    resource = nil,
    reason = nil,
}

function API.ScheduleRestart(seconds, reason, resource)
    if API.RestartState.running then
        return false
    end

    seconds = tonumber(seconds) or 60
    if seconds ~= seconds or seconds == math.huge or seconds == -math.huge then
        seconds = 60
    end
    seconds = math.min(86400, math.max(1, math.floor(seconds)))
    if type(resource) ~= 'string' or not resource:match('^[%w_%-%.]+$') or GetResourceState(resource) == 'missing' then
        resource = GetCurrentResourceName()
    end

    API.RestartState.running = true
    API.RestartState.at = os.time() + seconds
    API.RestartState.resource = resource
    API.RestartState.reason = reason

    IO.Info(('api: restart of %s in %d s (%s)'):format(resource, seconds, tostring(reason)))

    CreateThread(function()
        local endAt = os.time() + seconds

        while os.time() < endAt do
            local remaining = endAt - os.time()

            if remaining == 60 or remaining == 30 or remaining == 10 or remaining <= 5 then
                SEED.NotifyAll(('Redémarrage du serveur dans %d seconde(s)'):format(remaining))
            end

            Wait(math.min(1000, (remaining * 1000)))
        end

        for _, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                SEED.SavePlayerPosition(player)
                player:Save()
            end
        end

        DB.Flush()

        ExecuteCommand(('restart %s'):format(resource))
        API.RestartState.running = false
    end)

    return true
end

function API.GetRestartState()
    return {
        running = API.RestartState.running,
        at = API.RestartState.at,
        resource = API.RestartState.resource,
        reason = API.RestartState.reason,
    }
end
