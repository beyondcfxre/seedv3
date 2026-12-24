--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("voice")
local CFG = m:CFG()

local radio = Modules.Get('radio-gta5')

local audio = Modules.Get('audio')

if IS_RDR3 then
    CFG.RadioEnabled = false
    return
end

local RADIO_MODULE_ID <const> = 0x1
local RADIO_SPEAKER_MODULE_ID <const> = 0x4

local SPEAKER_VOLUME_EPSILON <const> = 0.02
local SPEAKER_LEAVE_MARGIN <const> = 1.0

local RADIO_EMOTE <const> = "wt4"

local radioEffectId <const> = CreateAudioSubmix('Radio')
SetAudioSubmixEffectRadioFx(radioEffectId, 0)
SetAudioSubmixEffectParamInt(radioEffectId, 0, `default`, 1)
AddAudioSubmixOutput(radioEffectId, 0)

local function createSpeakerSubmix(name)
    local submixId <const> = CreateAudioSubmix(name)
    if submixId == -1 then
        return nil
    end

    SetAudioSubmixEffectRadioFx(submixId, 0)
    SetAudioSubmixEffectParamInt(submixId, 0, `default`, 1)
    SetAudioSubmixEffectParamFloat(submixId, 0, `freq_low`, 350.0)
    SetAudioSubmixEffectParamFloat(submixId, 0, `freq_hi`, 4200.0)
    SetAudioSubmixEffectParamFloat(submixId, 0, `fudge`, 0.3)
    SetAudioSubmixOutputVolumes(submixId, 0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0)
    AddAudioSubmixOutput(submixId, 0)

    return submixId
end

local speakerEffectId <const> = createSpeakerSubmix('RadioSpeaker')
local speakerSubmixes = {}

for i = 1, CFG.RadioSpeakerSubmixes do
    local submixId <const> = createSpeakerSubmix('RadioSpeaker' .. i)

    if submixId then
        speakerSubmixes[#speakerSubmixes + 1] = { submixId = submixId }
    end
end

local radioData = {}
local radioChannel = 0
local isRadioPressed = false
local radioSpeaker = false

local speakerTargets = {}

local speakersWatched = {}

local speakersNear = {}

local speakerTalkers = {}

local speakerApplied = {}

local speakerThreadRunning = false

local isTransmitting = false

local radioVolume = CFG.DefaultVolume
local radioBips = CFG.DefaultBips
local radioMuted = false
local radioJammed = false

local function getEffectiveRadioVolume()
    return (radioMuted or radioJammed) and 0.0 or radioVolume
end

m.radioVolumeKvp = 'voice:radio_volume'
m.radioBipsKvp = 'voice:radio_bips'

local currentRadioAnim = nil

local function stopRadioTalkAnim()
    if not CFG.EnableRadioAnim or not currentRadioAnim then
        return
    end

    local emotes = Modules.Get('emotes-gta5')
    emotes.StopEmoteAnim(currentRadioAnim)

    currentRadioAnim = nil

    m:EmitServer('radio:talkAnim', nil)
end

function m.IsRadioTargetsActive()
    return isRadioPressed
end

function m.IsRadioTalkAnimPlaying()
    return currentRadioAnim ~= nil
end

function m.GetRadioChannel()
    return radioChannel
end

function m.PlayBipSound(enabled)
    if not radioBips then
        return
    end

    local soundFile = ('%s/sounds/mic_click_%s.ogg'):format(m:GetCfxNuiPath(), enabled and 'on' or 'off')
    audio.CPlayUrlPos("radio_bip", soundFile, E.SoundTypes.EFFECT, 0.25, nil, false)
end

local function canPlayRadioTalkAnim()
    local player <const> = CPlayer()
    if (not player.OnFoot and not player.InVehicle) or player.IsEnteringVehicle or player.IsExitingVehicle or player.Fighting then
        return false
    end

    local state <const> = LocalPlayer.state
    if IsPedRagdoll(player.Ped) or state.knockedOut or state.hasHandsUp or state.callAnswered then
        return false
    end

    local emotes = Modules.Get('emotes-gta5')
    if emotes.IsEmoteBlocked({}) then
        return false
    end

    local phone = Modules.Get('phone-gta5')
    if phone and phone.IsOpen() then
        return false
    end

    local items = Modules.Get('items')
    return not (items and items.IsPlayerCuffed())
end

local function startRadioTalkAnim()
    if not CFG.EnableRadioAnim or currentRadioAnim or not canPlayRadioTalkAnim() then
        return
    end

    local emotes = Modules.Get('emotes-gta5')

    local emoteId = emotes.GetPresetEmote('radio') or RADIO_EMOTE
    if not emotes.GetEmote(emoteId) then
        return
    end

    emotes.PlayEmoteAnim(emoteId)
    currentRadioAnim = emoteId

    m:EmitServer('radio:talkAnim', emoteId)
end

local function clearRadio(_radioData)
    local PlayerServerId = CPlayer().ServerID
    local targetsToRemove = {}

    for targetId, enabled in pairs(_radioData) do
        if targetId ~= PlayerServerId then
            targetsToRemove[#targetsToRemove + 1] = targetId
        end
    end

    m.ToggleVoice(targetsToRemove, false, RADIO_MODULE_ID)

    if m.IsRadioTargetsActive() then
        isRadioPressed = false

        stopRadioTalkAnim()

        if isTransmitting then
            isTransmitting = false

            m.ClearVoiceTargetPlayers(RADIO_MODULE_ID)
            m:EmitServer('radio:talking', false)
        end
    end
end

function m.SetRadioChannel(channel, noSync)
    channel = tonumber(channel)
    if not channel then
        return
    end

    local oldChannel = radioChannel
    radioChannel = channel

    local oldRadioData = table.clone(radioData)
    radioData = {}
    speakerTargets = {}
    radioSpeaker = false

    if not noSync then
        m:EmitServer('radio:setChannel', channel)
    end

    if channel > 0 then
        if oldChannel > 0 then
            clearRadio(oldRadioData)
        end
    else
        clearRadio(oldRadioData)
    end
end

m:OnNet('radio:sync', function(_radioData, listeners)
    radioData = _radioData
    speakerTargets = Utils.Table.MakeSet(listeners)

    if isTransmitting then
        m.AddVoiceTargetPlayers(RADIO_MODULE_ID, speakerTargets)
    end

    local PlayerServerId = CPlayer().ServerID
    for targetId, enabled in pairs(_radioData) do
        if targetId ~= PlayerServerId and enabled then
            m.ToggleVoice(targetId, enabled, RADIO_MODULE_ID, radioEffectId, getEffectiveRadioVolume())
        end
    end
end)

m:OnNet('radio:talking', function(playerId, enabled)
    radioData[playerId] = enabled
    m.PlayBipSound(enabled)
    m.ToggleVoice(playerId, enabled, RADIO_MODULE_ID, radioEffectId, getEffectiveRadioVolume())
end)

local function getSpeakerVolume(distance)
    local range <const> = CFG.RadioSpeakerRange
    if distance >= range then
        return 0.0
    end

    return CFG.RadioSpeakerVolume * (1.0 - distance / range) ^ 2
end

local function applySpeakerVolume(talker, volume, submixId)
    local applied <const> = speakerApplied[talker]
    if applied and applied.submixId == submixId and (applied.volume == 0.0) == (volume == 0.0) and math.abs(applied.volume - volume) < SPEAKER_VOLUME_EPSILON then
        return
    end

    speakerApplied[talker] = { volume = volume, submixId = submixId }

    if volume == 0.0 then
        m.ToggleVoice(talker, false, RADIO_SPEAKER_MODULE_ID)
        return
    end

    m.ToggleVoice(talker, true, RADIO_SPEAKER_MODULE_ID, submixId, volume)
end

local function getSpeakerSubmix(talker)
    local free = nil

    for i = 1, #speakerSubmixes do
        local submix <const> = speakerSubmixes[i]
        if submix.talker == talker then
            return submix
        end

        if not free and not submix.talker then
            free = submix
        end
    end

    if free then
        free.talker = talker
    end

    return free
end

local function freeSpeakerSubmix(talker)
    for i = 1, #speakerSubmixes do
        if speakerSubmixes[i].talker == talker then
            speakerSubmixes[i].talker = nil
        end
    end
end

local function releaseSpeakerTalker(talker)
    speakerTalkers[talker] = nil
    speakerApplied[talker] = nil
    freeSpeakerSubmix(talker)
    m.ToggleVoice(talker, false, RADIO_SPEAKER_MODULE_ID)
end

local function playSpeakerTalker(talker, distance, speakerCoords, camCoords, camRot)
    local submix <const> = getSpeakerSubmix(talker)
    if not submix then
        applySpeakerVolume(talker, getSpeakerVolume(distance), speakerEffectId)
        return
    end

    local volumes <const> = m.CalculateSpatialAudio(camCoords, camRot, speakerCoords, CFG.RadioSpeakerRange, CFG.RadioSpeakerVolume)
    SetAudioSubmixOutputVolumes(submix.submixId, 0, volumes.frontLeft, volumes.frontRight, volumes.rearLeft, volumes.rearRight, 0.0, 0.0)
    applySpeakerVolume(talker, 1.0, submix.submixId)
end

local function enterSpeaker(speaker)
    if speakersNear[speaker] then
        return
    end

    speakersNear[speaker] = true
    m:EmitServer('radio:enteredSpeaker', speaker)
end

local function leaveSpeaker(speaker)
    if not speakersNear[speaker] then
        return
    end

    speakersNear[speaker] = nil
    m:EmitServer('radio:leftSpeaker', speaker)
end

local function startSpeakerThread()
    if speakerThreadRunning then
        return
    end

    speakerThreadRunning = true

    m:Thread(function()
        local distances <const> = {}
        local positions <const> = {}

        while next(speakersWatched) or next(speakerTalkers) do
            local coords <const> = CPlayer().Coords

            table.wipe(distances)
            table.wipe(positions)

            for speaker in pairs(speakersWatched) do
                local player <const> = GetPlayerFromServerId(speaker)
                local ped <const> = player ~= -1 and GetPlayerPed(player) or 0
                local position <const> = ped ~= 0 and GetEntityCoords(ped) or nil
                local distance <const> = position and #(coords - position) or math.huge

                distances[speaker] = distance
                positions[speaker] = position

                if distance <= CFG.RadioSpeakerRange then
                    enterSpeaker(speaker)
                elseif distance > CFG.RadioSpeakerRange + SPEAKER_LEAVE_MARGIN then
                    leaveSpeaker(speaker)
                end
            end

            if next(speakerTalkers) then
                local camCoords <const> = GetFinalRenderedCamCoord()
                local camRot <const> = GetFinalRenderedCamRot(2)

                for talker, speakers in pairs(speakerTalkers) do
                    local nearest, nearestDistance = nil, CFG.RadioSpeakerRange

                    for i = 1, #speakers do
                        local distance <const> = speakersNear[speakers[i]] and distances[speakers[i]]

                        if distance and distance < nearestDistance then
                            nearest, nearestDistance = speakers[i], distance
                        end
                    end

                    if nearest then
                        playSpeakerTalker(talker, nearestDistance, positions[nearest], camCoords, camRot)
                    else
                        freeSpeakerSubmix(talker)
                        applySpeakerVolume(talker, 0.0)
                    end
                end
            end

            Wait(CFG.RadioSpeakerRefreshRate)
        end

        speakerThreadRunning = false
    end)
end

m:OnNet('radio:speakerTalking', function(talker, talking, speakers)
    if not talking then
        releaseSpeakerTalker(talker)
        return
    end

    speakerTalkers[talker] = speakers
    startSpeakerThread()
end)

AddStateBagChangeHandler('radioSpeaker', nil, function(bagName, key, value)
    local src = tonumber(bagName:match('^player:(%d+)$'))
    if not src or src == GetPlayerServerId(PlayerId()) then
        return
    end

    if value == true then
        speakersWatched[src] = true
        startSpeakerThread()
        return
    end

    speakersWatched[src] = nil
    speakersNear[src] = nil
end)

AddEventHandler('onPlayerDropped', function(src)
    speakersWatched[src] = nil
    speakersNear[src] = nil

    if speakerTalkers[src] then
        releaseSpeakerTalker(src)
    end
end)

function m.SetRadioSpeaker(enabled)
    enabled = enabled == true
    if radioChannel <= 0 or radioSpeaker == enabled then
        return
    end

    radioSpeaker = enabled
    m:EmitServer('radio:setSpeaker', enabled)
    GAME.Notification(enabled and i18n("voice_radio_speaker_on") or i18n("voice_radio_speaker_off"))
end

SEED.On('ambulanceDeathStarted', function()
    radioMuted = true
    m.UpdateToggledVoicesVolume(RADIO_MODULE_ID, 0.0)
end)

SEED.On('ambulanceDeathEnded', function()
    radioMuted = false
    m.UpdateToggledVoicesVolume(RADIO_MODULE_ID, getEffectiveRadioVolume())
end)

m:OnNet('radio:addPlayer', function(playerId)
    radioData[playerId] = false

    if isTransmitting then
        m.AddVoiceTargetPlayer(RADIO_MODULE_ID, playerId)
    end
end)

m:OnNet('radio:removePlayer', function(playerId)
    radioData[playerId] = nil
    if m.ToggleVoice(playerId, false, RADIO_MODULE_ID) then
        m.PlayBipSound(false)
    end

    if isTransmitting then
        m.RemoveVoiceTargetPlayer(RADIO_MODULE_ID, playerId)
    end
end)

m:OnNet('radio:markChannel', function(channel)
    radioChannel = channel
    radioSpeaker = false
    speakerTargets = {}
end)

m:OnNet('radio:addListener', function(playerId)
    speakerTargets[playerId] = true

    if isTransmitting then
        m.AddVoiceTargetPlayer(RADIO_MODULE_ID, playerId)
    end
end)

m:OnNet('radio:removeListener', function(playerId)
    speakerTargets[playerId] = nil

    if isTransmitting then
        m.RemoveVoiceTargetPlayer(RADIO_MODULE_ID, playerId)
    end
end)

local function stopTransmitting()
    if not isTransmitting then
        return
    end

    isTransmitting = false

    m.ClearVoiceTargetPlayers(RADIO_MODULE_ID)
    m:EmitServer('radio:talking', false)
end

local function disableRadioTalk()
    if radioChannel <= 0 or not m.IsRadioTargetsActive() then
        return
    end

    isRadioPressed = false
    m.PlayBipSound(false)

    stopRadioTalkAnim()
    stopTransmitting()
end

m:On('selfMuted', function(muted)
    if muted then
        disableRadioTalk()
    end
end)

function m.IsRadioJammed()
    return radioJammed
end

function m.SetRadioJammed(state)
    state = state == true
    if radioJammed == state then
        return
    end

    radioJammed = state
    m.UpdateToggledVoicesVolume(RADIO_MODULE_ID, getEffectiveRadioVolume())

    if state then
        stopTransmitting()
    end

    m:Emit('radioJammed', state)
end

RegisterCommand('+radiotalk', function()
    if not CFG.RadioEnabled then
        return
    end

    if CPlayer().Dead or m.isMuted or m.isSelfMuted then
        return
    end

    if CPlayer().Shooting or GAME.IsPressingAimControl() then
        return
    end

    if radioChannel <= 0 or m.IsRadioTargetsActive() then
        return
    end

    isRadioPressed = true
    m.PlayBipSound(true)

    startRadioTalkAnim()

    if not radioJammed then
        isTransmitting = true

        m.AddVoiceTargetPlayers(RADIO_MODULE_ID, radioData)
        m.AddVoiceTargetPlayers(RADIO_MODULE_ID, speakerTargets)
        m:EmitServer('radio:talking', true)
    end

    m:Thread(function()
        local nextAnimCheck = 0

        while m.IsRadioTargetsActive() do
            Wait(0)

            if CPlayer().Shooting or GAME.IsPressingAimControl() then
                disableRadioTalk()
                break
            end

            local now <const> = GetGameTimer()

            if currentRadioAnim and now >= nextAnimCheck then
                nextAnimCheck = now + 250

                if not canPlayRadioTalkAnim() then
                    stopRadioTalkAnim()
                end
            end

            SetControlNormal(0, 249, 1.0)
            SetControlNormal(1, 249, 1.0)
            SetControlNormal(2, 249, 1.0)
        end
    end)
end, false)

RegisterCommand('-radiotalk', function()
    if not CFG.RadioEnabled then
        return
    end

    disableRadioTalk()
end, false)

RegisterKeyMapping('+radiotalk', i18n("voice_control_radio_talk"), 'KEYBOARD', GetConvar('voice_defaultRadio', 'Y'))
TriggerEvent('chat:removeSuggestion', '/+radiotalk')
TriggerEvent('chat:removeSuggestion', '/-radiotalk')

function m.UpdateRadioVolume(volume)
    radioVolume = volume
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(m.radioVolumeKvp), tostring(volume))
    GAME.Notification(i18n("voice_radio_volume_set", math.floor(volume * 100)))
    m.UpdateToggledVoicesVolume(RADIO_MODULE_ID, getEffectiveRadioVolume())
end

function m.UpdateRadioBips(enableBips)
    radioBips = enableBips
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(m.radioBipsKvp), enableBips and "1" or "0")
    GAME.Notification(enableBips and i18n("voice_radio_bips_on") or i18n("voice_radio_bips_off"))
end

function m.GetRadioVolume()
    return radioVolume
end

function m.GetRadioBips()
    return radioBips
end

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    SEED.RemoveListener('onPlayerSpawned', onPlayerSpawned)

    local storedRadioVolume = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(m.radioVolumeKvp))
    if storedRadioVolume then
        radioVolume = tonumber(storedRadioVolume) or CFG.DefaultVolume
    end

    local storedRadioBips = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(m.radioBipsKvp))
    if storedRadioBips then
        radioBips = storedRadioBips == "1"
    end
end

SEED.On('playerSpawned', onPlayerSpawned)