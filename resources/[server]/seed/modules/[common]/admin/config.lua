--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("admin")
local CFG = {}

CFG.InstantParticleRadius = 10

CFG.NbPlayersPerPage = 30

CFG.StaffMessageMaxLength = 512

if not MATCH_PROJECT('rp:ninja') then
    CFG.TeleportLocations = {
        { label = "Parking central", coords = vec3(215.813, -809.541, 29.738) },
        { label = "Fourrière",       coords = vec3(412.29, -1625.65, 29.29) },
        { label = "Mécano",          coords = vec3(800.0, -823.03, 26.19) },
        { label = "Hôpital",         coords = vec3(291.32, -611.53, 43.38) },
    }
else
    CFG.TeleportLocations = {
        { label = "Konoha", coords = vec3(2154.333, 577.720, 508.047) },
        { label = "Suna", coords = vec3(-751.176, 608.027, 503.872) }
    }
end

CFG.IgnoredDuration = 2 * 60 * 1000
CFG.ValidatedDuration = 4 * 60 * 60 * 1000

CFG.TagColorsPerRank = {
    [`vip`] = 147,
    [`vip+`] = 179,
    [`mvp`] = 211,
    [`elite`] = 203,
    [`prestige`] = 208,
}

CFG.RanksToAdd = {
    ['vip'] = true,
    ['vip+'] = true,
    ['mvp'] = true,
    ['elite'] = true,
    ['prestige'] = true
}

CFG.RanksReportsPriority = {
    ['prestige'] = 0,
    ['elite'] = 1
}

m:CFG(CFG)
