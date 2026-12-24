--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.RadioEnabled = true
CFG.DefaultVolume = 0.3
CFG.DefaultBips = false

CFG.MinSafeVoiceTrust = 1

CFG.Errors = {
    [0x1] = "generic_error",
    [0x2] = "reserved_frequency"
}

if not MATCH_PROJECT('rp:ninja') then
    if GetConvar('voice_useNativeAudio', 'false') == 'true' then
        CFG.VoiceModes = {
            { 1.2, i18n("whisper") },
            { 2.8, i18n("normal") },
            { 8.0, i18n("shout") }
        }
    else
        CFG.VoiceModes = {
            { 2.0,  i18n("whisper") },
            { 7.0,  i18n("normal") },
            { 15.0, i18n("shout") }
        }
    end
else
    CFG.VoiceModes = {
        { 1.8, i18n("whisper") },
        { 3.6, i18n("normal") },
        { 12.0, i18n("shout") }
    }
end

CFG.EnableRadioAnim = not MATCH_PROJECT('rp:ninja')

CFG.RadioSpeakerRange = 10.0
CFG.RadioSpeakerVolume = 0.5
CFG.RadioSpeakerSubmixes = 2
CFG.RadioSpeakerRefreshRate = 100

CFG.MegaphoneRangeMultiplier = 2.5

CFG.MegaphoneFullVolumeDistance = 4.0

CFG.MegaphoneVolumeRefreshRate = 100

Modules.Get('voice'):CFG(CFG)