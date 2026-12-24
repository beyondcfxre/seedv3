--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm('emotes-gta5')

local PRESETS_KVP_KEY <const> = 'emote_presets'

local presets = nil

local function getPresets()
    if not presets then
        local storedPresets = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(PRESETS_KVP_KEY))

        presets = storedPresets and json.decode(storedPresets) or {}
    end

    return presets
end

local function getEmotePresetName(emoteId)
    local emote = m.GetEmote(emoteId)

    return emote?.options?.preset
end

local function storePreset(presetName, emoteId)
    local currentPresets = getPresets()

    currentPresets[presetName] = emoteId

    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(PRESETS_KVP_KEY), json.encode(currentPresets))

    m.RefreshUiState()
end

function m.SetEmotePreset(emoteId)
    local presetName = getEmotePresetName(emoteId)

    if not presetName or getPresets()[presetName] == emoteId then
        return
    end

    storePreset(presetName, emoteId)
end

function m.ToggleEmotePreset(emoteId)
    local presetName = getEmotePresetName(emoteId)

    if not presetName then
        return
    end

    local cleared = getPresets()[presetName] == emoteId

    storePreset(presetName, not cleared and emoteId or nil)

    local sitprops = Modules.Get('sitprops')

    if presetName == 'sit' and sitprops then
        sitprops.RefreshSeat()
    end

    GAME.Notification(cleared and i18n("emotes_preset_removed") or i18n("emotes_preset_set"))
end

function m.GetPresetEmote(presetName)
    local emoteId = getPresets()[presetName]

    if not emoteId then
        return nil
    end

    local emote = m.GetEmote(emoteId)

    if not emote then
        return nil
    end

    return emoteId, emote
end

function m.GetActivePresetEmotes()
    local emoteIds = {}

    for presetName in pairs(getPresets()) do
        local emoteId = m.GetPresetEmote(presetName)

        if emoteId then
            emoteIds[#emoteIds + 1] = emoteId
        end
    end

    return emoteIds
end
