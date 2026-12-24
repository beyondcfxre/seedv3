--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local CFG = m:CFG()

local target = Modules.Get("target")

m.tripod = nil

local function isCameraClosed()
    return not m.isOpen
end

local function lookThroughTripod()
    if m.isOpen or not m.tripod then
        return
    end

    m:EmitServerCb("getPhotos", function(photos)
        if not photos or m.isOpen or not m.tripod then
            return
        end

        m.OpenCamera(m.tripod.uniqueId, photos, true)
    end, m.tripod.uniqueId)
end

local function takeTripod()
    m.tripod = nil
    m:EmitServer("removeTripod")
end

local REACH <const> = 2.5

local function addTripodTargets(cameraEntity, standEntity)
    local lookOptions <const> = {
        distance = REACH,
        mode = "prompt"
    }

    local takeOptions <const> = {
        distance = REACH
    }

    target.Entity(cameraEntity, lookOptions)
        :AddOption(i18n("camera_device_tripod_look"), "camera")
        :ShowWhen(isCameraClosed)
        :on("select", lookThroughTripod)

    target.Entity({ cameraEntity, standEntity }, takeOptions)
        :AddOption(i18n("camera_device_tripod_take"), "hand")
        :ShowWhen(isCameraClosed)
        :on("select", takeTripod)
end

local PLACE_DISTANCE <const> = 0.9
local WALL_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects | rageE.TraceFlags.IntersectVehicles
local TRIPOD_CLEARANCE <const> = 0.3

local function getPlaceDistance(ped, from, forward)
    local to <const> = from + forward * PLACE_DISTANCE
    local _, hit <const>, coords <const> = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(
        from.x, from.y, from.z,
        to.x, to.y, to.z,
        WALL_FLAGS, ped, 0
    ))

    if not hit or hit == 0 then
        return PLACE_DISTANCE
    end

    return math.max(#(coords - from) - TRIPOD_CLEARANCE, 0.0)
end

local GROUND_PROBE_HEIGHT <const> = 1.0

function m.PlaceTripod(uniqueId)
    local localPlayer <const> = CPlayer()
    local forward <const> = GetEntityForwardVector(localPlayer.Ped)
    local base <const> = localPlayer.Coords + forward * getPlaceDistance(localPlayer.Ped, m.GetHeadCoords(), forward)
    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(base.x, base.y, base.z + GROUND_PROBE_HEIGHT, false)
    local ground <const> = vector3(base.x, base.y, found and groundZ or base.z - GROUND_PROBE_HEIGHT)
    local heading <const> = GetEntityHeading(localPlayer.Ped)

    m:EmitServerCb("placeTripod", function(cameraNetId, standNetId)
        local cameraEntity <const> = cameraNetId and GAME.GetEntityFromNetworkId(cameraNetId) or 0

        if cameraEntity == 0 then
            return
        end

        m.tripod = {
            uniqueId = uniqueId,
            cameraEntity = cameraEntity,
            standEntity = GAME.GetEntityFromNetworkId(standNetId),
            ground = ground,
            lens = ground + vector3(0.0, 0.0, CFG.TripodLensHeight),
            baseHeading = heading,
            heading = heading,
            pitch = 0.0
        }

        addTripodTargets(cameraEntity, m.tripod.standEntity)
    end, uniqueId, ground, heading)
end

local freePoseAnim = nil
local POSE_ANIM <const> = { "mini@telescope", "public_idle" }

function m.StartTripodPose()
    freePoseAnim = GAME.RequestAnimDict(POSE_ANIM[1])
end

local STAND_OFFSET <const> = vector3(-0.135, -0.49, 0.0)
local STAND_TURN <const> = 10.0
local POSE_BLEND <const> = rageE.BlendSpeed.REALLY_SLOW_BLEND_IN

function m.SetTripodStance(on, tripod)
    local ped <const> = CPlayer().Ped

    if on then
        local spot <const> = tripod.ground + Utils.Math.RotateVector(STAND_OFFSET, tripod.baseHeading)

        SetEntityCoordsNoOffset(
            ped,
            spot.x, spot.y, spot.z + GetEntityHeightAboveGround(ped),
            false, false, false
        )
        SetEntityHeading(ped, tripod.baseHeading + STAND_TURN)

        TaskPlayAnim(
            ped, POSE_ANIM[1], POSE_ANIM[2],
            rageE.BlendSpeed.NORMAL_BLEND_IN, POSE_BLEND,
            -1, rageE.AF.LOOPING, 0.0,
            false, false, false
        )
    else
        StopAnimTask(ped, POSE_ANIM[1], POSE_ANIM[2], POSE_BLEND)
    end

    FreezeEntityPosition(ped, on)
end

function m.StopTripodPose()
    local ped <const> = CPlayer().Ped

    FreezeEntityPosition(ped, false)
    StopAnimTask(ped, POSE_ANIM[1], POSE_ANIM[2], POSE_BLEND)
    freePoseAnim()
end

function m.UpdateTripodAim(camera, heading, pitch, tripod)
    SetEntityLocallyInvisible(CPlayer().Ped)
    SetEntityLocallyInvisible(tripod.cameraEntity)
    SetEntityLocallyInvisible(tripod.standEntity)

    SetCamCoord(camera, tripod.lens.x, tripod.lens.y, tripod.lens.z)

    tripod.heading = heading
    tripod.pitch = pitch
end

local PAN_LIMIT <const> = 45.0
local TILT_LIMIT <const> = 30.0

function m.LimitTripodAim(heading, pitch)
    local baseHeading <const> = m.tripod.baseHeading
    local pan <const> = Utils.Math.LimitWithinRange(Utils.Math.AngleDelta(baseHeading, heading), -PAN_LIMIT, PAN_LIMIT)
    local tilt <const> = Utils.Math.LimitWithinRange(pitch, -TILT_LIMIT, TILT_LIMIT)

    return (baseHeading + pan) % 360.0, tilt
end

function m.HideTripod()
    SetEntityLocallyInvisible(m.tripod.standEntity)
    SetEntityLocallyInvisible(m.tripod.cameraEntity)
end
