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

m.Checks = {}

local lastRun = {}

function m.RegisterCheck(id, options, handler)
    options = options or {}

    m.Checks[id] = {
        id = id,
        severity = options.severity or 1,
        cooldownMs = options.cooldownMs or 2000,
        handler = handler,
    }
end

function m.RunCheck(playerId, id, data)
    local check = m.Checks[id]

    if not check or m.IsBypassing(playerId) then
        return nil
    end

    local key = ('%d:%s'):format(playerId, id)
    local now = GetGameTimer()

    if lastRun[key] and now - lastRun[key] < check.cooldownMs then
        return nil
    end

    lastRun[key] = now

    local ok, reason, detail = pcall(check.handler, playerId, data)

    if not ok then
        IO.Error(('guardian check %s failed: %s'):format(id, tostring(reason)))
        return nil
    end

    if not reason then
        return nil
    end

    return m.Report(playerId, id, detail or reason, check.severity)
end

AddEventHandler('playerDropped', function()
    local prefix = ('%d:'):format(source)

    for key in pairs(lastRun) do
        if key:sub(1, #prefix) == prefix then
            lastRun[key] = nil
        end
    end
end)

function m.GetScore(playerId)
    local score = 0

    for _, violation in ipairs(m.GetViolations(playerId)) do
        score = score + (violation.severity or 1)
    end

    return score
end
