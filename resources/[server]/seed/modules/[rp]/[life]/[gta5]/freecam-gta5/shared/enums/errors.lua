--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('freecam-gta5')

m.ERRORS = {
    UNKNOWN = 0,
    DEAD = 1,
    CUFFED = 2,
    CAMERA_BUSY = 3,
}

m.ErrorsMessage = {
    [m.ERRORS.UNKNOWN] = 'generic_error',
    [m.ERRORS.DEAD] = 'you_are_dead',
    [m.ERRORS.CUFFED] = 'freecam_error_cuffed',
    [m.ERRORS.CAMERA_BUSY] = 'cant_do_action_now',
}