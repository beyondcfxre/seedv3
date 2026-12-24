--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local PropertyRelevantReasons = {
    INSIDE = 1,
    OWNER = 2,
    REAL_ESTATE = 3,
    ADMIN = 4,
    ROOMMATE = 5,
    SOCIETY_MEMBER = 6
}

m.PropertyRRColours = {
    [PropertyRelevantReasons.INSIDE] = 1,
    [PropertyRelevantReasons.OWNER] = 2,
    [PropertyRelevantReasons.REAL_ESTATE] = 30,
    [PropertyRelevantReasons.ADMIN] = 55,
    [PropertyRelevantReasons.ROOMMATE] = 1,
    [PropertyRelevantReasons.SOCIETY_MEMBER] = 30,
}

m.PropertyRelevantReasons = PropertyRelevantReasons