--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local ui = Modules.Get("ui")

local BAG_SCENE_DICT <const> = "mp_am_hold_up"
local BAG_SCENE_PED_CLIP <const> = "holdup_victim_20s"
local BAG_SCENE_TILL_CLIP <const> = "holdup_victim_20s_till"
local BAG_SCENE_BAG_CLIP <const> = "holdup_victim_20s_bag"
local BAG_SCENE_START_PHASE <const> = 0.468
local BAG_SCENE_BAG_SHOWN_PHASE <const> = 0.447
local BAG_SCENE_FULL_PHASE <const> = 0.809

local function getScenePlacement(grocery)
    local till <const> = grocery:GetTill()
    local clip <const> = till and BAG_SCENE_TILL_CLIP or BAG_SCENE_PED_CLIP
    local anchor <const> = till and GetEntityCoords(till) + vec3(0.0, 0.0, m.GetTillLift(till)) or grocery.npc.coords.xyz
    local anchorHeading <const> = till and GetEntityHeading(till) or grocery.npc.heading
    local offset <const> = GetAnimInitialOffsetPosition(
        BAG_SCENE_DICT, clip,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        0.0, rageE.EulerRotOrder.YXZ
    )
    local rotation <const> = GetAnimInitialOffsetRotation(
        BAG_SCENE_DICT, clip,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        0.0, rageE.EulerRotOrder.YXZ
    )
    local heading <const> = anchorHeading - rotation.z

    return anchor - Utils.Math.RotateVector(offset, heading), heading
end

local function getSceneStart(sceneCoords, sceneHeading)
    local coords <const> = GetAnimInitialOffsetPosition(
        BAG_SCENE_DICT, BAG_SCENE_PED_CLIP,
        sceneCoords.x, sceneCoords.y, sceneCoords.z,
        0.0, 0.0, sceneHeading,
        BAG_SCENE_START_PHASE, rageE.EulerRotOrder.YXZ
    )
    local rotation <const> = GetAnimInitialOffsetRotation(
        BAG_SCENE_DICT, BAG_SCENE_PED_CLIP,
        sceneCoords.x, sceneCoords.y, sceneCoords.z,
        0.0, 0.0, sceneHeading,
        BAG_SCENE_START_PHASE, rageE.EulerRotOrder.YXZ
    )

    return coords, rotation.z
end

function m.GetBagScene(grocery)
    local freeSceneDict <const> = GAME.RequestAnimDict(BAG_SCENE_DICT)
    local sceneCoords <const>, sceneHeading <const> = getScenePlacement(grocery)
    local startCoords <const>, startHeading <const> = getSceneStart(sceneCoords, sceneHeading)

    freeSceneDict()

    return sceneCoords, sceneHeading, startCoords, startHeading
end

local BAG_MASH_CONTROL_ID <const> = 'context_secondary'
local BAG_MASH_GAIN_PER_PRESS <const> = 0.35
local BAG_MASH_DECAY_PER_SECOND <const> = 0.6
local BAG_MASH_SHOWN_STEP <const> = 0.01

local function showBagProgress(progress)
    ui.SendHud({
        action = "hud_setHotwire",
        hotwire = progress and {
            progress = progress,
            label = i18n("groceries_robbery_fill_bag_prompt"),
            key = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(2, GAME.GetControlHashBinding(BAG_MASH_CONTROL_ID), true)),
        },
    })
end

local BAG_SCENE_RATE <const> = 1.0
local BAG_SCENE_BAG_MODEL <const> = `p_poly_bag_01_s`
local BAG_SCENE_AUDIO_BANK <const> = "SCRIPT\\MARKET_CASH_REGISTER"
local BAG_SCENE_PED_FLAGS <const> = rageE.SyncedSceneFlags.USE_PHYSICS
    | rageE.SyncedSceneFlags.ON_ABORT_STOP_SCENE
    | rageE.SyncedSceneFlags.HIDE_WEAPON
    | rageE.SyncedSceneFlags.ABORT_ON_DEATH
local CASH_PILE_MODEL <const> = `prop_anim_cash_pile_01`
local CASH_IN_HAND_OFFSET <const> = vec3(0.07, 0.0, -0.012)
local CASH_IN_HAND_ROTATION <const> = vec3(0.0, 12.0, 90.0)
local CASH_GRAB_ANIM <const> = {
    dict = "seed_holdup_cash_v2",
    name = "seed_holdup_cash_v2",
}
local CASH_TRIPS <const> = {
    { grab = 0.481, drop = 0.511 },
    { grab = 0.531, drop = 0.547 },
    { grab = 0.567, drop = 0.582 },
    { grab = 0.608, drop = 0.638 },
    { grab = 0.659, drop = 0.674 },
    { grab = 0.694, drop = 0.710 },
    { grab = 0.745, drop = 0.761 },
    { grab = 0.776, drop = 0.796 },
}

function m.FillBag(grocery, sceneCoords, sceneHeading)
    local ped <const> = CPlayer().Ped
    local freeSceneDict <const> = GAME.RequestAnimDict(BAG_SCENE_DICT)
    local freeAudioBank <const> = SEED.RequestAudioBank(BAG_SCENE_AUDIO_BANK)
    local freeCashGrab <const> = GAME.RequestAnimDict(CASH_GRAB_ANIM.dict)
    local piles <const> = grocery.brokenTill.piles
    local bagObject <const> = m.SpawnLocalObject(BAG_SCENE_BAG_MODEL)
    local handPile <const> = m.SpawnLocalObject(CASH_PILE_MODEL)

    SetEntityCoordsNoOffset(bagObject, sceneCoords.x, sceneCoords.y, sceneCoords.z, false, false, false)
    SetEntityVisible(bagObject, false, false)
    SetEntityVisible(handPile, false, false)
    AttachEntityToEntity(
        handPile, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        CASH_IN_HAND_OFFSET.x, CASH_IN_HAND_OFFSET.y, CASH_IN_HAND_OFFSET.z,
        CASH_IN_HAND_ROTATION.x, CASH_IN_HAND_ROTATION.y, CASH_IN_HAND_ROTATION.z,
        false, false, false, false,
        rageE.EulerRotOrder.YXZ, true
    )

    local scene <const> = NetworkCreateSynchronisedScene(
        sceneCoords.x, sceneCoords.y, sceneCoords.z,
        0.0, 0.0, sceneHeading,
        rageE.EulerRotOrder.YXZ,
        false, false,
        1.0, BAG_SCENE_START_PHASE, BAG_SCENE_RATE
    )

    NetworkAddPedToSynchronisedScene(
        ped, scene,
        CASH_GRAB_ANIM.dict, CASH_GRAB_ANIM.name,
        rageE.BlendSpeed.SLOW_BLEND_IN, rageE.BlendSpeed.SLOW_BLEND_OUT,
        BAG_SCENE_PED_FLAGS, 0,
        rageE.BlendSpeed.INSTANT_BLEND_IN, 0
    )
    NetworkStartSynchronisedScene(scene)

    local localScene = NetworkGetLocalSceneFromNetworkId(scene)

    while localScene == -1 do
        Wait(0)

        localScene = NetworkGetLocalSceneFromNetworkId(scene)
    end

    PlaySynchronizedEntityAnim(
        bagObject, localScene,
        BAG_SCENE_BAG_CLIP, BAG_SCENE_DICT,
        rageE.BlendSpeed.INSTANT_BLEND_IN, rageE.BlendSpeed.NORMAL_BLEND_IN,
        rageE.SyncedSceneFlags.NONE, rageE.BlendSpeed.INSTANT_BLEND_IN
    )

    local isFilled = false
    local tripIndex = 1
    local speed = 0.0
    local shownProgress = nil
    local lastTick = GetGameTimer()

    local mashControl <const> = GAME.GetControl(BAG_MASH_CONTROL_ID)

    while IsSynchronizedSceneRunning(localScene) and m.currentRobbingGroceryId do
        if mashControl:JustPressed() then
            speed = math.min(1.0, speed + BAG_MASH_GAIN_PER_PRESS)
        end

        local phase <const> = GetSynchronizedScenePhase(localScene)
        local trip <const> = CASH_TRIPS[tripIndex]
        local now <const> = GetGameTimer()
        local progress <const> = (phase - BAG_SCENE_START_PHASE) / (BAG_SCENE_FULL_PHASE - BAG_SCENE_START_PHASE)

        speed = math.max(0.0, speed - BAG_MASH_DECAY_PER_SECOND * (now - lastTick) / 1000)
        lastTick = now

        SetSynchronizedSceneRate(localScene, BAG_SCENE_RATE * speed)

        if not shownProgress or math.abs(progress - shownProgress) >= BAG_MASH_SHOWN_STEP then
            shownProgress = progress

            showBagProgress(progress)
        end

        if phase >= BAG_SCENE_FULL_PHASE then
            isFilled = true

            break
        end

        if phase >= BAG_SCENE_BAG_SHOWN_PHASE then
            SetEntityVisible(bagObject, true, false)
        end

        if trip and phase >= trip.drop then
            SetEntityVisible(handPile, false, false)

            tripIndex = tripIndex + 1
        elseif trip and phase >= trip.grab and not IsEntityVisible(handPile) then
            SetEntityVisible(handPile, true, false)
            DeleteEntity(table.remove(piles, 1))
        end

        Wait(0)
    end

    showBagProgress(nil)
    NetworkStopSynchronisedScene(scene)
    ClearPedTasks(ped)
    DeleteEntity(handPile)
    DeleteEntity(bagObject)
    freeCashGrab()
    freeAudioBank()
    freeSceneDict()

    return isFilled
end
