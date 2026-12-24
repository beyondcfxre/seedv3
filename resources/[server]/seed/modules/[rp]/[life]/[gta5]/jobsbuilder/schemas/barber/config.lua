--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

if CHECK_SERVER_ID("hurricane") then
    CFG.BarberChairs = {

        { coords = vector4(-34.1, -150.4, 57.1, 69.47) },
        { coords = vector4(-34.626045, -151.804733, 57.1, 69.47) },
        { coords = vector4(-35.152092, -153.209473, 57.1, 69.47) },

        { coords = vector4(-812.747925, -181.0, 37.55, 390.0) },
        { coords = vector4(-814.48, -182.0, 37.55, 390.0) },
        { coords = vector4(-816.212036, -183.0, 37.55, 390.0) },
        { coords = vector4(-817.944092, -184.0, 37.55, 390.0) },

        { coords = vector4(137.4, -1710.4, 29.3, 230.0) },
        { coords = vector4(138.364182, -1709.250977, 29.3, 230.0) },
        { coords = vector4(139.328354, -1708.101929, 29.3, 230.0) },

        { coords = vector4(-1284.29, -1119.0, 7.02, 183.0) },
        { coords = vector4(-1282.792114, -1118.921509, 7.02, 183.0) },
        { coords = vector4(-1281.294189, -1118.843018, 7.02, 183.0) },

        { coords = vector4(1933.99, 3729.88, 32.85, 300.51) },
        { coords = vector4(1933.228516, 3731.172119, 32.85, 300.51) },
        { coords = vector4(1932.466919, 3732.464600, 32.85, 300.51) },

        { coords = vector4(1210.47, -474.1, 66.22, 167.04) },
        { coords = vector4(1211.931763, -474.436401, 66.22, 167.04) },
        { coords = vector4(1213.393555, -474.772827, 66.22, 167.04) },

        { coords = vector4(-280.54, 6227.95, 31.71, 134.13) },
        { coords = vector4(-279.495575, 6226.873535, 31.71, 134.13) },
        { coords = vector4(-278.451141, 6225.796875, 31.71, 134.13) },

        { coords = vector4(344.131, -788.706, 29.3, 255.314) },
        { coords = vector4(344.460602, -787.448486, 29.3, 255.314) },
        { coords = vector4(345.677, -784.486, 29.3, 252.215) },
        { coords = vector4(346.104614, -783.152954, 29.3, 252.215) },
        { coords = vector4(341.127, -771.460, 29.3, 162.060) },
        { coords = vector4(343.124908, -772.106873, 29.3, 162.060) },
        { coords = vector4(346.645020, -773.246521, 29.3, 162.060) },
        { coords = vector4(348.612122, -773.988525, 29.3, 162.060) },

        { coords = vector4(1785.495, 3755.156, 34.098, 122.470) },
        { coords = vector4(1784.693, 3756.389, 34.098, 120.587) },
        { coords = vector4(1784.027, 3757.804, 34.103, 122.412) },
    }

    CFG.BasketSocietyPercentage = 50
    CFG.UseAutomaticPaymentSystem = false
elseif CHECK_SERVER_ID("hurricane") then
    CFG.BarberChairs = {

        { coords = vector4(344.131, -788.706, 29.3, 255.314) },
        { coords = vector4(344.460602, -787.448486, 29.3, 255.314) },
        { coords = vector4(345.677, -784.486, 29.3, 252.215) },
        { coords = vector4(346.104614, -783.152954, 29.3, 252.215) },
        { coords = vector4(341.127, -771.460, 29.3, 162.060) },
        { coords = vector4(343.124908, -772.106873, 29.3, 162.060) },
        { coords = vector4(346.645020, -773.246521, 29.3, 162.060) },
        { coords = vector4(348.612122, -773.988525, 29.3, 162.060) },
    }

    CFG.BasketSocietyPercentage = 50
    CFG.UseAutomaticPaymentSystem = false
elseif CHECK_SERVER_ID("unity_legacy") then
    CFG.BarberChairs = {

        { coords = vector4(-812.747925, -181.0, 37.55, 390.0) },
        { coords = vector4(-814.48, -182.0, 37.55, 390.0) },
        { coords = vector4(-816.212036, -183.0, 37.55, 390.0) },
        { coords = vector4(-817.944092, -184.0, 37.55, 390.0) },

        { coords = vector4(-1284.29, -1119.0, 7.02, 183.0) },
        { coords = vector4(-1282.792114, -1118.921509, 7.02, 183.0) },
        { coords = vector4(-1281.294189, -1118.843018, 7.02, 183.0) },
    }

    CFG.BasketSocietyPercentage = 50
    CFG.UseAutomaticPaymentSystem = true
else
    CFG.BarberChairs = {

        { coords = vector4(1933.99, 3729.88, 32.85, 300.51) },
        { coords = vector4(1933.228516, 3731.172119, 32.85, 300.51) },
        { coords = vector4(1932.466919, 3732.464600, 32.85, 300.51) },

        { coords = vector4(-1284.29, -1119.0, 7.02, 183.0) },
        { coords = vector4(-1282.792114, -1118.921509, 7.02, 183.0) },
        { coords = vector4(-1281.294189, -1118.843018, 7.02, 183.0) },

        { coords = vector4(1700.931762, 2574.533691, 45.908069, -97.194610) },
        { coords = vector4(1699.350952, 2574.503417, 45.908069, -111.861167) },
        { coords = vector4(1698.095458, 2574.685302, 45.908069, -178.073211) },
        { coords = vector4(1696.541381, 2574.742919, 45.908069, -148.341537) },
        { coords = vector4(1695.160278, 2574.693359, 45.908069, -178.073211) },
    }

    CFG.BasketSocietyPercentage = 50
    CFG.UseAutomaticPaymentSystem = true
end

SetSchemaCFG('barber', CFG)