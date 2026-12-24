--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

MaxOrderWeight = 40.0

DeliveryProp = 'prop_cs_package_01'
DroneProp = 'reh_prop_reh_drone_02a'

ClaimAnim = {
    dict = "pickup_object",
    clip = "pickup_low",
    timeout = 3000,
    radius = 2.0,
}

DropZoneRadius = 40.0
DropZoneDistanceZ = 200.0

Drone = {
    processingDelay = 60 * 1000,
    startOffset = 50.0,
    altitude = 5.0,
    approachDuration = 90 * 1000,
    visibleApproachDuration = 30 * 1000,
    hoverAmplitude = 0.4,
    hoverFrequency = 300.0,
    hoverDuration = 1500,
    packageOffset = vector3(0.0, 0.0, -0.2),
    packageExpiration = 3 * 60 * 1000
}