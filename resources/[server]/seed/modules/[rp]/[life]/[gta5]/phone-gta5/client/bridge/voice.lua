--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local MumbleIsPlayerTalking <const> = MumbleIsPlayerTalking

local voice <const> = Modules.Get('voice')
local VOICE_REGISTRY <const> = 'phone-gta5'

m.bridge = m.bridge or {}

function m.bridge.IsTalking()
    return MumbleIsPlayerTalking(PlayerId()) == true
end

local function getVoiceMaxDistance()
    local proximity <const> = MumbleGetTalkerProximity()

    return -0.3045 * proximity ^ 2 + 5.016 * proximity - 2.5919
end

function m.bridge.GetVoiceVolume(distance)
    local maxDistance <const> = getVoiceMaxDistance()

    if distance <= 0 then
        return 1.0
    elseif distance >= maxDistance then
        return 0.0
    end

    return math.floor((1 - distance / maxDistance) ^ 2 * 100) / 100
end

local function getSoundSettings()
    local phoneState <const> = m.phoneState
    local settings <const> = phoneState and phoneState.settings

    return settings and settings.sound
end

local talking = false

local talkingInterval <const> = m.interval.new(function()
    local isTalking <const> = m.bridge.IsTalking()

    if isTalking ~= talking then
        talking = isTalking
        m.UI.Send('camera:toggleMicrophone', talking)
    end
end, 100, false)

local CALL_EFFECT <const> = {
    [`freq_low`] = 200.0,
    [`freq_hi`] = 4500.0,
    [`o_freq_lo`] = 150.0,
    [`o_freq_hi`] = 5000.0,
    [`fudge`] = 0.2,
    [`rm_mod_freq`] = 150.0,
    [`rm_mix`] = 0.04,
}

local function createSubmix(name, withEffect)
    local submixId <const> = CreateAudioSubmix(name)

    if withEffect then
        SetAudioSubmixEffectRadioFx(submixId, 0)
        SetAudioSubmixEffectParamInt(submixId, 0, `default`, 1)

        for hash, value in pairs(CALL_EFFECT) do
            SetAudioSubmixEffectParamFloat(submixId, 0, hash, value)
        end
    end

    SetAudioSubmixOutputVolumes(submixId, 0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0)
    AddAudioSubmixOutput(submixId, 0)

    return submixId
end

local voiceConfig <const> = m:CFG().Voice

local callSubmix = voiceConfig.CallEffects and createSubmix('phone-call', true) or nil

local speakerSubmixes

local speakerVolume <const> = math.max(0.0, math.min(voiceConfig.SpeakerVolume or 0.4, 1.0))

if voiceConfig.NearbyCalls and voiceConfig.SpatialAudio then
    speakerSubmixes = {}

    for i = 1, math.max(voiceConfig.SpatialAudioSubmixes or 1, 1) do
        speakerSubmixes[i] = { submixId = createSubmix('phone-speaker-' .. i, voiceConfig.CallEffects) }
    end
end

local voiceTargets = {}

local callLinks = {}

local liveListeners = {}

local function isWatching(source)
    local getWatchingSources <const> = m.impl.GetWatchingSources

    return getWatchingSources ~= nil and m.util.contains(getWatchingSources(), source)
end

local function forgetTarget(source)
    voiceTargets[source] = nil

    if not callLinks[source] then
        voice.RemoveVoiceTargetPlayer(VOICE_REGISTRY, source)
        MumbleSetVolumeOverrideByServerId(source, -1.0)
    end
end

local function getSpeakerSubmix(source)
    if not speakerSubmixes then
        return nil
    end

    for i = 1, #speakerSubmixes do
        if speakerSubmixes[i].source == source then
            return speakerSubmixes[i]
        end
    end

    return nil
end

local voiceTargetsInterval <const> = m.interval.new(function()
    local sound <const> = getSoundSettings()
    local baseVolume <const> = sound and sound.volume or 0.5
    local callVolume <const> = sound and sound.callVolume or 0.5

    for source, target in pairs(voiceTargets) do
        voice.AddVoiceTargetPlayer(VOICE_REGISTRY, source)

        if liveListeners[source] or isWatching(source) then
            MumbleSetVolumeOverrideByServerId(source, baseVolume)
        else
            MumbleSetVolumeOverrideByServerId(source, target.audible and callVolume * 0.7 or -1.0)
        end
    end

    for source, link in pairs(callLinks) do
        if link.send then
            voice.AddVoiceTargetPlayer(VOICE_REGISTRY, source)
        end

        if link.hear then
            local speaker <const> = type(link.hear) == 'number' and getSpeakerSubmix(link.hear) or nil
            local gain <const> = link.gain or 1.0

            if speaker then
                MumbleSetSubmixForServerId(source, speaker.submixId)
                MumbleSetVolumeOverrideByServerId(source, gain)
            else
                if callSubmix then
                    MumbleSetSubmixForServerId(source, callSubmix)
                end

                MumbleSetVolumeOverrideByServerId(source, (link.hear == true and callVolume * 0.7 or speakerVolume) * gain)
            end
        end
    end
end, 250, false)

local function refreshVoiceTargetsInterval()
    voiceTargetsInterval:toggle(next(voiceTargets) ~= nil or next(callLinks) ~= nil)
end

local spatialAudioInterval <const> = m.interval.new(function(self)
    local calculate <const> = m.impl.CalculateSpatialAudio
    local camCoords <const> = GetFinalRenderedCamCoord()
    local camRot <const> = GetFinalRenderedCamRot(2)
    local inUse = false

    for i = 1, #speakerSubmixes do
        local submix <const> = speakerSubmixes[i]

        if submix.source then
            inUse = true

            local ped <const> = GetPlayerPed(GetPlayerFromServerId(submix.source))

            if calculate and DoesEntityExist(ped) and ped ~= PlayerPedId() then
                local volumes <const> = calculate(camCoords, camRot, GetEntityCoords(ped), 15.0, speakerVolume)

                SetAudioSubmixOutputVolumes(submix.submixId, 0, volumes.frontLeft, volumes.frontRight,
                    volumes.rearLeft, volumes.rearRight, 0.0, 0.0)
            end
        end
    end

    if not inUse then
        self:toggle(false)
    end
end, 50, false)

function m.bridge.SetSpatialAudioSubmixForSource(source)
    if not speakerSubmixes or getSpeakerSubmix(source) then
        return
    end

    local free <const> = getSpeakerSubmix(nil)

    if not free then
        return
    end

    free.source = source
    spatialAudioInterval:toggle(true)
end

function m.bridge.ResetSpatialAudioSubmixForSource(source)
    local submix <const> = getSpeakerSubmix(source)

    if not submix then
        return
    end

    for id, link in pairs(callLinks) do
        if link.hear == source then
            MumbleSetSubmixForServerId(id, -1)
        end
    end

    submix.source = nil
end

local function asList(sources)
    return type(sources) == 'table' and sources or { sources }
end

m:OnNet('phone:phone:setCallEffect', function(source, enabled)
    if not callSubmix then
        return
    end

    Wait(500)
    MumbleSetSubmixForServerId(source, enabled and callSubmix or -1)
end)

m:OnNet('phone:phone:addVoiceTarget', function(options)
    local mySource <const> = GetPlayerServerId(PlayerId())
    local sources <const> = asList(options.sources)

    for i = 1, #sources do
        local id <const> = sources[i]

        if id ~= mySource then
            voiceTargets[id] = { audible = voiceTargets[id] ~= nil and voiceTargets[id].audible == true }
        end
    end

    refreshVoiceTargetsInterval()
end)

m:OnNet('phone:phone:removeVoiceTarget', function(sources)
    local mySource <const> = GetPlayerServerId(PlayerId())

    sources = asList(sources)

    for i = 1, #sources do
        if sources[i] ~= mySource then
            forgetTarget(sources[i])
        end
    end

    refreshVoiceTargetsInterval()
end)

local function resetHearing(id)
    MumbleSetVolumeOverrideByServerId(id, -1.0)

    if voiceConfig.CallEffects or voiceConfig.SpatialAudio then
        MumbleSetSubmixForServerId(id, -1)
    end
end

m:OnNet('phone:phone:setCallLinks', function(links)
    local mySource <const> = GetPlayerServerId(PlayerId())
    local fresh = {}

    for i = 1, #links do
        local link <const> = links[i]

        if link.id ~= mySource and (link.hear or link.send) then
            fresh[link.id] = { hear = link.hear, send = link.send == true, gain = link.gain }
        end
    end

    for id, old in pairs(callLinks) do
        local link <const> = fresh[id]

        if not link or (old.send and not link.send) then
            if not voiceTargets[id] then
                voice.RemoveVoiceTargetPlayer(VOICE_REGISTRY, id)
            end
        end

        if not link or (old.hear and not link.hear) then
            resetHearing(id)
        end
    end

    callLinks = fresh
    refreshVoiceTargetsInterval()
end)

m:OnNet('phone:instagram:enteredProximity', function(source, liveHost)
    if not isWatching(liveHost) then
        return
    end

    local player <const> = GetPlayerFromServerId(source)

    if player ~= -1 and #(GetEntityCoords(GetPlayerPed(player)) - GetEntityCoords(PlayerPedId())) <= 15.0 then
        return
    end

    voiceTargets[source] = { audible = true }
    liveListeners[source] = true
    refreshVoiceTargetsInterval()
end)

m:OnNet('phone:instagram:leftProximity', function(source)
    liveListeners[source] = nil
    forgetTarget(source)
    refreshVoiceTargetsInterval()
end)

CreateThread(function()
    m.UI.On('isTalking', function(_, cb)
        cb(m.bridge.IsTalking())
    end)

    m.UI.On('toggleTalkingInterval', function(enabled, cb)
        talkingInterval:toggle(enabled == true)
        cb('ok')
    end)

    m.UI.On('waitUntilNotTalking', function(_, cb)
        if voiceConfig.WaitUntilNotTalking then
            while m.bridge.IsTalking() do
                Wait(0)
            end
        end

        cb(true)
    end)
end)
