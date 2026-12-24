--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local voice = Modules.Get("voice")

local radio = Modules.Get("radio-gta5")

local lastVoiceRange, lastMegaphone, lastRadioFrequency, lastSpeaking, lastRadioSpeaking, lastMuted = nil, nil, nil, nil, nil, nil
function m.UpdateVoice()
    local radioChannel <const> = voice.GetRadioChannel()
    local radioFrequency <const> = radioChannel > 0 and radio.FrequencyToString(radioChannel) or nil
    local radioSpeaking <const> = radioFrequency ~= nil and voice.IsRadioTargetsActive()
    local muted <const> = voice.isSelfMuted == true
    local speaking <const> = radioSpeaking or (not voice.isMuted and not muted and MumbleIsPlayerTalking(CPlayer().ID))
    local voiceRange <const> = voice.GetVoiceRangeIndex()
    local megaphone <const> = voice.forcedVoiceMode ~= nil

    if voiceRange ~= lastVoiceRange or megaphone ~= lastMegaphone or radioFrequency ~= lastRadioFrequency or muted ~= lastMuted then
        lastVoiceRange, lastMegaphone, lastRadioFrequency, lastSpeaking, lastRadioSpeaking, lastMuted = voiceRange, megaphone, radioFrequency, speaking, radioSpeaking, muted

        m.SendHud({
            action = "hud_setVoice",
            voice = { speaking = speaking, radioSpeaking = radioSpeaking, range = lastVoiceRange, megaphone = megaphone, radioFrequency = radioFrequency, muted = muted }
        })

        return
    end

    if speaking ~= lastSpeaking or radioSpeaking ~= lastRadioSpeaking then
        lastSpeaking, lastRadioSpeaking = speaking, radioSpeaking

        m.SendHud({ action = "hud_setSpeaking", speaking = speaking, radioSpeaking = radioSpeaking })
    end
end
