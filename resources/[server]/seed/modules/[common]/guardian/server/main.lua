--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local SCFG = m.ServerConfig or {}

local lastHeartbeatReport = {}

function m.GetActiveViolationCount()
    local count = 0

    for _, violations in pairs(m.Violations) do
        count = count + #violations
    end

    return count
end

function m.GetHeartbeatAge(playerId)
    local at = m.Heartbeats[playerId]

    if not at then
        return -1
    end

    return GetGameTimer() - at
end

SEED.On('player:characterSelected', function(player)
    if player then
        m.Heartbeats[player.source] = GetGameTimer()
    end
end)

m:OnStart(function()
    IO.Info('guardian: server checks ready')

    CreateThread(function()
        while true do
            Wait(60 * 1000)

            local now = GetGameTimer()
            local timeout = SCFG.HeartbeatTimeoutMs or (3 * 60 * 1000)

            for playerId, player in pairs(SEED.GetPlayers()) do
                if player:GetCharacter() then
                    local age = m.GetHeartbeatAge(playerId)

                    if age == -1 then
                        age = (os.time() - (player.joinedAt or os.time())) * 1000
                    end

                    if age > timeout and (lastHeartbeatReport[playerId] or 0) + 5 * 60 * 1000 < now then
                        lastHeartbeatReport[playerId] = now
                        m.Report(playerId, 'client.noHeartbeat', ('%ds since the last heartbeat'):format(math.floor(age / 1000)), 1)
                    end
                end
            end
        end
    end)

    CreateThread(function()
        while true do
            Wait(5 * 60 * 1000)

            for playerId, violations in pairs(m.Violations) do
                local now = GetGameTimer()
                local kept = {}

                for i = 1, #violations do
                    if now - violations[i].at < 30 * 60 * 1000 then
                        kept[#kept + 1] = violations[i]
                    end
                end

                if #kept == 0 then
                    m.Violations[playerId] = nil
                else
                    m.Violations[playerId] = kept
                end
            end

            for playerId in pairs(lastHeartbeatReport) do
                if not SEED.GetPlayer(playerId) then
                    lastHeartbeatReport[playerId] = nil
                end
            end
        end
    end)
end)

m:OnStop(function()
    m.Violations = {}
    m.LastSeen = {}
    m.Heartbeats = {}
    lastHeartbeatReport = {}
end)

exports('report', function(playerId, checkId, detail, severity)
    return m.Report(playerId, checkId, detail, severity)
end)

exports('getViolations', function(playerId)
    return m.GetViolations(playerId)
end)

exports('getScore', function(playerId)
    return m.GetScore(playerId)
end)

exports('setLockdown', function(enabled, reason)
    return m.SetLockdown(enabled, reason)
end)
