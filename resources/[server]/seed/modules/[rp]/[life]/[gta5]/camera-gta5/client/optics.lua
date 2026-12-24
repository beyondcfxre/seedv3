--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local CFG = m:CFG()

function m.ZoomToFov(zoom)
    return math.deg(2.0 * math.atan(math.tan(math.rad(CFG.DefaultFov) / 2.0) / zoom))
end

local FOCUS_MAX_DISTANCE <const> = 1500.0
local focusDistance = FOCUS_MAX_DISTANCE

function m.ResetFocus()
    focusDistance = FOCUS_MAX_DISTANCE
end

local function getLensDirection(camera)
    return Utils.Math.RotationToDirection(GetCamRot(camera, rageE.EulerRotOrder.YXZ))
end

local PROBE_START <const> = 0.3

local PROBE_OPTIONS <const> = rageE.TraceOptionFlags.OptionIgnoreGlass | rageE.TraceOptionFlags.OptionIgnoreSeeThrough

local INFINITY_DISTANCE <const> = 5000.0

local function measureAimDistance(camera, ignoredEntity)
    local lens <const> = GetCamCoord(camera)
    local direction <const> = getLensDirection(camera)
    local from <const> = lens + direction * PROBE_START
    local to <const> = lens + direction * FOCUS_MAX_DISTANCE
    local _, hit <const>, coords <const> = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(
        from.x, from.y, from.z,
        to.x, to.y, to.z,
        rageE.TraceFlags.IntersectEverything, ignoredEntity, PROBE_OPTIONS
    ))

    return (hit and hit ~= 0) and #(coords - lens) or INFINITY_DISTANCE
end

local DEFAULT_APERTURE <const> = 4.0
local aperture = DEFAULT_APERTURE

function m.FovToZoom(fov)
    return math.tan(math.rad(CFG.DefaultFov) / 2.0) / math.tan(math.rad(fov) / 2.0)
end

local MAX_FOCAL_LENGTH <const> = 200.0

local SENSOR_HEIGHT <const> = 24.0
local CIRCLE_OF_CONFUSION <const> = 0.01
local TELE_ZOOM <const> = 4.0
local SHARP_MIN_DISTANCE <const> = 0.05
local SHARP_MAX_DISTANCE <const> = INFINITY_DISTANCE * 4.0
local TELE_BLUR_STRENGTH <const> = 0.35

local blurOn = true

local function applyDepthOfField(camera)
    if not blurOn then
        SetCamDofStrength(camera, 0.0)

        return
    end

    local focal <const> = math.min(MAX_FOCAL_LENGTH, SENSOR_HEIGHT / 2.0 / math.tan(math.rad(GetCamFov(camera)) / 2.0))
    local hyperfocal <const> = focal * focal / (aperture * CIRCLE_OF_CONFUSION) + focal
    local focusMm <const> = focusDistance * 1000.0
    local near <const> = focusMm * (hyperfocal - focal) / (hyperfocal + focusMm - 2.0 * focal)
    local far <const> = focusMm < hyperfocal and focusMm * (hyperfocal - focal) / (hyperfocal - focusMm) or math.huge
    local zoom <const> = m.FovToZoom(GetCamFov(camera))
    local teleRatio <const> = Utils.Math.LimitWithinRange((zoom - TELE_ZOOM) / (m.FovToZoom(CFG.MinFov) - TELE_ZOOM), 0.0, 1.0)

    SetCamNearDof(camera, math.max(SHARP_MIN_DISTANCE, near / 1000.0))
    SetCamFarDof(camera, math.min(far / 1000.0, SHARP_MAX_DISTANCE, GetCamFarClip(camera)))
    SetCamDofStrength(camera, 1.0 - teleRatio * (1.0 - TELE_BLUR_STRENGTH))
    SetUseHiDof()
end

function m.SnapFocus(camera, ignoredEntity)
    focusDistance = measureAimDistance(camera, ignoredEntity)

    applyDepthOfField(camera)
end

local FOCUS_EASE <const> = 0.15

function m.EaseFocus(camera, ignoredEntity)
    focusDistance = focusDistance + (measureAimDistance(camera, ignoredEntity) - focusDistance) * FOCUS_EASE

    applyDepthOfField(camera)
end

local loadedAimedPoint = nil

local FAR_ZOOM <const> = 2.0
local FAR_DISTANCE <const> = 150.0

local function isZoomedFar(camera)
    return m.FovToZoom(GetCamFov(camera)) >= FAR_ZOOM and focusDistance > FAR_DISTANCE
end

function m.StopLoadingAimedArea()
    if loadedAimedPoint then
        ClearHdArea()

        loadedAimedPoint = nil
    end
end

local AIM_SHIFT_TO_RELOAD <const> = 25.0
local HD_AREA_RADIUS <const> = 150.0

function m.LoadAimedArea(camera)
    if not isZoomedFar(camera) then
        m.StopLoadingAimedArea()

        return
    end

    local aimedPoint <const> = GetCamCoord(camera) + getLensDirection(camera) * math.min(focusDistance, FOCUS_MAX_DISTANCE)

    if not loadedAimedPoint or #(aimedPoint - loadedAimedPoint) > AIM_SHIFT_TO_RELOAD then
        SetHdArea(aimedPoint.x, aimedPoint.y, aimedPoint.z, HD_AREA_RADIUS)

        loadedAimedPoint = aimedPoint
    end

    RequestCollisionAtCoord(aimedPoint.x, aimedPoint.y, aimedPoint.z)
end

function m.UiReceivers.camera_setAperture(data, cb)
    aperture = data.aperture

    cb({})
end

function m.UiReceivers.camera_setBlur(data, cb)
    blurOn = data.blur

    cb({})
end
