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
local MAX_TELEPORT <const> = SCFG.MaxTeleportDistance or 400.0

function m.ValidateMovementSample(previous, coords, elapsed, context)
    local distance = #(coords - previous.coords)

    if context.skipped then
        return true, nil, distance
    end

    if elapsed <= 0.0 then
        return true, nil, distance
    end

    if distance > MAX_TELEPORT then
        return false, 'teleport', distance
    end

    local speed = distance / elapsed
    local allowed = (context.maxSpeed or 14.0) * 1.25

    if speed > allowed then
        return false, 'speed', speed
    end

    return true, nil, speed
end

function m.Distance(from, to)
    return #(to - from)
end
