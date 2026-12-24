--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

MaxPhotos = 60
UploadCooldown = 1.5

PropModel = "prop_pap_camera_01"
PropHand = {
    Bone = rageE.PedBoneTag.PH_R_Hand,
    Offset = vec3(0.0, 0.0, 0.0),
    Rotation = vec3(0.0, 0.0, 0.0)
}
TripodModel = "seed_prop_camera_tripod"
TripodLensHeight = 1.56
FlashRange = 60.0

MinFov = 1.58
MaxFov = 70.0
DefaultFov = 45.0
ZoomStep = 0.08
