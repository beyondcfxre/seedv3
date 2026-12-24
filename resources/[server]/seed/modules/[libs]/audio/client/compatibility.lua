--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("audio")

function m.CPlayUrlPos(id, url, _type, volume, coords, loop, rate, distance, sourceIdentifier, initiatorId, routingBucket, options, timestamp, spatial)
    return m.PlaySound(id, url, _type, coords, {
        volume = volume,
        loop = loop,
        rate = rate,
        distance = distance,
        sourceIdentifier = sourceIdentifier,
        routingBucket = routingBucket,
        spatial = spatial,
    }, timestamp)
end

function m.Destroy(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Destroy()
end

function m.Pause(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Pause()
end

function m.Resume(id)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:Resume()
end

function m.SetVolume(id, volume)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:SetVolume(volume)
end

function m.Distance(id, distance)
    local sound = m.soundsById[id]
    if not sound then
        return
    end

    sound:SetDistance(distance)
end

function m.GetSoundById(id)
    return m.soundsById[id]
end