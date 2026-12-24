--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")

m.State = {
    stage = m.Stage.IDLE,
    beatState = m.BeatState.DEFAULT,
    danceStyle = 1,
    actionIndex = m.DefaultAction,

    currentIntensity = 0.0,
    trueIntensity = 0.0,
    intensityMax = 0.0,
    direction = { x = 0.5, y = 0.5 },
    xSignalVelocity = 0.0,
    ySignalVelocity = 0.0,
    phaseSignal = 0.0,
    speedSignal = 1.0,

    startMoveNetwork = false,
    waitForIntro = false,
    haveStartedDance = false,
    shouldMoveToDance = false,
    stopDancingTime = 0,
    danceStartTime = nil,

    showMinimisedHelp = false,
    showControls = true,
    flourishStartTime = nil,
    upperToFullFlourishInput = nil,

    immunityLastBeat = 0,
    pulseIconOnImmunity = false,
    applyBoostMultiplier = false,
    acceptedInputForNextBeat = false,
    acceptedInputForPrevBeat = true,
    usingRhythmButtonAsHold = false,
    holdRhythmButtonDisplay = nil,
    allowRedMeter = false,
    beatCountSinceLastBoost = 0,

    loadingFlourish = false,
    flourishTriggerFT = 0.0,

    help = { kind = nil, usingKeyboard = nil },

    display = { scaleform = 0, intensity = 0, meter = 0.0, usingKeyboard = nil },
    clipData = { length = 1.0, clips = {} },
    lights = { current = { 255, 255, 255 }, start = { 255, 255, 255 }, finish = { 255, 255, 255 }, duration = 0, changedAt = nil },
    face = { startedAt = nil, durationMs = 0, intensity = -1 },
    history = { inputs = {}, delays = {}, read = 1, write = 1, lastWrite = 0 },
    stats = { consecutiveHits = 0, consecutiveMissFails = 0 },

    audio = { secondsToNextBeat = 0.0, bpm = 0.0, totalBeatCount = 0, prevBeatTime = 0, beatIndex = 0, beatThisFrame = false,
        source = nil, lastMusicTime = nil, sourceSwitches = 0 },
    metronome = { index = 0, nextTime = 0 },

    kinematicSet = false,
    loopRunning = false,
    loading = false,
}

function m.TimerExpired(startedAt, ms)
    return startedAt ~= nil and GetGameTimer() - startedAt > ms
end
