--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local inventory = Modules.Get("inventory")

local ANIM_BLEND <const> = rageE.BlendSpeed.REALLY_SLOW_BLEND_IN
local ANIM_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.UPPERBODY | rageE.AF.SECONDARY

local function playAnim(anim)
    local freeAnimDict <const> = GAME.RequestAnimDict(anim[1])

    TaskPlayAnim(
        CPlayer().Ped, anim[1], anim[2],
        ANIM_BLEND, ANIM_BLEND,
        -1, ANIM_FLAGS, 0.0,
        false, false, false
    )

    freeAnimDict()
end

local WALK_ANIM_SET <const> = "random@escape_paparazzi@standing@"
local IDLE_ANIM <const> = { "random@paparazzi@pap_anims", "base_pap" }

function m.StartHoldingCamera(uniqueId)
    inventory.ClearHand()

    GTA5.RequestAnimSet(WALK_ANIM_SET)

    local ped <const> = CPlayer().Ped
    SetPedWeaponMovementClipset(ped, WALK_ANIM_SET)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)

    playAnim(IDLE_ANIM)

    m:EmitServer("toggleProp", true, uniqueId)
end

local AIM_ANIM <const> = { "amb@world_human_paparazzi@male@base", "base" }

local function getHoldAnim(raised)
    return raised and AIM_ANIM or IDLE_ANIM
end

function m.PlayHoldAnim(raised)
    playAnim(getHoldAnim(raised))
end

function m.KeepHoldAnim(raised)
    local anim <const> = getHoldAnim(raised)

    if not IsEntityPlayingAnim(CPlayer().Ped, anim[1], anim[2], rageE.AnimType.ANIM_DEFAULT) then
        m.PlayHoldAnim(raised)
    end
end

local handCameraEntity = 0
local HAND_PROP_GROUP <const> = `cameraDevice`

local function isHandCamera(netAttachedEntity)
    return netAttachedEntity.group == HAND_PROP_GROUP and netAttachedEntity.toPlayerServerId == CPlayer().ServerID
end

SEED.On("netAttachedEntityCreated", function(netAttachedEntity)
    if isHandCamera(netAttachedEntity) then
        handCameraEntity = netAttachedEntity.handle
    end
end)

SEED.On("netAttachedEntity:deleted", function(netAttachedEntity)
    if isHandCamera(netAttachedEntity) then
        handCameraEntity = 0
    end
end)

function m.GetHeadCoords()
    return GetPedBoneCoords(CPlayer().Ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
end

local WALL_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects | rageE.TraceFlags.IntersectVehicles
local WALL_CLEARANCE <const> = 0.1

local function keepLensBeforeWall(ped, head, lens)
    local _, hit <const>, coords <const> = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(
        head.x, head.y, head.z,
        lens.x, lens.y, lens.z,
        WALL_FLAGS, ped, 0
    ))

    if not hit or hit == 0 then
        return lens
    end

    local reach <const> = math.max(#(coords - head) - WALL_CLEARANCE, 0.0)

    return head + Utils.Math.NormalizeVector(lens - head) * reach
end

local LENS_OFFSET <const> = vector3(0.0, 0.5, 0.6)
local HEAD_LENS_MAX_GAP <const> = 0.2

function m.UpdateHandAim(camera, heading)
    local ped <const> = CPlayer().Ped
    local offset <const> = GetOffsetFromEntityInWorldCoords(ped, LENS_OFFSET.x, LENS_OFFSET.y, LENS_OFFSET.z)
    local head <const> = m.GetHeadCoords()
    local wanted <const> = vector3(offset.x, offset.y, math.abs(head.z - offset.z) > HEAD_LENS_MAX_GAP and head.z or offset.z)
    local vehicle <const> = CPlayer().Vehicle
    local inVehicle <const> = vehicle ~= 0
    local position <const> = inVehicle and head or keepLensBeforeWall(ped, head, wanted)

    SetEntityLocallyInvisible(ped)
    SetEntityLocallyInvisible(handCameraEntity)

    if inVehicle then
        SetEntityLocallyInvisible(vehicle)
    end

    SetPedResetFlag(ped, rageE.PedResetFlags.DisablePlayerVaulting, true)
    SetPedResetFlag(ped, rageE.PedResetFlags.ForcePedToStrafe, true)

    SetGameplayCamRelativeHeading(0)

    if not inVehicle then
        SetEntityHeading(ped, heading)
    end

    SetCamCoord(camera, position.x, position.y, position.z)
end

function m.StopHoldingCamera()
    local ped <const> = CPlayer().Ped

    StopAnimTask(ped, AIM_ANIM[1], AIM_ANIM[2], ANIM_BLEND)
    StopAnimTask(ped, IDLE_ANIM[1], IDLE_ANIM[2], ANIM_BLEND)
    ResetPedWeaponMovementClipset(ped)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanPlayAmbientBaseAnims(ped, true)

    m:EmitServer("toggleProp", false)
end
