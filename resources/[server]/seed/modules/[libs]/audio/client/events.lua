--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("audio")

m.frame = nil

local finishedNonPersistentPlaySeq = {}
local finishedNonPersistentCount = 0
local MAX_FINISHED_TRACKED <const> = 512

local function recordFinishedNonPersistent(soundId, playSeq)
    if finishedNonPersistentPlaySeq[soundId] == nil then
        if finishedNonPersistentCount >= MAX_FINISHED_TRACKED then
            for sid in pairs(finishedNonPersistentPlaySeq) do
                if m.SoundsSync:Get(sid) == nil then
                    finishedNonPersistentPlaySeq[sid] = nil
                    finishedNonPersistentCount = math.max(0, finishedNonPersistentCount - 1)
                end
            end
            if finishedNonPersistentCount >= MAX_FINISHED_TRACKED then
                table.wipe(finishedNonPersistentPlaySeq)
                finishedNonPersistentCount = 0
            end
        end
        finishedNonPersistentCount = finishedNonPersistentCount + 1
    end
    finishedNonPersistentPlaySeq[soundId] = playSeq
end

local function createSoundFromSyncRecord(soundId, rec)
    local sound = m.CreateSound(soundId, rec.url, rec.soundType, {
        volume = rec.volume,
        distance = rec.distance,
        loop = rec.loop,
        rate = rec.rate,
        persistent = rec.persistent,
        spatial = rec.spatial
    })

    if not sound then
        return nil
    end

    sound._fromWorldSync = true
    sound._playSeq = rec.playSeq or 0

    if rec.maxDuration and rec.maxDuration > 0.0 then
        sound:SetMaxDuration(rec.maxDuration)
    end

    if rec.paused then
        sound.paused = true
    end

    local coords = rec.hasCoords and rec.coords or nil
    local initiatorId = rec.initiatorId ~= 0 and rec.initiatorId or nil

    if rec.playing then
        local elapsed = rec.startTimestamp > 0 and math.max(0, SEED.GetSvTime() - rec.startTimestamp) or 0
        if not rec.persistent and not rec.loop and rec.maxDuration and rec.maxDuration > 0 and elapsed >= rec.maxDuration then
            recordFinishedNonPersistent(soundId, rec.playSeq or 0)
            sound:Destroy()
            return nil
        end
        sound:Play(coords, initiatorId, nil, elapsed)
    else
        sound.coords = coords
        sound.initiatorId = initiatorId
    end

    return sound
end

local function updateSoundFromSyncRecord(sound, rec)
    local coords = rec.hasCoords and rec.coords or nil
    local initiatorId = rec.initiatorId ~= 0 and rec.initiatorId or nil
    local playSeq = rec.playSeq or 0
    local willFullReplay = rec.playing
        and playSeq ~= sound._playSeq
        and not (rec.isResume and sound:IsPlaying() and sound.nuiPlaying)
        and not (rec.isResume and not sound.neverPlayed and not sound:IsPlaying())

    if willFullReplay and sound.nuiPlaying then
        sound:StopNui()
    end

    sound:SetVolume(rec.volume)
    sound:SetDistance(rec.distance)
    sound:SetRate(rec.rate)
    if willFullReplay then
        sound.coords = coords
    else
        sound:SetCoords(coords)
    end

    if rec.maxDuration and rec.maxDuration > 0.0 then
        sound:SetMaxDuration(rec.maxDuration)
    end

    sound.initiatorId = initiatorId

    if rec.playing and playSeq ~= sound._playSeq then
        sound._playSeq = playSeq
        local elapsed = rec.startTimestamp > 0 and math.max(0, SEED.GetSvTime() - rec.startTimestamp) or 0
        if rec.isResume and sound:IsPlaying() and sound.nuiPlaying then
        elseif rec.isResume and not sound.neverPlayed and not sound:IsPlaying() then
            sound:Resume(elapsed)
        else
            if sound.nuiPlaying then
                sound:StopNui()
            end
            sound:Play(coords, initiatorId, nil, elapsed)
        end
    elseif rec.paused then
        if playSeq ~= sound._playSeq then
            sound._playSeq = playSeq
            if sound.nuiPlaying then
                sound:StopNui()
            end
            sound.playing = false
            sound.paused = true
        elseif sound:IsPlaying() then
            sound:Pause()
        end
    end
end

m.SoundsSync:OnUpsert(function(soundId, rec)
    local existing = m.soundsById[soundId]
    if existing then
        local structuralChange = existing.url ~= rec.url
            or existing.loop ~= rec.loop
            or existing.spatial ~= rec.spatial
            or existing.persistent ~= rec.persistent
            or existing.type ~= rec.soundType
        if structuralChange then
            existing:Destroy()
            if finishedNonPersistentPlaySeq[soundId] ~= nil then
                finishedNonPersistentPlaySeq[soundId] = nil
                finishedNonPersistentCount = math.max(0, finishedNonPersistentCount - 1)
            end
            createSoundFromSyncRecord(soundId, rec)
        else
            updateSoundFromSyncRecord(existing, rec)
        end
        return
    end

    if not rec.persistent and finishedNonPersistentPlaySeq[soundId] == (rec.playSeq or 0) then
        return
    end

    createSoundFromSyncRecord(soundId, rec)
end)

m.SoundsSync:OnRemove(function(soundId)
    local sound = m.soundsById[soundId]
    if sound then
        sound:Destroy()
    end
end)

m:On('uiReady', function()
    m._syncRelevantSounds(CPlayer().Coords, CPlayer().RoutingBucket, true)
end)

m:OnStop(function()
    table.wipe(finishedNonPersistentPlaySeq)
    finishedNonPersistentCount = 0
    local toDestroy = {}
    for id, sound in pairs(m.soundsById) do
        if sound._fromWorldSync then
            toDestroy[#toDestroy + 1] = id
        end
    end

    for i = 1, #toDestroy do
        local sound = m.soundsById[toDestroy[i]]
        if sound then
            sound:Destroy()
        end
    end
end)

function m.WaitForFrame()
    if not m.frame then
        local started = GetGameTimer()

        while not m.frame do
            Wait(0)

            if (GetGameTimer() - started) > 5000 then
                return false
            end
        end
    end

    return true
end

SEED.On('nui:ready', function()
    m.frame = SEED.AddFrame('audio', ("%s/html/index.html"):format(m:GetCfxNuiPath()), true)

    m.frame:once('load', function()
        m.frame:SendMessage({
            action = "info",
            refreshDelayMs = m.REFRESH_DELAY_MS,
            coords = CPlayer().Coords,
            listener = GetFinalRenderedCamCoord(),
            rotation = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
        })

        m:Emit('uiReady')
    end)

    m.frame:on('message', function(data, cb)
        local id = data.id
        local action = data.action

        local sound = m.soundsById[id]
        if not sound then
            cb({})
            return
        end

        if not sound.nuiPlaying or (data.nuiGen ~= nil and sound._nuiGen ~= nil and data.nuiGen ~= sound._nuiGen) then
            cb({})
            return
        end

        if action == "evicted" then
            m._setSoundNuiPlaying(sound, false)
            if not sound.persistent then
                sound.playing = false
                if sound._fromWorldSync then
                    recordFinishedNonPersistent(sound.id, sound._playSeq or 0)
                end
                sound:Destroy()
            else
                if data.reason == "error" then
                    local retries = (sound._errorRetries or 0) + 1
                    sound._errorRetries = retries
                    if retries >= 5 then
                        sound._evictedUntil = math.huge
                    else
                        sound._evictedUntil = GetGameTimer() + (2000 * (2 ^ (retries - 1)))
                    end
                else
                    sound._evictedUntil = GetGameTimer() + 2000
                end
            end
            cb({})
            return
        elseif action == "finished" then
            if sound.loop then
                sound.startTimestamp = SEED.GetSvTime()
                sound:SetMaxDuration(data.time)
                cb({})
                return
            end

            sound.playing = false

            if not sound.persistent then
                if sound._fromWorldSync then
                    recordFinishedNonPersistent(sound.id, sound._playSeq or 0)
                end
                sound:Destroy()
            else
                sound:StopNui()
            end

            cb({})
        elseif action == "maxDuration" then
            sound:SetMaxDuration(data.time)

            if sound.initiatorId == CPlayer().ServerID then
                m:EmitServer("soundPlayerInfo", sound.id, sound.maxDuration)
            end

            cb({})
        elseif action == "resetTimeStamp" then
            sound.startTimestamp = SEED.GetSvTime()
            sound:SetMaxDuration(data.time)
            sound.playing = true
            cb({})
        elseif action == "onPlay" then
            sound._errorRetries = nil
            sound:emit('started')
            cb({})
        elseif action == "onLoading" then
            cb({})
        end
    end)
end)
