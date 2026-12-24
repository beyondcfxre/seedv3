--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'simple-crews' then
    return
end

local m = iAm('simple-crews-gta5')

m.InfluencePointsActions = {
    SPENT_TIME = 0,
    KNIVES_KILL = 1,
    SHOT = 2,
    KILL = 3,
    DRUG_SOLD = 4,
    GRAFFITI_TAG = 5
}
