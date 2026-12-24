--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("prospecting-gta5")
local CFG = m:CFG()

local RING_SIZE <const> = 1.5
local ULTRA_RELEASE_GRACE <const> = 0.75

local FEEDBACK_STEPS <const> = {
    { distance = CFG.DigDistance, ultra = true,  period = 0.0,              colour = { 255, 100, 100 } },
    { distance = 4.0,             period = 0.45, colour = { 255, 150, 150 } },
    { distance = 5.0,             period = 0.55, colour = { 255, 150, 150 } },
    { distance = 6.5,             period = 0.70, colour = { 255, 150, 150 } },
    { distance = 7.5,             period = 0.85, colour = { 255, 150, 150 } },
    { distance = 10.0,            period = 1.10, colour = { 255, 150, 150 } },
    { distance = 12.5,            period = 1.40, colour = { 255, 255, 150 } },
    { distance = 15.0,            period = 1.75, colour = { 255, 255, 150 } },
    { distance = 20.0,            period = 2.10, colour = { 255, 255, 150 } },
    { distance = 25.0,            period = 2.50, colour = { 150, 255, 150 } },
    { distance = 30.0,            period = 3.25, colour = { 150, 255, 150 } }
}

local IDLE_FEEDBACK <const> = { idle = true, period = 3.5, colour = { 255, 255, 255 } }

local ringProgress = 0.0
local ringColour = { 150, 255, 150 }
local ultraLocked = false
local ultraReleaseTimer = 0.0
local audioEnabled = true

function m.ResolveFeedback(distance)
    for i = 1, #FEEDBACK_STEPS do
        if distance < FEEDBACK_STEPS[i].distance then
            return FEEDBACK_STEPS[i]
        end
    end

    return IDLE_FEEDBACK
end

function m.IsScannerAudioEnabled()
    return audioEnabled
end

function m.ToggleScannerAudio()
    audioEnabled = not audioEnabled
    PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
end

function m.ResetScanner()
    ringProgress = 0.0
    ultraLocked = false
    ultraReleaseTimer = 0.0
end

local function playBeep()
    if audioEnabled then
        PlaySoundFrontend(-1, "ATM_WINDOW", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
    end
end

local function drawRing(coords, size, alpha, colour)
    DrawMarker(1, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, size, size, 0.2, colour[1], colour[2], colour[3], alpha, false, false, 2, false, nil, nil, false)
    DrawMarker(6, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 270.0, 0.0, 0.0, size, 0.1, size, colour[1], colour[2], colour[3], alpha, false, false, 2, false, nil, nil, false)
end

local function releaseUltra()
    if not ultraLocked then
        return
    end

    ultraReleaseTimer = ultraReleaseTimer + GetFrameTime()

    if ultraReleaseTimer > ULTRA_RELEASE_GRACE then
        ultraLocked = false
    end
end

local function renderUltra(coords, feedback)
    ultraReleaseTimer = 0.0

    if not ultraLocked then
        ultraLocked = true

        if audioEnabled then
            PlaySoundFrontend(-1, "BOATS_PLANES_HELIS_BOOM", "MP_LOBBY_SOUNDS", false)
        end
    end

    drawRing(coords, 1.20 * RING_SIZE, 150, feedback.colour)
    drawRing(coords, 0.70 * RING_SIZE, 200, feedback.colour)
    drawRing(coords, 0.20 * RING_SIZE, 255, feedback.colour)
end

function m.RenderScanner(coords, feedback)
    if not feedback then
        ringProgress = 0.0
        releaseUltra()
        return
    end

    if feedback.ultra then
        ringProgress = 0.0
        renderUltra(coords, feedback)
        return
    end

    releaseUltra()

    if (ringColour == IDLE_FEEDBACK.colour) ~= (feedback.idle == true) then
        ringProgress = 0.0
        ringColour = feedback.colour
    end

    ringProgress = ringProgress + GetFrameTime() / feedback.period * 100.0

    if ringProgress >= 100.0 then
        ringProgress = ringProgress % 100.0
        ringColour = feedback.colour

        if not feedback.idle then
            playBeep()
        end
    end

    local progress <const> = ringProgress / 100.0

    drawRing(coords, progress * RING_SIZE, math.floor(255.0 - progress * 155.0), ringColour)
end
