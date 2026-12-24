--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local PLAYER_CONTROL <const> = 0
local MOVE_NETWORK <const> = "Dance_Mini_Game"
local CLIPSET_VARIABLE <const> = "DANCE_VARIABLE_CLIPSET"
local MOVE_USE_KINEMATIC_PHYSICS <const> = 4
local MOVE_SECONDARY <const> = 8
local MOVE_NETWORK_BLEND <const> = 0.5
local DIRECTION_EASE_OUT_START <const> = 0.3
local DIRECTION_EASE_OUT_MODIFIER <const> = 0.5
local DIRECTION_GAIN_PER_SEC <const> = 2.0
local DANCE_BPM_REDUCTION <const> = 0.25
local BEAT_SYNC_FORGIVENESS_SEC <const> = 0.0001
local ROTATION_SPEED <const> = 75.0
local HISTORY_COUNT <const> = 75
local HISTORY_SPAM_TIME_MS <const> = 300
local HISTORY_SPAM_SPEED <const> = 0.75

local function loopIndex(i, forwards)
    if forwards then
        return i % HISTORY_COUNT + 1
    end

    return (i - 2) % HISTORY_COUNT + 1
end

function m.HistoryReset()
    local h = state.history

    for i = 1, HISTORY_COUNT do
        h.inputs[i] = { x = 0.5, y = 0.5 }
        h.delays[i] = 0
    end

    h.read = HISTORY_COUNT
    h.write = 1
    h.lastWrite = GetGameTimer()
end

local function historyWrite(x, y)
    local h = state.history

    h.inputs[h.write] = { x = x, y = y }
    h.delays[h.write] = GetGameTimer() - h.lastWrite
    h.write = loopIndex(h.write, true)
    h.lastWrite = GetGameTimer()
end

local function historyIsPlayerSpamming()
    local h = state.history
    local totalDistance, totalTimeMs, count = 0.0, 0, 0
    local i = loopIndex(h.write, false)
    local prev = h.inputs[i]

    while count < HISTORY_COUNT and totalTimeMs < HISTORY_SPAM_TIME_MS do
        local input = h.inputs[i]

        totalDistance = totalDistance + math.sqrt((input.x - prev.x) ^ 2 + (input.y - prev.y) ^ 2)
        totalTimeMs = totalTimeMs + h.delays[i]
        i = loopIndex(i, false)
        prev = input
        count = count + 1
    end

    if totalTimeMs <= 0 then
        return false
    end

    return totalDistance / (totalTimeMs / 1000.0) > HISTORY_SPAM_SPEED
end

local function mapCircleToSquare(u, v)
    local factor = 1 + math.abs(math.sin(math.atan(v, u) * 2) * 0.41214)

    return Utils.Math.LimitWithinRange(u * factor, -1, 1), Utils.Math.LimitWithinRange(v * factor, -1, 1)
end

function m.ManageDirectionSignal()
    local x = m.MoveNormal(rageE.Controls.INPUT_MOVE_LR)
    local y = m.MoveNormal(rageE.Controls.INPUT_MOVE_UD)

    if not IsUsingKeyboard(PLAYER_CONTROL) then
        x, y = mapCircleToSquare(x, y)
    end

    x, y = (x + 1) / 2, (y + 1) / 2

    local h = state.history

    if GetGameTimer() - h.lastWrite > 60 then
        historyWrite(x, y)
    end

    local oneBehindWrite = loopIndex(h.write, false)

    if not historyIsPlayerSpamming() then
        h.read = oneBehindWrite
    end

    local input = h.inputs[h.read]
    local signal = state.direction
    local dx, dy = input.x - signal.x, input.y - signal.y
    local dist2 = dx * dx + dy * dy

    while dist2 <= 0.0001 and h.read ~= oneBehindWrite do
        h.read = loopIndex(h.read, true)
        input = h.inputs[h.read]
        dx, dy = input.x - signal.x, input.y - signal.y
        dist2 = dx * dx + dy * dy
    end

    if dist2 <= 0.0001 then
        return
    end

    local speed = DIRECTION_GAIN_PER_SEC * GetFrameTime()
    local length = math.sqrt(dist2)
    local changeX, changeY = dx / length * speed, dy / length * speed

    if length < DIRECTION_EASE_OUT_START then
        local modifier = DIRECTION_EASE_OUT_MODIFIER * Utils.Math.LimitWithinRange(length / DIRECTION_EASE_OUT_START, 0.2, 1)

        changeX, changeY = changeX * modifier, changeY * modifier
    end

    local minX, maxX = input.x > signal.x and 0 or input.x, input.x > signal.x and input.x or 1
    local minY, maxY = input.y > signal.y and 0 or input.y, input.y > signal.y and input.y or 1

    signal.x = Utils.Math.LimitWithinRange(signal.x + changeX, minX, maxX)
    signal.y = Utils.Math.LimitWithinRange(signal.y + changeY, minY, maxY)
end

function m.GetDominantClipIndex()
    local intensity = state.currentIntensity > 0.75 and 0 or (state.currentIntensity > 0.25 and 1 or 2)
    local horizontal = state.direction.x < 0.25 and 1 or (state.direction.x > 0.75 and 2 or 0)
    local vertical = state.direction.y > 0.75 and 1 or (state.direction.y < 0.25 and 2 or 0)

    return vertical + 3 * (horizontal + 3 * intensity) + 1
end

function m.ManageSpeedSignal()
    local d = state.clipData.clips[m.GetDominantClipIndex()]

    if not d then
        return
    end

    local nextBeatPhase = d.firstBeatPhase

    while nextBeatPhase < state.phaseSignal and nextBeatPhase <= 1 and d.beatPhaseDiff > 0 do
        nextBeatPhase = nextBeatPhase + d.beatPhaseDiff
    end

    if nextBeatPhase > 1.0 then
        nextBeatPhase = 1 - state.phaseSignal + d.firstBeatPhase
    end

    local timeToNextAnimBeat = (nextBeatPhase - state.phaseSignal) * state.clipData.length / state.speedSignal
    local secondsToNextBeat = state.audio.secondsToNextBeat

    if secondsToNextBeat > 0 and d.bps > 0 and math.abs(timeToNextAnimBeat - secondsToNextBeat) > BEAT_SYNC_FORGIVENESS_SEC then
        local audioBps = state.audio.bpm / 60

        if state.audio.bpm > m.MaxBpm then
            audioBps = (state.audio.bpm * (1.0 - DANCE_BPM_REDUCTION)) / 60
        end

        local distance = secondsToNextBeat * audioBps
        local targetAnimSpeed = distance / secondsToNextBeat

        state.speedSignal = Utils.Math.LimitWithinRange(targetAnimSpeed / d.bps, m.MinSpeedMultiplier, m.MaxSpeedMultiplier)
    end
end

function m.SendDanceSignals()
    local p = CPlayer().Ped

    SetTaskMoveNetworkSignalFloat(p, "INTENSITY", Utils.Math.LimitWithinRange(state.currentIntensity, 0.0, state.intensityMax) + 0.0)
    GTA5.SetTaskMoveNetworkSignalLocalFloat(p, "SPEED", state.speedSignal)
    SetTaskMoveNetworkSignalFloat(p, "DIRECTION", state.direction.x + 0.0)
    SetTaskMoveNetworkSignalFloat(p, "DIRECTION_UP_DOWN", state.direction.y + 0.0)

    state.phaseSignal = GetTaskMoveNetworkSignalFloat(p, "PHASE_OUT")
end

function m.InitialiseSignalsForDancing(x, y, intensity)
    state.direction.x, state.direction.y = x, y
    state.currentIntensity, state.trueIntensity = intensity, intensity
    state.applyBoostMultiplier = false
end

local function computeRotationSpeed()
    local timeSinceLastBeat = (GetGameTimer() - state.audio.prevBeatTime) / 1000.0
    local maxTime = timeSinceLastBeat + state.audio.secondsToNextBeat
    local currentTime = maxTime - state.audio.secondsToNextBeat
    local normalisedTime = maxTime > 0 and 360 * currentTime / maxTime or 0
    local mul = (math.cos(math.rad(normalisedTime)) + 1) / 2

    return GetFrameTime() * ROTATION_SPEED * mul
end

function m.RotatePlayer(left, right)
    local rot

    if left then
        rot = computeRotationSpeed()
    elseif right then
        rot = -computeRotationSpeed()
    else
        return
    end

    local p = CPlayer().Ped

    SetEntityHeading(p, GetEntityHeading(p) + rot)
end

local function buildInitParams(clipset)
    return DataView.ArrayBuffer(8 * 16)
        :SetInt32(0 * 8, GetHashKey(clipset))
        :SetInt32(1 * 8, GetHashKey(CLIPSET_VARIABLE))
end

function m.StartMoveNetwork()
    GTA5.TaskMoveNetworkByNameWithInitParams(CPlayer().Ped, MOVE_NETWORK,
        buildInitParams(m.Styles[state.danceStyle].clipset):Buffer(), MOVE_NETWORK_BLEND, false, nil,
        MOVE_USE_KINEMATIC_PHYSICS | MOVE_SECONDARY)
    state.waitForIntro = true
end

function m.MoveNetworkTaskRunning()
    local status = GetScriptTaskStatus(CPlayer().Ped, `SCRIPT_TASK_MOVE_NETWORK`)

    return status == rageE.ScriptTaskStatus.WAITING_TO_START_TASK or status == rageE.ScriptTaskStatus.PERFORMING_TASK
end
