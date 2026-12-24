--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("crouch-gta5")

local ui = Modules.Get("ui")

local MODE <const> = {
    NONE = 0,
    STEALTH = 1,
    CROUCH = 2,
    PRONE = 3
}

local CROUCH_CLIPSET <const> = "move_ped_crouched"
local CROUCH_STRAFE_CLIPSET <const> = "move_ped_crouched_strafing"

local TRANSITION <const> = {
    LIE_DOWN = { dict = "amb@world_human_sunbathe@male@front@enter", anim = "enter", duration = 3000 },
    LIE_DOWN_FROM_CROUCH = { dict = "amb@world_human_sunbathe@male@front@enter", anim = "enter", duration = 1500, startPhase = 0.3 },
    DIVE = { dict = "explosions", anim = "react_blown_forwards", duration = 1100 },
    PRONE_TO_KNEES = { dict = "get_up@directional@transition@prone_to_knees@crawl", anim = "front", duration = 780 },
    KNEES_TO_STAND = { dict = "get_up@directional@movement@from_knees@standard", anim = "getup_l_0", duration = 1300 }
}

local CRAWL_DICT <const> = "move_crawl"
local CRAWL_FORWARD <const> = "onfront_fwd"
local CRAWL_BACKWARD <const> = "onfront_bwd"
local CRAWL_TURN_SPEED <const> = math.deg(1.0)
local CRAWL_BACKWARD_ANGLE <const> = 112.5
local CAPSULE_TOP <const> = 0.82
local CAPSULE_BOTTOM <const> = -0.75
local CAPSULE_RADIUS <const> = 0.25
local CROUCH_CAPSULE_RADIUS <const> = 0.5
local HEAD_RADIUS <const> = 0.125
local CAPSULE_HALF_HEIGHT <const> = (CAPSULE_TOP - CAPSULE_BOTTOM) / 2.0
local CAPSULE_CENTER <const> = (CAPSULE_TOP + CAPSULE_BOTTOM) / 2.0
local CROUCH_TOP <const> = 0.2
local HEADROOM_TOLERANCE <const> = 0.05

local CRAWL_CAPSULE_RADIUS <const> = CAPSULE_RADIUS * 0.6
local CRAWL_CAPSULE_BOTTOM <const> = CAPSULE_BOTTOM - (CAPSULE_RADIUS - CRAWL_CAPSULE_RADIUS) / 2.0 - CRAWL_CAPSULE_RADIUS

local WHEEL_CONTROLS <const> = {
    rageE.Controls.INPUT_WEAPON_WHEEL_NEXT,
    rageE.Controls.INPUT_WEAPON_WHEEL_PREV,
    rageE.Controls.INPUT_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_SELECT_PREV_WEAPON
}

local HUD_LINGER <const> = 3000

local mode = MODE.NONE
local transitions
local transitionEndAt = 0
local crawlClip
local hudMode
local hudLimit
local hudHideAt = 0
local postureLimit = MODE.PRONE

local function restoreMovementClipset(ped)
    local persistentMovementClipset = CPlayer.Get("PersistentMovementClipset")

    if persistentMovementClipset then
        local freeAnimSet = GAME.RequestAnimSet(persistentMovementClipset)
        SetPedMovementClipset(ped, persistentMovementClipset, 0.5)

        freeAnimSet()
    else
        ResetPedMovementClipset(ped, 0.5)
    end
end

local function playCrawlClip(ped, clip)
    if crawlClip == clip then return end

    crawlClip = clip

    local freeDict = GAME.RequestAnimDict(CRAWL_DICT)
    TaskPlayAnim(ped, CRAWL_DICT, clip, 2.0, 2.0, -1, rageE.AnimationFlags.LOOPING, 0.0, false, false, false)
    freeDict()
end

local function groundPitch(ped)
    local pos = GetEntityCoords(ped)
    local _, hit, _, normal = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(pos.x, pos.y, pos.z, pos.x, pos.y, pos.z - 3.0, rageE.TraceFlags.IntersectWorld, ped, rageE.TraceOptionFlags.OptionDefault))
    if not hit then return 0.0 end

    local forward = GetEntityForwardVector(ped)
    return -math.asin(normal.x * forward.x + normal.y * forward.y)
end

local function orientCapsule(ped, radius, pitch, bottom)
    local pitchCos = math.cos(pitch)

    SetPedCapsule(ped, radius)
    SetPedBoundsOrientation(ped, pitch, 0.0, 0.0, 0.0, bottom + (CAPSULE_HALF_HEIGHT - radius) * math.abs(pitchCos) + radius - CAPSULE_CENTER * pitchCos)
end

local function fitCapsuleToHead(ped, radius, bottom)
    local headTop = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0).z - GetEntityCoords(ped).z + HEAD_RADIUS
    local height = math.min(2.0 * CAPSULE_HALF_HEIGHT, headTop - bottom)
    local pitchCos = math.max(0.0, (height - 2.0 * radius) / (2.0 * (CAPSULE_HALF_HEIGHT - radius)))

    orientCapsule(ped, radius, -math.acos(pitchCos), bottom)
end

local function playNextTransition(ped)
    local transition = table.remove(transitions, 1)

    if transition then
        local freeDict = GAME.RequestAnimDict(transition.dict)
        TaskPlayAnim(ped, transition.dict, transition.anim, 2.0, 2.0, -1, 0, transition.startPhase or 0.0, false, false, false)
        freeDict()

        transitionEndAt = GetGameTimer() + transition.duration
        return
    end

    transitions = nil

    if mode == MODE.PRONE then
        playCrawlClip(ped, CRAWL_FORWARD)
    elseif mode == MODE.NONE then
        SetPedBoundsOrientation(ped, 0.0, 0.0, 0.0, 0.0, 0.0)
    end
end

local function hasHeadroom(ped, top)
    local pos = GetEntityCoords(ped)
    local bottom = pos.z + CAPSULE_BOTTOM + CAPSULE_RADIUS
    local height = pos.z + top - bottom
    local width = 2.0 * (CAPSULE_RADIUS - HEADROOM_TOLERANCE)
    local flags = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectVehicles | rageE.TraceFlags.IntersectObjects
    local _, hit = GetShapeTestResult(StartShapeTestBox(pos.x, pos.y, bottom + height / 2.0, width, width, height, 0.0, 0.0, GetEntityHeading(ped), 2, flags, ped, rageE.TraceOptionFlags.OptionIgnoreNoCollision))

    return not hit
end

local function showHud(newHudMode)
    if newHudMode == hudMode and postureLimit == hudLimit then return end

    hudMode, hudLimit = newHudMode, postureLimit

    ui.SendHud({
        action = "hud_setPosture",
        posture = hudMode and { mode = hudMode, limit = postureLimit }
    })
end

local function setMode(ped, newMode, instant)
    if newMode == mode then return end
    if not instant and newMode < mode and not hasHeadroom(ped, newMode == MODE.CROUCH and CROUCH_TOP or CAPSULE_TOP) then return end

    showHud(GetGameTimer() < hudHideAt and newMode or nil)

    transitions = {}

    if mode == MODE.PRONE then
        crawlClip = nil
        SetPedLegIkMode(ped, rageE.LegIkMode.FULL)

        if instant then
            ClearPedTasks(ped)
        elseif newMode == MODE.CROUCH then
            transitions = { TRANSITION.PRONE_TO_KNEES }
        else
            transitions = { TRANSITION.PRONE_TO_KNEES, TRANSITION.KNEES_TO_STAND }
        end
    end

    if mode == MODE.CROUCH then
        CPlayer.Set("AppliedCrouchClipset", nil)

        ResetPedStrafeClipset(ped)
        restoreMovementClipset(ped)
    elseif newMode == MODE.CROUCH then
        local crouchClipset = CPlayer.Get("CrouchMovementClipset") or CROUCH_CLIPSET
        local freeAnimSet = GAME.RequestAnimSet(crouchClipset)
        local freeStrafeSet = GAME.RequestAnimSet(CROUCH_STRAFE_CLIPSET)

        CPlayer.Set("AppliedCrouchClipset", crouchClipset)

        SetPedMovementClipset(ped, crouchClipset, 0.5)
        SetPedStrafeClipset(ped, CROUCH_STRAFE_CLIPSET)

        freeAnimSet()
        freeStrafeSet()
    end

    if newMode == MODE.PRONE then
        SetPedLegIkMode(ped, rageE.LegIkMode.OFF)

        if IsPedRunning(ped) or IsPedSprinting(ped) then
            transitions = { TRANSITION.DIVE }
        elseif mode == MODE.CROUCH then
            transitions = { TRANSITION.LIE_DOWN_FROM_CROUCH }
        else
            transitions = { TRANSITION.LIE_DOWN }
        end
    end

    mode = newMode

    playNextTransition(ped)
end

local function updateProne(ped)
    orientCapsule(ped, CRAWL_CAPSULE_RADIUS, -math.pi / 2 + groundPitch(ped), CRAWL_CAPSULE_BOTTOM)

    local x = GetControlNormal(0, rageE.Controls.INPUT_MOVE_LR)
    local y = -GetControlNormal(0, rageE.Controls.INPUT_MOVE_UD)

    if math.abs(x) < 0.2 and math.abs(y) < 0.2 then
        SetEntityAnimSpeed(ped, CRAWL_DICT, crawlClip, 0.0)
        return
    end

    local heading = GetEntityHeading(ped)
    local desiredHeading = GetGameplayCamRot(2).z + math.deg(math.atan(-x, y))
    local delta = (desiredHeading - heading + 180.0) % 360.0 - 180.0
    local clip = CRAWL_FORWARD

    if math.abs(delta) > CRAWL_BACKWARD_ANGLE then
        clip = CRAWL_BACKWARD
        delta = (delta + 360.0) % 360.0 - 180.0
    end

    playCrawlClip(ped, clip)
    SetEntityAnimSpeed(ped, CRAWL_DICT, clip, 1.0)

    local maxTurn = CRAWL_TURN_SPEED * GetFrameTime()
    SetEntityHeading(ped, heading + math.max(-maxTurn, math.min(maxTurn, delta)))
end

local isDancing = LocalPlayer.state.dancing == true

AddStateBagChangeHandler('dancing', nil, function(bagName, _, value)
    if GetPlayerFromStateBagName(bagName) == PlayerId() then
        isDancing = value == true
    end
end)

local function getPostureLimit(player, ped)
    if player.Dead or not player.OnFoot or IsPedRagdoll(ped) or IsPedSwimming(ped) then
        return nil
    end

    local sitprops = Modules.Get("sitprops")

    if CPlayer.GetFlag(E.PlayerFlags.BlockAnimations) or CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) or isDancing
        or (sitprops ~= nil and sitprops.IsInUse()) then
        return MODE.NONE
    end

    local items = Modules.Get("items")

    return (items ~= nil and items.IsPlayerCuffed()) and MODE.CROUCH or MODE.PRONE
end

local LIMIT_IDLE_REFRESH_MS <const> = 100
local limitRefreshAt, idleLimit = 0, nil

m:Thread(function()
    while true do
        local player = CPlayer()
        local ped = player.Ped
        local stealth = GetPedStealthMovement(ped)

        DisableControlAction(0, rageE.Controls.INPUT_DUCK, true)

        local frameAt = GetGameTimer()
        local limit

        if mode == MODE.NONE and not transitions and frameAt < limitRefreshAt then
            limit = idleLimit
        else
            limit = getPostureLimit(player, ped)
            idleLimit, limitRefreshAt = limit, frameAt + LIMIT_IDLE_REFRESH_MS
        end

        postureLimit = limit or MODE.NONE

        if mode > postureLimit then
            setMode(ped, postureLimit, true)
        end

        if transitions and GetGameTimer() >= transitionEndAt then
            playNextTransition(ped)
        end

        if not limit then
            hudHideAt = 0
        else
            if mode == MODE.STEALTH and not stealth then
                setMode(ped, MODE.NONE)
            end

            if IsDisabledControlPressed(0, rageE.Controls.INPUT_DUCK) and not CPlayer.GetResetFlag(E.PlayerResetFlags.BlockPostureChanges) then
                hudHideAt = GetGameTimer() + HUD_LINGER

                for _, control in ipairs(WHEEL_CONTROLS) do
                    DisableControlAction(0, control, true)
                end

                local step = (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_NEXT) and 1 or 0)
                    - (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_PREV) and 1 or 0)

                if step ~= 0 then
                    setMode(ped, math.max(MODE.NONE, math.min(postureLimit, mode + step)))
                end
            end

            if transitions then
                fitCapsuleToHead(ped, CRAWL_CAPSULE_RADIUS, CRAWL_CAPSULE_BOTTOM)
            elseif mode == MODE.PRONE then
                updateProne(ped)
            elseif mode ~= MODE.NONE then
                if mode == MODE.CROUCH then
                    SetPedCanPlayAmbientAnims(ped, false)

                    DisableOnFootFirstPersonViewThisUpdate()
                end

                fitCapsuleToHead(ped, CROUCH_CAPSULE_RADIUS, CAPSULE_BOTTOM)
            end
        end

        showHud(GetGameTimer() < hudHideAt and mode or nil)

        if stealth ~= (mode == MODE.STEALTH) then
            SetPedStealthMovement(ped, mode == MODE.STEALTH)
        end

        Wait(0)
    end
end)
