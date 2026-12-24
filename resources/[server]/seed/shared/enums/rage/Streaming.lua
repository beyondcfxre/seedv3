--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    rageE.NewLoadScene = {
        REQUIRE_COLLISION = 1,
        LONGSWITCH_CUTSCENE = 2,
        INTERIOR_AND_EXTERIOR = 4
    }
end