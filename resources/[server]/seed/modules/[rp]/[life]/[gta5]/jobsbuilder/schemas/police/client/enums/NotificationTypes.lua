--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

s.NotificationsTypes = {
    GUN_SHOTS = 1,
    GROCERIES_ROBBERIES = 2,
    HEISTS = 3,
    DRUG_SALES = 4,
    CONTAINER_HEISTS = 6,
    BURGLARIES = 7,
    VEHICLE_THEFTS = 8
}

if not CHECK_SERVER_ID("unity") then
    s.NotificationsTypes.ATMS = 5
end
