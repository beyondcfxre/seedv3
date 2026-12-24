--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("audio")

m.soundsById = {}

m.SoundIID = IID.NewFactory(1, 0xFFFFFFFF)

m.REFRESH_DELAY_MS = 80
m.SPATIAL_REFRESH_DELAY_MS = 16
m.MAX_SPATIAL_NUI_SOUNDS = 32
m.MAX_NONSPATIAL_NUI_SOUNDS = 16
m._activeNuiCount = 0
m._activeSpatialNuiCount = 0
m._activeNonSpatialNuiCount = 0
m._forceInfoSync = false
m._uiReady = false

local lastCoords = nil
local lastCamCoords = nil
local lastCamRot = nil
local nuiPayload = { action = "info" }
local nuiCoords = { x = 0.0, y = 0.0, z = 0.0 }
local nuiRotation = { x = 0.0, z = 0.0 }
local nuiListener = { x = 0.0, y = 0.0, z = 0.0 }

local wakeInfoLoop = SEED.WakeThread(function()
    while m._uiReady and m._activeNuiCount > 0 do
        local force = m._forceInfoSync
        if force then
            m._forceInfoSync = false
        end

        local refreshDelayMs = (m._activeSpatialNuiCount > 0) and m.SPATIAL_REFRESH_DELAY_MS or m.REFRESH_DELAY_MS

        local coords = CPlayer().Coords
        local update = false

        if force or not lastCoords or #(lastCoords - coords) >= 0.1 then
            lastCoords = coords
            nuiCoords.x, nuiCoords.y, nuiCoords.z = coords.x, coords.y, coords.z
            nuiPayload.coords = nuiCoords
            update = true
        end

        local camCoords = GetFinalRenderedCamCoord()

        if force or not lastCamCoords or #(lastCamCoords - camCoords) >= 0.1 then
            lastCamCoords = camCoords
            nuiListener.x, nuiListener.y, nuiListener.z = camCoords.x, camCoords.y, camCoords.z
            nuiPayload.listener = nuiListener
            update = true
        end

        local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)

        if force or not lastCamRot or #(lastCamRot - camRot) >= 0.2 then
            lastCamRot = camRot
            nuiRotation.x, nuiRotation.z = camRot.x, camRot.z
            nuiPayload.rotation = nuiRotation
            update = true
        end

        if update and m.frame then
            m.frame:SendMessage(nuiPayload)
            nuiPayload.coords = nil
            nuiPayload.rotation = nil
            nuiPayload.listener = nil
        end

        Wait(refreshDelayMs)
    end
end)

function m._setSoundNuiPlaying(sound, playing)
    local was = sound.nuiPlaying == true
    local now = playing == true
    if was == now then
        return
    end
    sound.nuiPlaying = now
    local delta = now and 1 or -1
    m._activeNuiCount = math.max(0, m._activeNuiCount + delta)
    if sound.spatial then
        m._activeSpatialNuiCount = math.max(0, m._activeSpatialNuiCount + delta)
    else
        m._activeNonSpatialNuiCount = math.max(0, m._activeNonSpatialNuiCount + delta)
    end
    if now and (m._activeNuiCount == 1 or (sound.spatial and m._activeSpatialNuiCount == 1)) then
        m._forceInfoSync = true
        if m._uiReady and m._activeNuiCount == 1 then
            wakeInfoLoop()
        end
    end
end

function m._syncListenerNow()
    if not m.frame then
        return
    end
    m._forceInfoSync = false
    local coords = CPlayer().Coords
    local camCoords = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
    lastCoords = coords
    lastCamCoords = camCoords
    lastCamRot = camRot
    m.frame:SendMessage({
        action = "info",
        coords = { x = coords.x, y = coords.y, z = coords.z },
        listener = { x = camCoords.x, y = camCoords.y, z = camCoords.z },
        rotation = { x = camRot.x, z = camRot.z },
    })
end

m:On('uiReady', function()
    m._uiReady = true
    lastCoords = CPlayer().Coords
    lastCamCoords = GetFinalRenderedCamCoord()
    lastCamRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
    if m._activeNuiCount > 0 then
        wakeInfoLoop()
    end
end)

local spatialPending = {}
local nonSpatialPending = {}

local function startNearestWithinBudget(list, currentCount, limit)
    local n = #list
    if n == 0 then
        return
    end
    local slots = limit - currentCount
    if slots <= 0 then
        table.wipe(list)
        return
    end
    if n > slots then
        table.sort(list, function(a, b) return a.distSq < b.distSq end)
        n = slots
    end
    for i = 1, n do
        list[i].sound:PlayNui()
    end
    table.wipe(list)
end

function m._syncRelevantSounds(playerCoords, playerRoutingBucket, includeNonPersistent2D)
    if not m.frame or next(m.soundsById) == nil then
        return
    end

    local now = GetGameTimer()
    local sCount, nsCount = 0, 0

    for _, sound in pairs(m.soundsById) do
        local is2D = sound.coords == nil
        if is2D and not sound.persistent and not includeNonPersistent2D then
            goto continue
        end

        if sound:IsRelevantForPlayer(playerCoords, playerRoutingBucket) then
            if not sound.nuiPlaying then
                if not sound._evictedUntil or now >= sound._evictedUntil then
                    local distSq = -1.0
                    if not is2D then
                        local dx = sound.coords.x - playerCoords.x
                        local dy = sound.coords.y - playerCoords.y
                        local dz = sound.coords.z - playerCoords.z
                        distSq = dx * dx + dy * dy + dz * dz
                    end
                    local entry = { sound = sound, distSq = distSq }
                    if sound.spatial then
                        sCount = sCount + 1
                        spatialPending[sCount] = entry
                    else
                        nsCount = nsCount + 1
                        nonSpatialPending[nsCount] = entry
                    end
                end
            end
        elseif not is2D and sound.nuiPlaying then
            sound:StopNui()
        end

        ::continue::
    end

    if sCount > 0 then
        startNearestWithinBudget(spatialPending, m._activeSpatialNuiCount, m.MAX_SPATIAL_NUI_SOUNDS)
    end
    if nsCount > 0 then
        startNearestWithinBudget(nonSpatialPending, m._activeNonSpatialNuiCount, m.MAX_NONSPATIAL_NUI_SOUNDS)
    end
end

m:Thread(function()
    if MATCH_PROJECT('rp:ninja') then
        return
    end

    while true do
        Wait(500)

        if next(m.soundsById) ~= nil then
            m._syncRelevantSounds(CPlayer().Coords, CPlayer().RoutingBucket, false)
        end
    end
end)

function m.PlaySound(id, url, type, coords, options, timeElapsed)
    options = options or {}
    options.persistent = false

    if id and m.soundsById[id] then
        m.soundsById[id]:Destroy()
    end

    local sound = m.CSound(id, url, type, options)
    sound:once('destroyed', function()
        if m.soundsById[sound.id] == sound then
            m.soundsById[sound.id] = nil
        end
    end)

    IO.Debug("Playing sound", id, url, type, coords, options, timeElapsed)
    m.soundsById[sound.id] = sound
    sound:Play(coords, CPlayer().ServerID, nil, timeElapsed)

    return sound
end

function m.CreateSound(id, url, type, options)
    if id and m.soundsById[id] then
        m.soundsById[id]:Destroy()
    end

    local sound = m.CSound(id, url, type, options)
    sound:once('destroyed', function()
        if m.soundsById[sound.id] == sound then
            m.soundsById[sound.id] = nil
        end
    end)

    m.soundsById[sound.id] = sound

    return sound
end

function m.PreloadDecoded(url)
    if not m.frame or type(url) ~= 'string' or url == '' then
        return
    end

    m.frame:SendMessage({
        action = "preloadDecoded",
        url = url
    })
end

function m.ReleaseDecoded(urlPrefix)
    if not m.frame then
        return
    end

    m.frame:SendMessage({
        action = "releaseDecoded",
        prefix = urlPrefix
    })
end

function m.UpdateVolumePreference()
    for _, sound in pairs(m.soundsById) do
        sound:UpdateVolumePreference()
    end
end

if MATCH_PROJECT("rp:life") then
    m:Thread(function()
        local sfxLevel, musicLevel

        while true do
            local newSfxLevel, newMusicLevel = SEED.GetGameVolume(E.SoundTypes.EFFECT), SEED.GetGameVolume(E.SoundTypes.MUSIC)
            if newSfxLevel ~= sfxLevel or newMusicLevel ~= musicLevel then
                sfxLevel, musicLevel = newSfxLevel, newMusicLevel
                m.UpdateVolumePreference()
            end

            Wait(500)
        end
    end)
end

if DEV then
    RegisterCommand("testvolume", function(_, args)
        local soundType = args[1] == "music" and E.SoundTypes.MUSIC or E.SoundTypes.EFFECT
        m.CPlayUrlPos("test_volume", ("%s/sounds/break_shield.ogg"):format(Modules.Get("items"):GetCfxNuiPath()), soundType, 1.0, nil, true)
    end)

    RegisterCommand("stopvolume", function()
        m.Destroy("test_volume")
    end)
end
