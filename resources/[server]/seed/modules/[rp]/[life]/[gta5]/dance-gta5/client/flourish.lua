--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local FLOURISH_INPUT_HOLD_TIME <const> = 500
local DANCE_FLOURISH_ANIM_CHAIN_TIME_FB <const> = 925
local DANCE_FLOURISH_ANIM_CHAIN_TIME <const> = 750

function m.UnloadFlourishData()
    local f = state.flourish

    if f then
        RemoveAnimDict(f.dicts[m.FlourishDict.FULLBODY])

        if f.prop then
            DeleteObject(f.prop)
        end
    end

    state.flourish = nil
end

function m.HasFlourishLoaded()
    local f = state.flourish
    local loaded = true

    for _, dict in pairs(f.dicts) do
        RequestAnimDict(dict)

        if not HasAnimDictLoaded(dict) then
            loaded = false
        end
    end

    if f.action.prop then
        RequestModel(f.action.prop)

        if not HasModelLoaded(f.action.prop) then
            loaded = false
        end
    end

    return loaded
end

function m.PreloadFlourishAction()
    local action = m.Actions[state.actionIndex]
    local sex = IsPedMale(CPlayer().Ped) and "male" or "female"

    state.flourish = {
        action = action,
        actionIndex = state.actionIndex,
        dicts = {
            [m.FlourishDict.UPPERBODY] = action.upperDict,
            [m.FlourishDict.FULLBODY] = ("anim@mp_player_intcelebration%s@%s"):format(sex, action.full),
        },
        clips = { full = action.fullClip, upperOutro = "exit" },
        dict = m.FlourishDict.FULLBODY,
        exitClip = "full",
        state = 0,
    }

    LocalPlayer.state:set("danceAction", state.actionIndex, true)
    m.HasFlourishLoaded()
end

function m.SetFlourishIsFullbody(fullBody)
    state.flourish.exitClip = fullBody and "full" or "upperOutro"
    state.flourish.dict = fullBody and m.FlourishDict.FULLBODY or m.FlourishDict.UPPERBODY
end

function m.CreateFlourishProp()
    local f = state.flourish
    local model = f.action.prop

    if not model then
        return
    end

    if f.prop then
        SetEntityVisible(f.prop, true, false)

        return
    end

    if not HasModelLoaded(model) then
        return
    end

    local p = CPlayer().Ped
    local coords = GetEntityCoords(p)

    f.prop = CreateObject(model, coords.x, coords.y, coords.z - 1.0, true, false, false)
    AttachEntityToEntity(f.prop, p, GetPedBoneIndex(p, f.action.propBone or rageE.PedBoneTag.PH_R_Hand), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        true, true, false, false, 2, true)
    SetModelAsNoLongerNeeded(model)
end

function m.IsFlourishJustTriggered()
    if state.flourishTriggerFT == 0 then
        if m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_RT) then
            state.flourishTriggerFT = 0.0001
        end
    else
        state.flourishTriggerFT = state.flourishTriggerFT + GetFrameTime()

        if state.flourishTriggerFT >= 0.5 and m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_RT) then
            state.flourishTriggerFT = 0.0

            return true, false, false
        elseif not m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_RT) then
            state.flourishTriggerFT = 0.0

            return true, true, false
        end
    end

    return false, false, state.flourishTriggerFT > 0.0
end

function m.TaskScriptedAnimation()
    local f = state.flourish
    local p = CPlayer().Ped

    if f.exitClip == "full" then
        local dict, clip = f.dicts[m.FlourishDict.FULLBODY], f.clips.full
        local found, enterPhase = GTA5.FindAnimEventPhase(dict, clip, "ENTER")
        local phase = found and enterPhase or 0.0
        local blendIn = phase > 0.0 and rageE.BlendSpeed.INSTANT_BLEND_IN or rageE.BlendSpeed.SLOW_BLEND_IN

        TaskPlayAnim(p, dict, clip, blendIn, rageE.BlendSpeed.REALLY_SLOW_BLEND_OUT, -1, rageE.AF.EXIT_AFTER_INTERRUPTED | rageE.AF.HIDE_WEAPON,
            phase, false, false, false)

        state.flourishStartTime = GetGameTimer()
        state.haveStartedDance = false
        state.stage = m.Stage.FLOURISH
    else
        GTA5.SetTaskMoveNetworkAnimSet(p, f.action.upperClipset, GetHashKey(m.UpperBodyClipsetVariable))

        f.state = 0
        state.stage = m.Stage.MOVE_FLOURISH
    end
end

local function maintainHoldThroughFlourish(inputs)
    if (inputs.beatMatch and not inputs.beatMatchThisFrame) or inputs.holdIntensity then
        m.FlashInput()
    end

    m.SetHoldIcon(inputs.holdIntensity)

    state.usingRhythmButtonAsHold = not inputs.holdIntensity
end

function m.SetNextFlourishAction()
    state.actionIndex = state.actionIndex % #m.Actions + 1
    SetResourceKvp("dance_action", tostring(state.actionIndex))
end

local function shouldFlourishAnimEndNowForBlendOut(dict, clip, timeToEnd)
    local p = CPlayer().Ped

    if not IsEntityPlayingAnim(p, dict, clip, 3) then
        return false
    end

    if GTA5.FindAnimEventPhase(dict, clip, "EXIT") then
        return HasAnimEventFired(p, `EXIT`)
    end

    local phase = GetEntityAnimCurrentTime(p, dict, clip)
    local total = GetEntityAnimTotalTime(p, dict, clip) or 0

    return phase > 0.0 and math.floor(total - total * phase + 0.5) < timeToEnd
end

local function finishFlourish(inputs)
    m.UnloadFlourishData()
    state.stage = m.Stage.DANCING

    if not inputs.holdIntensity then
        m.SetBeatState(m.BeatState.DEFAULT)
    end

    m.SetImmunity(4, not inputs.holdIntensity)
end

function m.MaintainFlourish()
    m.MaintainMinimisingControlsHelp()
    m.PlayerInputStopDancing(false)

    local inputs = m.GetRhythmInput()

    maintainHoldThroughFlourish(inputs)

    local f = state.flourish
    local dict = f.dicts[f.dict]
    local endFlourish = false

    if shouldFlourishAnimEndNowForBlendOut(dict, f.clips.full, DANCE_FLOURISH_ANIM_CHAIN_TIME_FB)
        or shouldFlourishAnimEndNowForBlendOut(dict, f.clips.upperOutro, DANCE_FLOURISH_ANIM_CHAIN_TIME) then
        if f.prop then
            SetEntityVisible(f.prop, false, false)
        end

        endFlourish = true
    end

    local p = CPlayer().Ped
    local sequence = GetScriptTaskStatus(p, `SCRIPT_TASK_PERFORM_SEQUENCE`)
    local anim = GetScriptTaskStatus(p, `SCRIPT_TASK_PLAY_ANIM`)

    if endFlourish or ((sequence ~= rageE.ScriptTaskStatus.WAITING_TO_START_TASK and sequence ~= rageE.ScriptTaskStatus.PERFORMING_TASK and anim ~= rageE.ScriptTaskStatus.WAITING_TO_START_TASK and anim ~= rageE.ScriptTaskStatus.PERFORMING_TASK)
        and not IsEntityPlayingAnim(p, dict, f.clips.full, 3) and m.TimerExpired(state.flourishStartTime, 1000)) then
        finishFlourish(inputs)
    end

    m.MaintainMinimalDanceUi()
end

function m.MaintainMoveFlourish()
    local p = CPlayer().Ped

    if not IsTaskMoveNetworkActive(p) then
        m.UnloadFlourishData()
        state.stage = m.Stage.DANCING

        return
    end

    local inputs = m.GetRhythmInput()

    maintainHoldThroughFlourish(inputs)

    m.ManageSpeedSignal()
    m.SendDanceSignals()

    local f = state.flourish

    if f.state == 0 then
        SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", true)
        f.state = 1
    elseif f.state == 1 then
        SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", true)

        if GetTaskMoveNetworkEvent(p, "UpperbodyClipEnded") then
            state.upperToFullFlourishInput = nil
            f.state = 2
        end
    elseif f.state == 2 then
        if m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_RT) then
            if state.upperToFullFlourishInput then
                SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", false)
                f.state = 3
            else
                SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", true)
            end
        elseif state.upperToFullFlourishInput then
            if m.TimerExpired(state.upperToFullFlourishInput, FLOURISH_INPUT_HOLD_TIME) then
                SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", false)
                state.upperToFullFlourishInput = nil
                f.state = 3
            end
        else
            state.upperToFullFlourishInput = GetGameTimer()
        end
    elseif f.state == 3 then
        SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", false)

        if GetTaskMoveNetworkEvent(p, "UpperbodyClipEnded") then
            f.state = 0

            if state.upperToFullFlourishInput then
                m.SetFlourishIsFullbody(true)
                m.TaskScriptedAnimation()
            else
                m.UnloadFlourishData()
                state.stage = m.Stage.DANCING

                if not inputs.holdIntensity then
                    m.SetBeatState(m.BeatState.DEFAULT)
                end

                m.SetImmunity(4, not inputs.holdIntensity)
            end
        end
    end

    m.MaintainMinimalDanceUi()
end
