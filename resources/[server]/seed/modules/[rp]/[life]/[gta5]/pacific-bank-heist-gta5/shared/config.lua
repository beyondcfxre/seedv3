--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.StartPedCoords = vector4(259.308, 217.407, 105.287, 79.816)
CFG.MinCopsToStart = 15
CFG.NextLaunchDelayMinutes = 8 * 60
CFG.InfluencePoints = 1000

CFG.UnlockSpots = {
    {
        zoneCoords = vector3(256.681, 219.635, 105.286),
        sceneCoords = vector4(257.40, 220.20, 106.35, 336.48),
        door = { model = `hei_v_ilev_bk_gate_pris`, coords = vector3(256.31, 220.66, 106.43) },
        particleCoords = vector3(257.39, 221.20, 106.29)
    },
    {
        zoneCoords = vector3(260.820, 222.152, 105.284),
        sceneCoords = vector4(261.73, 221.4, 106.283, 244.918),
        door = { model = `hei_v_ilev_bk_gate2_pris`, coords = vector3(262.198, 222.518, 106.429) },
        particleCoords = vector3(261.808, 222.334, 106.284)
    },
    {
        zoneCoords = vector3(252.690, 221.615, 100.683),
        sceneCoords = vector4(252.92, 220.7, 101.683, 158.913),
        door = { model = `hei_v_ilev_bk_safegate_pris`, coords = vector3(251.857, 221.065, 101.832) },
        particleCoords = vector3(252.985, 221.70, 101.72)
    },
    {
        zoneCoords = vector3(260.573, 215.357, 100.683),
        sceneCoords = vector4(261.65, 215.65, 101.683, 243.903),
        door = { model = `hei_v_ilev_bk_safegate_pris`, coords = vector3(261.300, 214.505, 101.832) },
        particleCoords = vector3(261.68, 216.63, 101.75)
    }
}

CFG.ThermalChargeDuration = 5 * 60

CFG.HackSpot = {
    zoneCoords = vector3(253.744, 228.245, 100.683),
    sceneHeading = 73.0
}

CFG.PossibleHackPasswords = {
    '1UNITYRP',
    'MRV6GOAT'
}

CFG.Trolleys = {
    { coords = vector4(263.157, 216.182, 100.683, 180.0), cam = { xOffset = -0.5 } },
    { coords = vector4(262.366, 213.200, 100.683, 350.0), cam = { xOffset = -0.5 } },
}

if CHECK_SERVER_ID("hurricane") then
    CFG.TrolleyCashReward = { min = 16000000, max = 18000000 }
else
    CFG.TrolleyCashReward = { min = 1500000, max = 1700000 }
end

CFG.VaultCoords = vector3(253.924, 224.791, 100.876)

Modules.Get('pacific-bank-heist-gta5'):CFG(CFG)