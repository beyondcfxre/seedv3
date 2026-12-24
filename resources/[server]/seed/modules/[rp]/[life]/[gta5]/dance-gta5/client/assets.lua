--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local releases = nil
local loadingAssets = false

function m.AssetsLoaded()
    return releases ~= nil
end

function m.LoadAll()
    while loadingAssets do
        Wait(0)
    end

    if releases then
        return
    end

    loadingAssets = true

    local list = {}

    for _, style in ipairs(m.Styles) do
        list[#list + 1] = GAME.RequestClipSet(style.clipset)
    end

    for _, action in ipairs(m.Actions) do
        list[#list + 1] = GAME.RequestAnimDict(action.upperDict)
        list[#list + 1] = GAME.RequestClipSet(action.upperClipsetName)
    end

    releases = list
    loadingAssets = false
end

function m.ReleaseAll()
    if not releases then
        return
    end

    for _, release in ipairs(releases) do
        release()
    end

    releases = nil
end

function m.ProcessAnimationClips()
    local dict = m.Styles[state.danceStyle].dict

    state.clipData.length = GetAnimDuration(dict, "MED_CENTER")

    for i, clip in ipairs(m.DanceClips) do
        local _, firstBeat = GTA5.FindAnimEventPhase(dict, clip, "FirstBeat")
        local _, secondBeat = GTA5.FindAnimEventPhase(dict, clip, "SecondBeat")
        local diff = (secondBeat or 0.0) - (firstBeat or 0.0)
        local beatsPerFullAnim = diff > 0 and (1.0 / diff) + 1 or 0.0

        state.clipData.clips[i] = { firstBeatPhase = firstBeat or 0.0, beatPhaseDiff = diff, bps = beatsPerFullAnim / state.clipData.length }
    end
end

function m.LoadSettings()
    local style = GetResourceKvpString("dance_style")

    state.danceStyle = style and tonumber(style) or (IsPedMale(CPlayer().Ped) and m.DefaultMaleStyle or m.DefaultFemaleStyle)

    local action = GetResourceKvpString("dance_action")

    state.actionIndex = action and tonumber(action) or m.DefaultAction
end
