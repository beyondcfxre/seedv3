--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

m.FacialClips = {
    [m.AudioTag.LOW] = { "mood_dancing_low_1", "mood_dancing_low_2", "mood_dancing_low_3" },
    [m.AudioTag.MEDIUM] = { "mood_dancing_medium_1", "mood_dancing_medium_2", "mood_dancing_medium_3" },
    [m.AudioTag.HIGH] = { "mood_dancing_high_1", "mood_dancing_high_2" },
}

function m.MaintainFacialAnim(level, animIntensity)
    local maxIntensity, minIntensity

    if level == m.Level.ONE then
        maxIntensity, minIntensity = m.AudioTag.LOW, m.AudioTag.LOW
    elseif level == m.Level.TWO or level == m.Level.THREE then
        maxIntensity, minIntensity = m.AudioTag.MEDIUM, m.AudioTag.LOW
    elseif level == m.Level.FOUR then
        maxIntensity, minIntensity = m.AudioTag.HIGH, m.AudioTag.MEDIUM
    else
        maxIntensity, minIntensity = m.AudioTag.HIGH, m.AudioTag.LOW
    end

    animIntensity = Utils.Math.LimitWithinRange(animIntensity, minIntensity, maxIntensity)

    local face = state.face

    if m.TimerExpired(face.startedAt, face.durationMs) or not face.startedAt or animIntensity ~= face.intensity then
        local clips = m.FacialClips[animIntensity == m.AudioTag.HIGH_HANDS and m.AudioTag.HIGH or animIntensity]
        local clip = clips[math.random(#clips)]

        SetFacialIdleAnimOverride(CPlayer().Ped, clip, nil)

        face.startedAt = GetGameTimer()
        face.durationMs = math.floor(GetAnimDuration("facials@gen_male@base", clip) * 1000.0)
        face.intensity = animIntensity
    end
end
