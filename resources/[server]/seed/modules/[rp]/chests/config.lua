--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Errors = {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_perms'
}

CFG.DefaultChestMinDistance = 1.5
CFG.MaxChestMinDistance = 5.0

Modules.Get('chests'):CFG(CFG)