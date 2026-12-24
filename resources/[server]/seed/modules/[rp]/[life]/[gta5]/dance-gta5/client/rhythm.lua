--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local INTENSITY_EASE_OUT_START <const> = 0.150
local INTENSITY_EASE_OUT_MODIFIER <const> = 0.6
local INTENSITY_GAIN_PER_SEC <const> = 0.90
local INTENSITY_GAIN_BOOST_MULTIPLIER <const> = 2.20
local INTENSITY_DECAY_PER_SEC <const> = 0.65
local SCRIPT_INTENSITY_BUFFER <const> = 0.0
local LEVEL_2_BEATS_HIT <const> = 8
local LEVEL_3_BEATS_HIT <const> = 8
local LEVEL_4_BEATS_HIT <const> = 8
local LEVEL_2_BEATS_MISS <const> = 16
local LEVEL_3_BEATS_MISS <const> = 16
local LEVEL_4_BEATS_MISS <const> = 16
local LEVEL_2_BEATS_FAIL <const> = 8
local LEVEL_3_BEATS_FAIL <const> = 8
local LEVEL_4_BEATS_FAIL <const> = 8
local LEVEL_1_MIN <const> = 0.00
local LEVEL_2_MIN <const> = 0.00
local LEVEL_3_MIN <const> = 0.25
local LEVEL_4_MIN <const> = 0.75
local BEAT_MATCH_WINDOW <const> = 0.5
local BEAT_HALF_MIN_ABS_WINDOW_MS <const> = 0.0
local BEAT_HALF_MAX_ABS_WINDOW_MS <const> = 10000.0
local RESULT_NONE <const> = 0
local RESULT_FAIL <const> = 2
local RESULT_HIT <const> = 3
local RESULT_MISS <const> = 1

function m.GetMinIntensityForLevel(level)
    return ({ [m.Level.ONE] = LEVEL_1_MIN, [m.Level.TWO] = LEVEL_2_MIN, [m.Level.THREE] = LEVEL_3_MIN, [m.Level.FOUR] = LEVEL_4_MIN })[level]
end

function m.GetMaxIntensityForLevel(level)
    return ({ [m.Level.ONE] = LEVEL_2_MIN, [m.Level.TWO] = LEVEL_3_MIN, [m.Level.THREE] = LEVEL_4_MIN, [m.Level.FOUR] = 1.0 })[level]
end

local function getIntensityPerHit(level)
    if level == m.Level.ONE or level == m.Level.TWO then
        return (1.0 / LEVEL_2_BEATS_HIT) * (LEVEL_3_MIN - 0.0)
    elseif level == m.Level.THREE then
        return (1.0 / LEVEL_3_BEATS_HIT) * (LEVEL_4_MIN - LEVEL_3_MIN)
    end

    return (1.0 / LEVEL_4_BEATS_HIT) * (1.0 - LEVEL_4_MIN)
end

local function getIntensityPerMiss(level)
    if level == m.Level.ONE or level == m.Level.TWO then
        return (-1.0 / LEVEL_2_BEATS_MISS) * (LEVEL_3_MIN - 0.0)
    elseif level == m.Level.THREE then
        return (-1.0 / LEVEL_3_BEATS_MISS) * (LEVEL_4_MIN - LEVEL_3_MIN)
    end

    return (-1.0 / LEVEL_4_BEATS_MISS) * (1.0 - LEVEL_4_MIN)
end

local function getIntensityPerFail(level)
    if level == m.Level.ONE or level == m.Level.TWO then
        return (-1.0 / LEVEL_2_BEATS_FAIL) * (LEVEL_3_MIN - 0.0)
    elseif level == m.Level.THREE then
        return (-1.0 / LEVEL_3_BEATS_FAIL) * (LEVEL_4_MIN - LEVEL_3_MIN)
    end

    return (-1.0 / LEVEL_4_BEATS_FAIL) * (1.0 - LEVEL_4_MIN)
end

function m.ConvertIntensitySignalToLevel(signal, minInclusive)
    if minInclusive then
        if signal >= LEVEL_4_MIN then
            return m.Level.FOUR
        elseif signal >= LEVEL_3_MIN then
            return m.Level.THREE
        elseif signal > LEVEL_2_MIN then
            return m.Level.TWO
        end

        return m.Level.ONE
    end

    if signal > LEVEL_4_MIN then
        return m.Level.FOUR
    elseif signal > LEVEL_3_MIN then
        return m.Level.THREE
    elseif signal > LEVEL_2_MIN then
        return m.Level.TWO
    end

    return m.Level.ONE
end

local function getIntensityChange(level, current, hold, hit, fail, miss)
    if hit then
        local change = getIntensityPerHit(level)

        if hold then
            local max = m.GetMaxIntensityForLevel(level)

            if current + change > max then
                change = max - current
            end
        end

        return change
    elseif fail then
        return getIntensityPerFail(level)
    elseif miss then
        return hold and getIntensityPerMiss(level) / 2.0 or getIntensityPerMiss(level)
    end

    return 0.0
end

function m.GetRhythmInput()
    return {
        holdIntensity = m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_LT),
        holdIntensityReleaseThisFrame = m.ScriptJustReleased(rageE.Controls.INPUT_SCRIPT_LT),
        holdIntensityThisFrame = m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_LT),
        beatMatchThisFrame = m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_RDOWN),
        beatMatchReleasedThisFrame = m.ScriptJustReleased(rageE.Controls.INPUT_SCRIPT_RDOWN),
        beatMatch = m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_RDOWN),
        boostInputThisFrame = m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_RLEFT),
        dropInputThisFrame = m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_RUP),
    }
end

local function computeBeatMatchForgiveness(bpm)
    local timeBetweenBeatsMs = (1 / (bpm / 60)) * 1000

    return math.floor(Utils.Math.LimitWithinRange(BEAT_MATCH_WINDOW * timeBetweenBeatsMs, BEAT_HALF_MIN_ABS_WINDOW_MS, BEAT_HALF_MAX_ABS_WINDOW_MS) + 0.5)
end

function m.IsImmunityActive()
    return state.immunityLastBeat - state.audio.totalBeatCount >= 0
end

function m.SetImmunity(beatCount, flashIcon)
    state.immunityLastBeat = state.audio.totalBeatCount + beatCount
    state.pulseIconOnImmunity = flashIcon or false
end

function m.StopImmunity()
    state.immunityLastBeat = 0
end

local function isBoostComplete()
    return state.currentIntensity > (state.intensityMax + SCRIPT_INTENSITY_BUFFER - 0.01)
end

function m.SetBeatState(beatState)
    state.beatState = beatState
end

local function getInputResult(inputs)
    local result = RESULT_NONE
    local forgiveness = computeBeatMatchForgiveness(state.audio.bpm)

    if inputs.beatMatchThisFrame then
        if not state.acceptedInputForNextBeat or not state.acceptedInputForPrevBeat then
            local timeSinceLastBeatMs = GetGameTimer() - state.audio.prevBeatTime
            local timeBetweenBeatsMs = math.floor((timeSinceLastBeatMs / 1000.0 + state.audio.secondsToNextBeat) * 1000 + 0.5)

            if timeSinceLastBeatMs < forgiveness then
                if state.acceptedInputForPrevBeat then
                    result = RESULT_FAIL
                else
                    state.acceptedInputForPrevBeat = true
                    result = RESULT_HIT
                end
            elseif timeSinceLastBeatMs > timeBetweenBeatsMs - forgiveness then
                if state.acceptedInputForNextBeat then
                    result = RESULT_FAIL
                else
                    state.acceptedInputForNextBeat = true
                    result = RESULT_HIT
                end
            else
                result = RESULT_HIT
            end
        else
            result = RESULT_FAIL
        end
    elseif not state.acceptedInputForPrevBeat and GetGameTimer() - state.audio.prevBeatTime > forgiveness then
        state.acceptedInputForPrevBeat = true

        if not m.IsImmunityActive() then
            result = RESULT_MISS
        end
    end

    return result
end

local function hasTriggeredHold(inputs)
    state.usingRhythmButtonAsHold = inputs.beatMatch and not inputs.holdIntensity and state.audio.beatThisFrame
        and not state.acceptedInputForNextBeat and not state.acceptedInputForPrevBeat

    if inputs.holdIntensity or state.usingRhythmButtonAsHold then
        if not state.usingRhythmButtonAsHold then
            m.SetHoldIcon(true)
        end

        m.StopImmunity()
        state.holdRhythmButtonDisplay = nil
        m.SetBeatState(m.BeatState.HOLD)

        return true
    end

    return false
end

function m.TriggerBoost(level)
    level = math.min(level + 1, m.Level.FOUR)

    local target = m.GetMaxIntensityForLevel(level)

    state.trueIntensity = target
    state.display.meter = m.GetMeterValueForLevel(level, target)
    state.beatCountSinceLastBoost = 0
    state.applyBoostMultiplier = true

    m.SetImmunity(2)
end

local function triggerDrop(level)
    state.applyBoostMultiplier = false

    local target = m.GetMinIntensityForLevel(level)

    state.trueIntensity = target
    state.display.meter = m.GetMeterValueForLevel(level, target)

    m.SetImmunity(2)
end

local function maintainBeatMatchStateDefault(inputs)
    if m.IsImmunityActive() and inputs.beatMatchThisFrame then
        m.StopImmunity()
    end

    local result = getInputResult(inputs)

    if hasTriggeredHold(inputs) then
        return result
    end

    if inputs.boostInputThisFrame and not isBoostComplete() then
        m.StopImmunity()
        m.HudPlayerBeat(true)
        m.TriggerBoost(m.Level.FOUR)

        return result
    end

    if inputs.dropInputThisFrame then
        triggerDrop(m.Level.ONE)
    end

    return result
end

local function maintainHoldModeSwitch(inputs)
    if state.usingRhythmButtonAsHold then
        if inputs.holdIntensity then
            state.usingRhythmButtonAsHold = false
            m.SetHoldIcon(true)
        end
    elseif inputs.beatMatch and not inputs.holdIntensity then
        state.usingRhythmButtonAsHold = true
        m.SetHoldIcon(false)
    end
end

local function maintainBeatMatchStateHold(inputs)
    if inputs.boostInputThisFrame and not isBoostComplete() then
        m.HudPlayerBeat(true)
        m.TriggerBoost(state.display.intensity)
    end

    if inputs.dropInputThisFrame then
        triggerDrop(state.display.intensity)
    end

    maintainHoldModeSwitch(inputs)

    local result = getInputResult(inputs)

    if state.usingRhythmButtonAsHold then
        if inputs.beatMatchReleasedThisFrame then
            m.SetBeatState(m.BeatState.DEFAULT)
        end

        return result
    end

    if result == RESULT_HIT or result == RESULT_FAIL then
        state.holdRhythmButtonDisplay = GetGameTimer()
    end

    if state.holdRhythmButtonDisplay and not m.TimerExpired(state.holdRhythmButtonDisplay, 200) then
        m.SetHoldIcon(false)
    else
        m.SetHoldIcon(true)
        state.holdRhythmButtonDisplay = nil
    end

    if inputs.holdIntensityReleaseThisFrame then
        m.SetHoldIcon(false)
        m.SetBeatState(m.BeatState.DEFAULT)
    end

    return result
end

local function updateBeatMatchStats(miss, fail, hit, pause)
    if pause then
        return
    elseif hit then
        state.stats.consecutiveHits = state.stats.consecutiveHits + 1
        state.stats.consecutiveMissFails = 0
    elseif miss or fail then
        state.stats.consecutiveMissFails = state.stats.consecutiveMissFails + 1
        state.stats.consecutiveHits = 0
    end
end

local function finalUpdateIntensity()
    local trueDiffCur = state.trueIntensity - state.currentIntensity
    local dt = GetFrameTime()

    if trueDiffCur > 0 then
        local speed = INTENSITY_GAIN_PER_SEC * dt

        if state.applyBoostMultiplier then
            speed = speed * INTENSITY_GAIN_BOOST_MULTIPLIER
        end

        if trueDiffCur <= INTENSITY_EASE_OUT_START then
            speed = speed * Utils.Math.LimitWithinRange((trueDiffCur / INTENSITY_EASE_OUT_START) * INTENSITY_EASE_OUT_MODIFIER, 0.1 * speed, 1)
        end

        state.currentIntensity = Utils.Math.LimitWithinRange(state.currentIntensity + speed, 0, state.trueIntensity)

        if state.applyBoostMultiplier and state.trueIntensity - state.currentIntensity <= 0.001 then
            state.applyBoostMultiplier = false
        end
    else
        state.applyBoostMultiplier = false

        local speed = -INTENSITY_DECAY_PER_SEC * dt
        local curDiffTrue = state.currentIntensity - state.trueIntensity

        if curDiffTrue <= INTENSITY_EASE_OUT_START then
            speed = speed * Utils.Math.LimitWithinRange((curDiffTrue / INTENSITY_EASE_OUT_START) * INTENSITY_EASE_OUT_MODIFIER, 0.1 * speed, 1)
        end

        state.currentIntensity = Utils.Math.LimitWithinRange(state.currentIntensity + speed, state.trueIntensity, 1.0 + SCRIPT_INTENSITY_BUFFER)
    end
end

local function onBeatThisFrame()
    state.acceptedInputForPrevBeat = state.acceptedInputForNextBeat
    state.acceptedInputForNextBeat = false
    state.beatCountSinceLastBoost = state.beatCountSinceLastBoost + 1

    m.HudMusicBeat()

    if m.IsImmunityActive() and state.pulseIconOnImmunity then
        m.HudPulseIcon()
    end
end

function m.ManageIntensityRhythm()
    local inputs = m.GetRhythmInput()

    if inputs.beatMatch or inputs.holdIntensity then
        m.FlashInput()
    end

    state.intensityMax = m.GetMaxIntensityForLevel(m.Level.FOUR)

    if state.audio.beatThisFrame then
        onBeatThisFrame()
    end

    local result

    if state.beatState == m.BeatState.DEFAULT then
        result = maintainBeatMatchStateDefault(inputs)
    else
        result = maintainBeatMatchStateHold(inputs)
    end

    if result == RESULT_HIT then
        m.HudPlayerBeat(true)
    elseif result == RESULT_FAIL then
        m.HudPlayerBeat(false)
    end

    local pauseCombo = (state.beatState == m.BeatState.HOLD and state.usingRhythmButtonAsHold) or m.IsImmunityActive()

    updateBeatMatchStats(result == RESULT_MISS, result == RESULT_FAIL, result == RESULT_HIT, pauseCombo)

    local minInclusive = not (state.beatState == m.BeatState.HOLD or result == RESULT_FAIL or result == RESULT_MISS)
    local level = m.ConvertIntensitySignalToLevel(state.trueIntensity, minInclusive)
    local change = getIntensityChange(level, state.trueIntensity, state.beatState == m.BeatState.HOLD,
        result == RESULT_HIT, result == RESULT_FAIL, result == RESULT_MISS)

    state.trueIntensity = Utils.Math.LimitWithinRange(state.trueIntensity + change, 0, state.intensityMax + SCRIPT_INTENSITY_BUFFER)

    if result == RESULT_FAIL or result == RESULT_MISS then
        state.allowRedMeter = true
    elseif result == RESULT_HIT then
        state.allowRedMeter = false
    end

    finalUpdateIntensity()

    if result == RESULT_HIT then
        m.LightsStartChange(m.LightColour.HIT)
    elseif result == RESULT_FAIL then
        m.LightsStartChange(m.LightColour.FAIL)
    end

    if state.audio.beatThisFrame then
        if not state.acceptedInputForPrevBeat then
            m.LightsMusicBeat()
        elseif inputs.boostInputThisFrame then
            m.LightsStartChange(m.LightColour.HIT)
        end
    end
end
