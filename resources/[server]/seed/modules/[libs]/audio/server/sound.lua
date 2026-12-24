--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('audio')

local sounds = {}
local playSeq = 0

local function nextSeq()
    playSeq = (playSeq % 65535) + 1
    return playSeq
end

local function push(id)
    local rec = sounds[id]

    if rec then
        m.SoundsSync:Upsert(id, rec, rec.bucket)
    end
end

function m.PlaySound(id, url, soundType, coords, options)
    options = options or {}
    id = tostring(id)

    sounds[id] = {
        url = url,
        soundType = soundType or 1,
        volume = math.max(0.0, math.min(1.0, tonumber(options.volume) or 1.0)),
        distance = tonumber(options.distance) or m:CFG().SoundMinDistance or 30.0,
        rate = tonumber(options.rate) or 1.0,
        coords = coords or vector3(0.0, 0.0, 0.0),
        hasCoords = coords ~= nil,
        initiatorId = tonumber(options.initiatorId) or 0,
        startTimestamp = SEED.GetSvTime(),
        maxDuration = tonumber(options.maxDuration) or 0.0,
        playSeq = nextSeq(),
        loop = options.loop == true,
        persistent = options.persistent ~= false,
        spatial = options.spatial ~= false,
        playing = true,
        paused = false,
        isResume = false,
        bucket = math.floor(tonumber(options.bucket) or 0)
    }

    push(id)
    return id
end

function m.GetSound(id)
    return sounds[tostring(id)]
end

function m.GetSoundElapsed(id)
    local rec = sounds[tostring(id)]

    if not rec then
        return nil
    end

    if rec.paused then
        return rec.pausedElapsed or 0
    end

    return math.max(0, SEED.GetSvTime() - rec.startTimestamp)
end

function m.IsSoundFinished(id)
    local rec = sounds[tostring(id)]

    if not rec then
        return true
    end

    return not rec.loop and not rec.paused and rec.maxDuration > 0 and m.GetSoundElapsed(id) >= rec.maxDuration
end

function m.PauseSound(id)
    id = tostring(id)
    local rec = sounds[id]

    if not rec or rec.paused then
        return false
    end

    rec.pausedElapsed = math.max(0, SEED.GetSvTime() - rec.startTimestamp)
    rec.playing, rec.paused, rec.isResume = false, true, false
    push(id)
    return true
end

function m.ResumeSound(id)
    id = tostring(id)
    local rec = sounds[id]

    if not rec or not rec.paused then
        return false
    end

    rec.startTimestamp = SEED.GetSvTime() - (rec.pausedElapsed or 0)
    rec.pausedElapsed = nil
    rec.playing, rec.paused, rec.isResume = true, false, true
    rec.playSeq = nextSeq()
    push(id)
    return true
end

function m.SetSoundVolume(id, volume)
    id = tostring(id)
    local rec = sounds[id]

    if rec then
        rec.volume = math.max(0.0, math.min(1.0, tonumber(volume) or rec.volume))
        push(id)
    end
end

function m.SetSoundDistance(id, distance)
    id = tostring(id)
    local rec = sounds[id]

    if rec then
        rec.distance = tonumber(distance) or rec.distance
        push(id)
    end
end

function m.SetSoundCoords(id, coords)
    id = tostring(id)
    local rec = sounds[id]

    if rec then
        rec.coords = coords or vector3(0.0, 0.0, 0.0)
        rec.hasCoords = coords ~= nil
        push(id)
    end
end

function m.StopSound(id)
    id = tostring(id)

    if sounds[id] then
        sounds[id] = nil
        m.SoundsSync:Remove(id)
    end
end

m:OnNet('soundPlayerInfo', function(playerId, id, maxDuration)
    local rec = type(id) == 'string' and sounds[id]
    maxDuration = tonumber(maxDuration)

    if rec and rec.initiatorId == playerId and maxDuration and maxDuration > 0 and maxDuration < 6 * 3600 then
        rec.maxDuration = maxDuration
        push(id)
    end
end)

m:OnStop(function()
    for id in pairs(sounds) do
        m.SoundsSync:Remove(id)
    end

    sounds = {}
end)
