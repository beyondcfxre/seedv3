--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

local NUI_BASED_FADE <const> = IS_GTA5 and MATCH_PROJECT("rp:life")
local FadeState <const> = {
    FADED_IN   = 0,
    FADED_OUT  = 1,
    FADING_IN  = 2,
    FADING_OUT = 3,
}

local currentFadeState = FadeState.FADED_IN
local currentFadeToken = 0
local currentTipInfo = nil

local function shouldUseNative()
    return not NUI_BASED_FADE or not m.vueUi
end

function SEED.IsScreenFadedOut()
    return currentFadeState == FadeState.FADED_OUT or IsScreenFadedOut()
end

function SEED.IsScreenFadedIn()
    return currentFadeState == FadeState.FADED_IN and IsScreenFadedIn()
end

function SEED.IsScreenFadingOut()
    return currentFadeState == FadeState.FADING_OUT or IsScreenFadingOut()
end

function SEED.IsScreenFadingIn()
    return currentFadeState == FadeState.FADING_IN or IsScreenFadingIn()
end

function SEED.DoScreenFadeOut(duration, info)
    duration = duration or 500

    if shouldUseNative() then
        DoScreenFadeOut(duration)
        return
    end

    local isAlreadyOut = currentFadeState == FadeState.FADED_OUT or currentFadeState == FadeState.FADING_OUT

    if isAlreadyOut and not info then
        info = currentTipInfo
    end

    currentTipInfo = info

    currentFadeToken += 1
    local token = currentFadeToken

    currentFadeState = FadeState.FADING_OUT
    m.vueUi:SendMessage({
        action = "gameTransition_setData",
        fadeInDuration = duration,
        title = info?.title,
        description = info?.description and m.ReplaceControlTokens(info.description),
        bgImg = info?.bgImg
    })

    m.vueUi:Focus(false, false, "gameTransition")

    CreateThread(function()
        Wait(duration)

        if token ~= currentFadeToken then
            return
        end

        currentFadeState = FadeState.FADED_OUT
    end)
end

function SEED.DoScreenFadeIn(duration)
    duration = duration or 500

    if shouldUseNative() then
        DoScreenFadeIn(duration)
        return
    end

    currentTipInfo = nil

    currentFadeToken += 1
    local token = currentFadeToken

    DoScreenFadeIn(duration)

    currentFadeState = FadeState.FADING_IN
    m.vueUi:SendMessage({
        action = "gameTransition_close",
        fadeOutDuration = duration
    })

    m.vueUi:Unfocus("gameTransition")

    CreateThread(function()
        Wait(duration)

        if token ~= currentFadeToken then
            return
        end

        currentFadeState = FadeState.FADED_IN
    end)
end

m:On("ready", function()
    m.vueUi:on("focus", function()
        local isOut = currentFadeState == FadeState.FADED_OUT or currentFadeState == FadeState.FADING_OUT
        local top = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]

        if isOut and top and top.owner ~= "gameTransition" then
            m.vueUi:Focus(false, false, "gameTransition")
        end
    end)
end)

exports("game_IsScreenFadedOut",  SEED.IsScreenFadedOut)
exports("game_IsScreenFadedIn",   SEED.IsScreenFadedIn)
exports("game_IsScreenFadingOut", SEED.IsScreenFadingOut)
exports("game_IsScreenFadingIn",  SEED.IsScreenFadingIn)
exports("game_DoScreenFadeOut",   SEED.DoScreenFadeOut)
exports("game_DoScreenFadeIn",    SEED.DoScreenFadeIn)
