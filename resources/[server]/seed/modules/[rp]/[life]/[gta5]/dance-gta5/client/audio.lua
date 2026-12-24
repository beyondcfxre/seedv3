--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

function m.MaintainAudioData()
    local audio = state.audio
    local ok, secondsToNextBeat, bpm, beatIndex = GTA5.GetNextAudibleBeat()
    local source = "music"

    if ok and bpm > 0.0 then
        audio.lastMusicTime = GetGameTimer()
    elseif audio.source == "music" and not m.TimerExpired(audio.lastMusicTime, m.MusicDropoutGraceMs) then
        secondsToNextBeat = math.max(audio.secondsToNextBeat - GetFrameTime(), 0.0)
        bpm, beatIndex = audio.bpm, audio.beatIndex
    else
        source = "metronome"

        local metronome = state.metronome
        local t = GetGameTimer()

        if t >= metronome.nextTime then
            metronome.nextTime = t + math.floor(60000 / m.FallbackBpm)
            metronome.index = metronome.index + 1
        end

        secondsToNextBeat, bpm, beatIndex = (metronome.nextTime - t) / 1000, m.FallbackBpm, -metronome.index
    end

    audio.secondsToNextBeat, audio.bpm = secondsToNextBeat, bpm

    if audio.source ~= source then
        audio.source = source
        audio.beatIndex = beatIndex
        audio.sourceSwitches = audio.sourceSwitches + 1
    end

    if audio.beatIndex ~= beatIndex then
        audio.beatIndex = beatIndex
        audio.beatThisFrame = true
        audio.prevBeatTime = GetGameTimer()
        audio.totalBeatCount = audio.totalBeatCount + 1
    else
        audio.beatThisFrame = false
    end
end
