--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

s.E = {}

s.E.SERVICES = {
    SMALL_HEAL = "small_heal",
    BIG_HEAL = "big_heal",
    REVIVE = "revive"
}

s.E.REVIVE_SOURCES = {
    PLAYER = 1,
    STAFF = 2,
    ILLEGAL_DOCTOR = 3
}