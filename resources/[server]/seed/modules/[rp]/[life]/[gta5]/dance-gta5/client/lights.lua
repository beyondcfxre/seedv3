--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local PLAYER_CONTROL <const> = 0
local POW_TIME <const> = 1.5
local DANCE_CONTROL_BEAT_INTERP_TIME_MS <const> = 75
local DANCE_CONTROL_INTERP_TIME_MS <const> = 500

function m.LightsStartChange(colour)
    local l = state.lights

    l.changedAt = GetGameTimer()
    l.duration = DANCE_CONTROL_BEAT_INTERP_TIME_MS
    l.start = l.current
    l.finish = colour
end

local function sameColour(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

function m.LightsMusicBeat()
    if sameColour(state.lights.finish, m.LightColour.FAIL) then
        return
    end

    m.LightsStartChange(m.LightColour.MISS)
end

function m.MaintainControlLights(clearEffect)
    local l = state.lights

    if not l.changedAt or clearEffect then
        GTA5.ClearControlLightEffect(PLAYER_CONTROL)

        return
    end

    local t = Utils.Math.LimitWithinRange((GetGameTimer() - l.changedAt) / l.duration, 0, 1)

    if t >= 1 and not sameColour(l.finish, m.LightColour.DEFAULT) then
        t = 0
        l.changedAt = GetGameTimer()
        l.duration = DANCE_CONTROL_INTERP_TIME_MS
        l.start = l.finish
        l.finish = m.LightColour.DEFAULT
    end

    local p = t ^ POW_TIME
    local colour = {}

    for i = 1, 3 do
        colour[i] = math.floor(Utils.Math.LimitWithinRange(Utils.Math.Lerp(l.start[i], l.finish[i], p), 0, 255) + 0.5)
    end

    SetControlLightEffectColor(PLAYER_CONTROL, colour[1], colour[2], colour[3])

    l.current = colour
end
