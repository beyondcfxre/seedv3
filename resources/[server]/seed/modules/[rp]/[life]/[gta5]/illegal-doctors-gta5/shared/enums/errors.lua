--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-doctors-gta5")

m.ERRORS = {
    UNAVAILABLE = 0x1,
    NOT_ENOUGH_DIRTY_MONEY = 0x2,
    NO_BODY_NEARBY = 0x3,
    CANNOT_BE_HEALED = 0x4,
    ALREADY_FULL_HEALTH = 0x5,
    BODY_CARRIED = 0x6
}

m.ErrorsMessage = {
    [m.ERRORS.UNAVAILABLE] = "illegal_doctor_unavailable",
    [m.ERRORS.NOT_ENOUGH_DIRTY_MONEY] = "illegal_doctor_not_enough_dirty_money",
    [m.ERRORS.NO_BODY_NEARBY] = "illegal_doctor_no_body_nearby",
    [m.ERRORS.CANNOT_BE_HEALED] = "illegal_doctor_cannot_be_healed",
    [m.ERRORS.ALREADY_FULL_HEALTH] = "illegal_doctor_already_full_health",
    [m.ERRORS.BODY_CARRIED] = "illegal_doctor_body_carried"
}
