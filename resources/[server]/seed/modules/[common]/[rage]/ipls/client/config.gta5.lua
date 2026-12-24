--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")
local CFG = {}

CFG.REMOVE_IPLS = {
    [E.Maps.SanAndreas] = {}
}

CFG.REQUEST_IPLS = {
    [E.Maps.SanAndreas] = {
        'Carwash_without_spinners',
        'KT_CarWash_NoBrush',
        'h4_islandairstrip',
        'h4_mph4_airstrip_interior_0_airstrip_hanger',
    }
}

CFG.ENTITY_SET = {
    [E.Maps.SanAndreas] = {}
}

CFG.INTERIOR_COLORS = {
    [E.Maps.SanAndreas] = {}
}

CFG.ENTITY_SET_INTERIOR_COORDS = {
    [E.Maps.SanAndreas] = {}
}

m:CFG(CFG)