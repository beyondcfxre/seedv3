--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State
local pauseMenu = Modules.Get("pausemenu")

local inventory = Modules.Get("inventory")

local PLAYER_CONTROL <const> = 0
local COMBAT_AND_VEHICLE_CONTROLS <const> = {
    rageE.Controls.INPUT_SELECT_WEAPON,
    rageE.Controls.INPUT_SELECT_WEAPON_UNARMED,
    rageE.Controls.INPUT_SELECT_WEAPON_HANDGUN,
    rageE.Controls.INPUT_SELECT_WEAPON_SHOTGUN,
    rageE.Controls.INPUT_SELECT_WEAPON_SMG,
    rageE.Controls.INPUT_SELECT_WEAPON_AUTO_RIFLE,
    rageE.Controls.INPUT_SELECT_WEAPON_SNIPER,
    rageE.Controls.INPUT_SELECT_WEAPON_HEAVY,
    rageE.Controls.INPUT_SELECT_WEAPON_SPECIAL,
    rageE.Controls.INPUT_SELECT_WEAPON_MELEE,
    rageE.Controls.INPUT_AIM,
    rageE.Controls.INPUT_DUCK,
    rageE.Controls.INPUT_WEAPON_SPECIAL,
    rageE.Controls.INPUT_WEAPON_SPECIAL_TWO,
    rageE.Controls.INPUT_DETONATE,
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK1,
    rageE.Controls.INPUT_MELEE_ATTACK2,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_MELEE_BLOCK,
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_ATTACK2,
    rageE.Controls.INPUT_COVER,
    rageE.Controls.INPUT_VEH_GUN_LEFT,
    rageE.Controls.INPUT_VEH_GUN_RIGHT,
    rageE.Controls.INPUT_VEH_GUN_UP,
    rageE.Controls.INPUT_VEH_GUN_DOWN,
    rageE.Controls.INPUT_VEH_ATTACK,
    rageE.Controls.INPUT_VEH_ATTACK2,
    rageE.Controls.INPUT_VEH_FLY_ATTACK,
    rageE.Controls.INPUT_VEH_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_VEH_SELECT_PREV_WEAPON,
    rageE.Controls.INPUT_VEH_JUMP,
    rageE.Controls.INPUT_VEH_ROCKET_BOOST,
    rageE.Controls.INPUT_VEH_BIKE_WINGS,
    rageE.Controls.INPUT_VEH_AIM,
    rageE.Controls.INPUT_VEH_MELEE_HOLD,
    rageE.Controls.INPUT_VEH_MELEE_LEFT,
    rageE.Controls.INPUT_VEH_MELEE_RIGHT,
    rageE.Controls.INPUT_VEH_PASSENGER_AIM,
    rageE.Controls.INPUT_VEH_PASSENGER_ATTACK,
    rageE.Controls.INPUT_VEH_ROOF,
}

local CAM_VIEW_MODE_FIRST_PERSON <const> = 4
local CAM_VIEW_MODE_THIRD_PERSON_FAR <const> = 2
local CAM_VIEW_MODE_THIRD_PERSON_MEDIUM <const> = 1
local DANCE_CAMERA_INTERPOLATION <const> = 1000
local FIRST_PERSON_PITCH_MIN <const> = -39.0
local FIRST_PERSON_PITCH_MAX <const> = 65.0
local FIRST_PERSON_HEADING_MIN <const> = -65.0
local FIRST_PERSON_HEADING_MAX <const> = 65.0
local SHAKE_AMP_MIN <const> = 0.3
local SHAKE_AMP_MAX <const> = 1.0

local function shouldPreventPlayerStartingDance()
    local p = CPlayer().Ped
    local playerId = CPlayer().ID

    return IsEntityDead(p) or IsPedInAnyVehicle(p, true) or IsEntityInWater(p) or IsPedSwimming(p) or IsEntityInAir(p)
        or IsEntityOnFire(p) or IsCutsceneActive() or not IsPlayerControlOn(playerId) or IsPauseMenuActive()
end

local function triggerDancingIntro()
    state.showMinimisedHelp = not state.showControls
    state.beatCountSinceLastBoost = 100

    m.InitialiseSignalsForDancing(state.xSignalVelocity, state.ySignalVelocity, state.intensityMax)
    ShakeGameplayCam("CLUB_DANCE_SHAKE", SHAKE_AMP_MIN)
    m.SetBeatState(m.BeatState.DEFAULT)
    m.ShowHud()
    LocalPlayer.state:set("dancing", true, true)

    state.stage = m.Stage.INTRO
end

local function maintainDancingIntro()
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_MOVE_LR, true)
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_MOVE_UD, true)

    local p = CPlayer().Ped
    local velocity = GetEntityVelocity(p)

    if IsPedStill(p) and #velocity ^ 2 <= 0.1 then
        state.stats = { consecutiveHits = 0, consecutiveMissFails = 0 }
        m.HistoryReset()
        state.stage = m.Stage.DANCING
    end
end

local function shouldStopDancing()
    if not state.haveStartedDance then
        return false
    end

    if m.PlayerInputStopDancing(false) then
        return true
    end

    local p = CPlayer().Ped

    return IsEntityInWater(p) or IsPedSwimming(p) or IsEntityInAir(p) or IsEntityOnFire(p) or IsEntityDead(p)
end

local function changeDanceStyle(newStyle)
    state.danceStyle = newStyle
    SetResourceKvp("dance_style", tostring(newStyle))
    m.ProcessAnimationClips()

    m.InitialiseSignalsForDancing(state.xSignalVelocity, state.ySignalVelocity, state.intensityMax)
    m.SetBeatState(m.BeatState.DEFAULT)
    m.SetHoldIcon(false)
    m.StopImmunity()
    m.ResetHud()

    state.haveStartedDance = false
    state.startMoveNetwork = true
end

local function maintainDancing()
    local p = CPlayer().Ped

    if not m.HudLoaded() then
        return
    end

    if shouldStopDancing() then
        state.stopDancingTime = GetGameTimer()

        if not IsEntityDead(p) then
            ClearPedTasks(p)
        end

        state.stage = m.Stage.STOP

        return
    end

    m.MaintainMinimisingControlsHelp()

    if not m.MoveNetworkTaskRunning() or state.startMoveNetwork then
        m.StartMoveNetwork()

        state.startMoveNetwork = false
        state.shouldMoveToDance = false
        state.haveStartedDance = false

        m.MaintainMinimalDanceUi()

        return
    end

    if not IsTaskMoveNetworkActive(p) then
        return
    end

    if (not state.waitForIntro or GetTaskMoveNetworkEvent(p, "IntroFinished")) and not state.haveStartedDance then
        state.waitForIntro = false
        state.shouldMoveToDance = true
    end

    if state.shouldMoveToDance and IsTaskMoveNetworkReadyForTransition(p) and RequestTaskMoveNetworkStateTransition(p, "DANCE") then
        state.shouldMoveToDance = false
        state.haveStartedDance = true
        state.danceStartTime = GetGameTimer()
    end

    if not state.haveStartedDance then
        m.MaintainMinimalDanceUi()

        return
    end

    local exitForFlourish = false

    if state.loadingFlourish then
        if m.HasFlourishLoaded() then
            state.loadingFlourish = false

            m.CreateFlourishProp()
            m.TaskScriptedAnimation()
            m.TriggerBoost(state.display.intensity)
        end

        exitForFlourish = true
    else
        local triggered, fullBody, waitingForDoubleTap = m.IsFlourishJustTriggered()

        if triggered then
            state.loadingFlourish = true

            if not state.flourish then
                m.PreloadFlourishAction()
            end

            if GetCamViewModeForContext(0) == CAM_VIEW_MODE_FIRST_PERSON then
                fullBody = false
            end

            m.SetFlourishIsFullbody(fullBody)
            exitForFlourish = true
        elseif waitingForDoubleTap then
            if not state.flourish then
                m.PreloadFlourishAction()
            end

            exitForFlourish = true
        end
    end

    if exitForFlourish then
        local inputs = m.GetRhythmInput()

        if inputs.beatMatch or inputs.holdIntensity then
            m.FlashInput()
        end

        m.MaintainMinimalDanceUi()

        return
    end

    if m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_PAD_DOWN) then
        m.SetNextFlourishAction()
    end

    if m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_PAD_UP) then
        changeDanceStyle(state.danceStyle % #m.Styles + 1)

        return
    end

    m.RotatePlayer(m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_LB), m.ScriptPressed(rageE.Controls.INPUT_SCRIPT_RB))
    m.ManageDirectionSignal()
    m.ManageIntensityRhythm()
    m.ManageSpeedSignal()

    SetGameplayCamShakeAmplitude(Utils.Math.Lerp(SHAKE_AMP_MIN, SHAKE_AMP_MAX, state.currentIntensity))

    m.SendDanceSignals()
    SetTaskMoveNetworkSignalBool(p, "UpperBodyOnOff", false)
    GTA5.SetTaskMoveNetworkSignalFloatLerpRate(p, "INTENSITY", 0.5)
    GTA5.SetTaskMoveNetworkSignalFloatLerpRate(p, "DIRECTION", 0.5)
    GTA5.SetTaskMoveNetworkSignalFloatLerpRate(p, "DIRECTION_UP_DOWN", 0.5)

    if GetGameTimer() - state.danceStartTime < 500 then
        SetPedCapsule(p, 0.5)
    end

    m.UpdateHud()
end

local function finishStopDancing()
    local p = CPlayer().Ped

    ClearPedTasks(p)
    m.HideHud()
    StopGameplayCamShaking(false)

    if GetCamViewModeForContext(0) == CAM_VIEW_MODE_THIRD_PERSON_FAR then
        SetCamViewModeForContext(0, CAM_VIEW_MODE_THIRD_PERSON_MEDIUM)
    end

    ClearFacialIdleAnimOverride(p)
    m.ReleaseHelp()

    state.startMoveNetwork = false
    state.haveStartedDance = false
    state.stage = m.Stage.IDLE
end

local function maintainStopDancing()
    local stickX = m.MoveNormal(rageE.Controls.INPUT_MOVE_LR)
    local stickY = m.MoveNormal(rageE.Controls.INPUT_MOVE_UD)
    local breakout = GetGameTimer() - state.stopDancingTime > m.BreakoutTime and stickX * stickX + stickY * stickY > 0.3
    local p = CPlayer().Ped

    if breakout or not IsTaskMoveNetworkActive(p) or GetTaskMoveNetworkEvent(p, "OutroFinished") then
        finishStopDancing()
    end
end

local function blockCombatAndVehicleControls()
    for _, control in ipairs(COMBAT_AND_VEHICLE_CONTROLS) do
        DisableControlAction(PLAYER_CONTROL, control, true)
    end
end

local function suppressHud()
    InvalidateIdleCam()
    HudForceWeaponWheel(false)
    DisplayAmmoThisFrame(false)
    HideHudComponentThisFrame(19)
    HideHudComponentThisFrame(2)

    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_SELECT_WEAPON, true)
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_MULTIPLAYER_INFO, true)
    GAME.DisableAddonControlAction("open_inventory")
    GAME.DisableAddonControlAction("quick_wheel")
    pauseMenu.CaptureEscape()
end

local function maintainWhileDancing()
    local p = CPlayer().Ped

    if state.stage == m.Stage.FLOURISH or not state.haveStartedDance then
        DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_MOVE_LR, true)
        DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_MOVE_UD, true)
    end

    blockCombatAndVehicleControls()
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_SPECIAL_ABILITY, true)
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_SPECIAL_ABILITY_SECONDARY, true)
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_CONTEXT_SECONDARY, true)

    suppressHud()
    SetFollowPedCamThisUpdate("NIGHTCLUB_FOLLOW_PED_CAMERA", DANCE_CAMERA_INTERPOLATION)

    if GetCamViewModeForContext(0) == CAM_VIEW_MODE_FIRST_PERSON then
        GTA5.SetFirstPersonAimCamRelativeHeadingLimitsThisUpdate(FIRST_PERSON_HEADING_MIN, FIRST_PERSON_HEADING_MAX)
        GTA5.SetFirstPersonAimCamRelativePitchLimitsThisUpdate(FIRST_PERSON_PITCH_MIN, FIRST_PERSON_PITCH_MAX)
    end

    m.MaintainControlLights(false)
    m.DisableManualDancingKeys()

    SetPedResetFlag(p, rageE.PedResetFlags.UseKinematicPhysics, true)

    if not state.kinematicSet then
        state.kinematicSet = true
        SetPedConfigFlag(p, rageE.PedConfigFlags.UseKinematicModeWhenStationary, true)
    end

    m.MaintainFacialAnim(state.display.intensity, m.AudioTag.NULL)
end

local function cleanupAfterDancing()
    local p = CPlayer().Ped

    if state.kinematicSet then
        state.kinematicSet = false
        SetPedConfigFlag(p, rageE.PedConfigFlags.UseKinematicModeWhenStationary, false)
    end

    m.MaintainControlLights(true)
    m.UnloadFlourishData()

    state.loadingFlourish = false
    state.flourishTriggerFT = 0.0

    LocalPlayer.state:set("danceAction", nil, true)
    LocalPlayer.state:set("dancing", nil, true)
end

local STAGE_UPDATES <const> = {
    [m.Stage.INTRO] = maintainDancingIntro,
    [m.Stage.DANCING] = maintainDancing,
    [m.Stage.FLOURISH] = m.MaintainFlourish,
    [m.Stage.MOVE_FLOURISH] = m.MaintainMoveFlourish,
    [m.Stage.STOP] = maintainStopDancing,
}

local function danceLoop()
    state.loopRunning = true

    while state.stage ~= m.Stage.IDLE do
        m.MaintainAudioData()
        STAGE_UPDATES[state.stage]()

        if state.stage ~= m.Stage.IDLE then
            maintainWhileDancing()
        end

        if DEV and state.test then
            state.test.pressed, state.test.released = {}, {}
        end

        Wait(0)
    end

    cleanupAfterDancing()

    state.loopRunning = false
end

function m.StartDancing(style)
    if state.loopRunning or shouldPreventPlayerStartingDance() then
        return false, "cannot start dancing right now (vehicle, water, air, cutscene, no control or pause menu)"
    end

    m.LoadAll()
    m.LoadSettings()

    state.danceStyle = style or state.danceStyle

    m.ProcessAnimationClips()
    inventory.ClearHand()
    triggerDancingIntro()
    m:Thread(danceLoop)

    return true
end

function m.ToggleDancing()
    if state.stage ~= m.Stage.IDLE then
        if state.haveStartedDance and state.stage == m.Stage.DANCING then
            state.stopDancingTime = GetGameTimer()

            ClearPedTasks(CPlayer().Ped)

            state.stage = m.Stage.STOP
        end

        return
    end

    if state.loading then
        return
    end

    state.loading = true

    m:Thread(function()
        local ok, reason = m.StartDancing(nil)

        state.loading = false

        if not ok then
            print("^3[dance] " .. reason .. "^7")
        end
    end)
end

m:OnStop(function()
    if state.stage == m.Stage.IDLE then
        return
    end

    ClearPedTasksImmediately(CPlayer().Ped)
    StopGameplayCamShaking(true)
    ClearFacialIdleAnimOverride(CPlayer().Ped)
    m.HideHud()
    m.ReleaseHelp()

    state.stage = m.Stage.IDLE

    cleanupAfterDancing()
end)
