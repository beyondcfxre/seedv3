--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Errors = {
    [0x1] = i18nU("generic_error"),
    [0x6] = i18nU("not_enough_perms")
}

AllowDriveBy = MATCH_PROJECT("rp:life")

BlacklistedClass = {
    [8] = true,
    [10] = true,
    [13] = true,
    [14] = true,
    [15] = true,
    [16] = true,
    [17] = true,
    [18] = true,
    [19] = true,
    [20] = true,
    [21] = true,
    [22] = true
}

AllowedWeaponGroups = {
    [`GROUP_PISTOL`] = true,
    [`GROUP_SMG`] = true
}
