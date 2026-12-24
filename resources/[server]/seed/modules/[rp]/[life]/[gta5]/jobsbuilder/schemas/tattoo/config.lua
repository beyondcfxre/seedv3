--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Errors = {
    [0x1] = i18n('generic_error')
}

if CHECK_SERVER_ID("hurricane") then
    CFG.TattooChairs = {
        { coords = vector4(325.840, 180.663, 103.215, 142.097) },
        { coords = vector4(1321.229, -1655.190, 51.904, 23.626) },
        { coords = vector4(-1155.856, -1428.580, 4.583, 8.403) },
        { coords = vector4(-3169.845, 1078.970, 20.458, 222.565) },
        { coords = vector4(1789.057, 3800.535, 33.647, 188.039) }
    }
elseif CHECK_SERVER_ID("unity") then
    CFG.TattooChairs = {
        { coords = vector4(-3169.845, 1078.970, 20.458, 222.565) },
        { coords = vector4(-1155.892, -1428.506, 4.583, 13.245) },
    }
else
    CFG.TattooChairs = {}
end

CFG.UpdateGroupsCamOffsets = {
    [`ARM_LEFT_FULL_SLEEVE`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_SHORT_SLEEVE`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_LOWER_SLEEVE`] = vec3(0.1, 0.5, 0.05),
    [`ARM_LEFT_LOWER_INNER`] = vec3(0.1, 0.5, 0.05),
    [`ARM_LEFT_LOWER_OUTER`] = vec3(0.1, 0.5, 0.05),
    [`ARM_LEFT_WRIST`] = vec3(0.1, 0.8, 0.03),
    [`ARM_LEFT_UPPER_SLEEVE`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_UPPER_TRICEP`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_UPPER_SIDE`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_UPPER_BICEP`] = vec3(0.1, 0.6, 0.05),
    [`ARM_LEFT_SHOULDER`] = vec3(0.1, 0.8, 0.05),
    [`ARM_LEFT_ELBOW`] = vec3(0.1, 0.5, 0.05),

    [`ARM_RIGHT_FULL_SLEEVE`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_SHORT_SLEEVE`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_LOWER_SLEEVE`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_LOWER_INNER`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_LOWER_OUTER`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_WRIST`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_UPPER_SLEEVE`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_UPPER_TRICEP`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_UPPER_SIDE`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_UPPER_BICEP`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_SHOULDER`] = vec3(-0.1, 0.8, 0.05),
    [`ARM_RIGHT_ELBOW`] = vec3(-0.1, 0.8, 0.05),

    [`HAND_LEFT`] = vec3(-0.1, 1.0, 0.05),
    [`HAND_RIGHT`] = vec3(0.1, 1.0, 0.05),

    [`BACK_FULL`] = vec3(0.0, 0.4, 0.03),
    [`BACK_FULL_ARMS_FULL_BACK`] = vec3(0.0, 0.4, 0.03),
    [`BACK_FULL_SHORT`] = vec3(0.0, 0.4, 0.03),
    [`BACK_MID`] = vec3(0.0, 0.4, 0.03),
    [`BACK_UPPER`] = vec3(0.0, 0.4, 0.03),
    [`BACK_UPPER_LEFT`] = vec3(0.0, 0.4, 0.03),
    [`BACK_UPPER_RIGHT`] = vec3(0.0, 0.4, 0.03),
    [`BACK_LOWER`] = vec3(0.0, 0.3, 0.03),
    [`BACK_LOWER_LEFT`] = vec3(0.0, 0.3, 0.03),
    [`BACK_LOWER_MID`] = vec3(0.0, 0.3, 0.03),
    [`BACK_LOWER_RIGHT`] = vec3(0.0, 0.3, 0.03),

    [`CHEST_FULL`] = vec3(0.0, 0.5, 0.02),
    [`CHEST_STOM`] = vec3(0.0, 0.5, 0.02),
    [`CHEST_STOM_FULL`] = vec3(0.0, 0.4, 0.02),
    [`CHEST_LEFT`] = vec3(0.1, 0.6, 0.02),
    [`CHEST_UPPER_LEFT`] = vec3(0.1, 0.6, 0.02),
    [`CHEST_RIGHT`] = vec3(-0.1, 0.6, 0.02),
    [`CHEST_UPPER_RIGHT`] = vec3(-0.1, 0.6, 0.02),
    [`CHEST_MID`] = vec3(0.0, 0.5, 0.02),

    [`TORSO_SIDE_RIGHT`] = vec3(-0.1, 0.2, 0.02),
    [`TORSO_SIDE_LEFT`] = vec3(0.1, 0.2, 0.02),

    [`STOMACH_FULL`] = vec3(0.0, 0.3, 0.02),
    [`STOMACH_UPPER`] = vec3(0.0, 0.4, 0.02),
    [`STOMACH_UPPER_LEFT`] = vec3(0.1, 0.4, 0.02),
    [`STOMACH_UPPER_RIGHT`] = vec3(-0.1, 0.4, 0.02),
    [`STOMACH_LOWER`] = vec3(0.0, 0.3, 0.02),
    [`STOMACH_LOWER_LEFT`] = vec3(0.1, 0.3, 0.02),
    [`STOMACH_LOWER_RIGHT`] = vec3(-0.1, 0.3, 0.02),
    [`STOMACH_LEFT`] = vec3(0.1, 0.3, 0.02),
    [`STOMACH_RIGHT`] = vec3(-0.1, 0.3, 0.02),

    [`FACE`] = vec3(0.0, 0.8, 0.02),

    [`HEAD_LEFT`] = vec3(0.0, 0.8, 0.02),
    [`HEAD_RIGHT`] = vec3(0.0, 0.8, 0.02),

    [`NECK_FRONT`] = vec3(0.0, 0.6, 0.02),
    [`NECK_BACK`] = vec3(0.0, 0.6, 0.02),
    [`NECK_LEFT_FULL`] = vec3(0.0, 0.6, 0.02),
    [`NECK_LEFT_BACK`] = vec3(0.0, 0.6, 0.02),
    [`NECK_RIGHT_FULL`] = vec3(0.0, 0.6, 0.02),
    [`NECK_RIGHT_BACK`] = vec3(0.0, 0.6, 0.02),

    [`LEG_LEFT_FULL_SLEEVE`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_FULL_FRONT`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_FULL_BACK`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_UPPER_SLEEVE`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_UPPER_FRONT`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_UPPER_BACK`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_UPPER_OUTER`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_UPPER_INNER`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_LOWER_SLEEVE`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_LOWER_FRONT`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_LOWER_BACK`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_LOWER_OUTER`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_LOWER_INNER`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_KNEE`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_ANKLE`] = vec3(-0.1, -0.6, 0.2),
    [`LEG_LEFT_CALF`] = vec3(-0.1, -0.6, 0.2),

    [`LEG_RIGHT_FULL_SLEEVE`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_FULL_FRONT`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_FULL_BACK`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_UPPER_SLEEVE`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_UPPER_FRONT`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_UPPER_BACK`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_UPPER_OUTER`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_UPPER_INNER`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_LOWER_SLEEVE`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_LOWER_FRONT`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_LOWER_BACK`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_LOWER_OUTER`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_LOWER_INNER`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_KNEE`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_ANKLE`] = vec3(0.1, -0.6, 0.2),
    [`LEG_RIGHT_CALF`] = vec3(0.1, -0.6, 0.2),

    [`FOOT_LEFT`] = vec3(0.0, -0.6, 0.2),
    [`FOOT_RIGHT`] = vec3(0.0, -0.6, 0.2),
}

SetSchemaCFG('tattoo', CFG)