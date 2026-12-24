--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Blip = {
    sprite = 778,
    name = i18n('driving_school')
}

CFG.InstructorBlip = {
    sprite = 280,
    scale = 0.7,
    name = i18nU('instructor')
}

if MAP == 'london' then
    CFG.DrivingSchools = {
        { ped = { coords = vector4(819.578, 356.840, 4.311, -132.20), model = 'A_M_Y_BevHills_02' } }
    }

    CFG.DrivingLicenses = {
        ['car'] = {
            label = i18nU('car'),
            price = 3000,
            vehicle = { model = 'asterope', coords = vector4(804.077, 346.992, 4.313, -133.15 ) },
            instructor = { model = 'A_M_M_Skidrow_01', coords = vector4(811.914, 348.815, 4.312, -173.24) },
            path = {
                { coords = vector3(824.282, 345.246, 4.406), maxSpeed = 50.0 },
                { coords = vector3(838.681, 364.217, 4.306), maxSpeed = 50.0 },
                { coords = vector3(974.241, 462.168, 4.295), maxSpeed = 50.0 },
                { coords = vector3(1005.404, 610.074, 4.293), maxSpeed = 50.0 },
                { coords = vector3(992.211, 724.018, 4.294), maxSpeed = 50.0 },
                { coords = vector3(860.003, 691.143, 6.709), maxSpeed = 50.0 },
                { coords = vector3(817.232, 675.751, 7.291), maxSpeed = 50.0 },
                { coords = vector3(564.121, 617.147, 5.450), maxSpeed = 100.0 },
                { coords = vector3(184.489, 565.761, 5.450), maxSpeed = 100.0 },
                { coords = vector3(-239.492, 508.491, 5.451), maxSpeed = 100.0 },
                { coords = vector3(-416.052, 495.378, 5.039), maxSpeed = 50.0 },
                { coords = vector3(-530.499, 477.768, 5.223), maxSpeed = 50.0 },
                { coords = vector3(-527.959, 400.266, 5.181), maxSpeed = 50.0 },
                { coords = vector3(-437.910, 400.935, 5.000), maxSpeed = 50.0 },
                { coords = vector3(-391.353, 321.419, 4.946), maxSpeed = 50.0 },
                { coords = vector3(-303.211, 160.820, 4.790), maxSpeed = 50.0 },
                { coords = vector3(-228.877, -4.746, 4.618), maxSpeed = 50.0 },
                { coords = vector3(-169.525, -26.181, 5.553), maxSpeed = 50.0 },
                { coords = vector3(653.199, 120.508, 4.334), maxSpeed =  100.0 },
                { coords = vector3(763.822, 340.340, 4.311), maxSpeed =  50.0 },
                { coords = vector3(794.877, 353.045, 4.314), maxSpeed =  50.0 }
            }
        },
        ['bike'] = {
            label = i18nU('bike'),
            price = 2000,
            vehicle = { model = 'akuma', coords = vector4(804.077, 346.992, 4.313, -133.15 ) },
            instructor = { model = 'U_M_Y_SBike', coords = vector4(811.914, 348.815, 4.312, -173.24) },
            path = {
                { coords = vector3(824.282, 345.246, 4.406), maxSpeed = 50.0 },
                { coords = vector3(838.681, 364.217, 4.306), maxSpeed = 50.0 },
                { coords = vector3(974.241, 462.168, 4.295), maxSpeed = 50.0 },
                { coords = vector3(1005.404, 610.074, 4.293), maxSpeed = 50.0 },
                { coords = vector3(992.211, 724.018, 4.294), maxSpeed = 50.0 },
                { coords = vector3(860.003, 691.143, 6.709), maxSpeed = 50.0 },
                { coords = vector3(817.232, 675.751, 7.291), maxSpeed = 100.0 },
                { coords = vector3(564.121, 617.147, 5.450), maxSpeed = 100.0 },
                { coords = vector3(184.489, 565.761, 5.450), maxSpeed = 100.0 },
                { coords = vector3(-239.492, 508.491, 5.451), maxSpeed = 100.0 },
                { coords = vector3(-416.052, 495.378, 5.039), maxSpeed = 50.0 },
                { coords = vector3(-530.499, 477.768, 5.223), maxSpeed = 50.0 },
                { coords = vector3(-527.959, 400.266, 5.181), maxSpeed = 50.0 },
                { coords = vector3(-437.910, 400.935, 5.000), maxSpeed = 50.0 },
                { coords = vector3(-391.353, 321.419, 4.946), maxSpeed = 50.0 },
                { coords = vector3(-303.211, 160.820, 4.790), maxSpeed = 50.0 },
                { coords = vector3(-228.877, -4.746, 4.618), maxSpeed = 50.0 },
                { coords = vector3(-169.525, -26.181, 5.553), maxSpeed = 50.0 },
                { coords = vector3(653.199, 120.508, 4.334), maxSpeed =  100.0 },
                { coords = vector3(763.822, 340.340, 4.311), maxSpeed =  50.0 },
                { coords = vector3(794.877, 353.045, 4.314), maxSpeed =  50.0 }
            }
        },
        ['truck'] = {
            label = i18nU('truck'),
            price = 5000,
            vehicle = { model = 'benson', coords = vector4(804.077, 346.992, 4.313, -133.15 ) },
            instructor = { model = 'S_M_M_Trucker_01', coords = vector4(811.914, 348.815, 4.312, -173.24) },
            path = {
                { coords = vector3(824.282, 345.246, 4.406), maxSpeed = 50.0 },
                { coords = vector3(838.681, 364.217, 4.306), maxSpeed = 50.0 },
                { coords = vector3(974.241, 462.168, 4.295), maxSpeed = 50.0 },
                { coords = vector3(1005.404, 610.074, 4.293), maxSpeed = 50.0 },
                { coords = vector3(992.211, 724.018, 4.294), maxSpeed = 50.0 },
                { coords = vector3(860.003, 691.143, 6.709), maxSpeed = 50.0 },
                { coords = vector3(817.232, 675.751, 7.291), maxSpeed = 100.0 },
                { coords = vector3(564.121, 617.147, 5.450), maxSpeed = 100.0 },
                { coords = vector3(184.489, 565.761, 5.450), maxSpeed = 100.0 },
                { coords = vector3(-239.492, 508.491, 5.451), maxSpeed = 100.0 },
                { coords = vector3(-416.052, 495.378, 5.039), maxSpeed = 50.0 },
                { coords = vector3(-530.499, 477.768, 5.223), maxSpeed = 50.0 },
                { coords = vector3(-527.959, 400.266, 5.181), maxSpeed = 50.0 },
                { coords = vector3(-437.910, 400.935, 5.000), maxSpeed = 50.0 },
                { coords = vector3(-391.353, 321.419, 4.946), maxSpeed = 50.0 },
                { coords = vector3(-303.211, 160.820, 4.790), maxSpeed = 50.0 },
                { coords = vector3(-228.877, -4.746, 4.618), maxSpeed = 50.0 },
                { coords = vector3(-169.525, -26.181, 5.553), maxSpeed = 50.0 },
                { coords = vector3(653.199, 120.508, 4.334), maxSpeed =  100.0 },
                { coords = vector3(763.822, 340.340, 4.311), maxSpeed =  50.0 },
                { coords = vector3(794.877, 353.045, 4.314), maxSpeed =  50.0 }
            }
        },
    }
else
    CFG.DrivingSchools = {
        { ped = { coords = vector4(228.060, 374.060, 105.110, 160.050), model = 'A_M_Y_BevHills_02' } }
    }

    CFG.DrivingLicenses = {
        ['car'] = {
            label = i18nU('car'),
            price = 3000,
            vehicle = { model = 'asterope', coords = vector4(213.699, 388.540, 106.849, 173.839) },
            instructor = { model = 'A_M_M_Skidrow_01', coords = vector4(221.300, 390.350, 105.750, -167.060) },
            path = {
                { coords = vector3(198.820, 375.180, 106.51), maxSpeed = 50.0 },
                { coords = vector3(208.544, 222.182, 104.119), maxSpeed = 50.0 },
                { coords = vector3(61.673, 251.842, 108.163), maxSpeed = 50.0 },
                { coords = vector3(-200.168, 263.878, 90.660), maxSpeed = 50.0 },
                { coords = vector3(-228.148, 144.933, 68.672), maxSpeed = 50.0 },
                { coords = vector3(-255.070, -20.637, 48.116), maxSpeed = 50.0 },
                { coords = vector3(-100.247, -103.210, 56.226), maxSpeed = 50.0 },
                { coords = vector3(211.449, 382.089, 105.959), maxSpeed = 50.0 }
            }
        },
        ['bike'] = {
            label = i18nU('bike'),
            price = 2000,
            vehicle = { model = 'akuma', coords = vector4(213.699, 388.540, 106.849, 173.839) },
            instructor = { model = 'U_M_Y_SBike', coords = vector4(221.300, 390.350, 105.750, -167.060) },
            path = {
                { coords = vector3(198.820, 375.180, 106.51), maxSpeed = 50.0 },
                { coords = vector3(208.544, 222.182, 104.119), maxSpeed = 50.0 },
                { coords = vector3(61.673, 251.842, 108.163), maxSpeed = 50.0 },
                { coords = vector3(-200.168, 263.878, 90.660), maxSpeed = 50.0 },
                { coords = vector3(-228.148, 144.933, 68.672), maxSpeed = 50.0 },
                { coords = vector3(-255.070, -20.637, 48.116), maxSpeed = 50.0 },
                { coords = vector3(-100.247, -103.210, 56.226), maxSpeed = 50.0 },
                { coords = vector3(211.449, 382.089, 105.959), maxSpeed = 50.0 }
            }
        },
        ['truck'] = {
            label = i18nU('truck'),
            price = 5000,
            vehicle = { model = 'benson', coords = vector4(213.550, 387.700, 106.849, 173.839) },
            instructor = { model = 'S_M_M_Trucker_01', coords = vector4(221.300, 390.350, 105.750, -167.060) },
            path = {
                { coords = vector3(198.820, 375.180, 106.51), maxSpeed = 50.0 },
                { coords = vector3(208.544, 222.182, 104.119), maxSpeed = 50.0 },
                { coords = vector3(61.673, 251.842, 108.163), maxSpeed = 50.0 },
                { coords = vector3(-200.168, 263.878, 90.660), maxSpeed = 50.0 },
                { coords = vector3(-228.148, 144.933, 68.672), maxSpeed = 50.0 },
                { coords = vector3(-255.070, -20.637, 48.116), maxSpeed = 50.0 },
                { coords = vector3(-100.247, -103.210, 56.226), maxSpeed = 50.0 },
                { coords = vector3(211.449, 382.089, 105.959), maxSpeed = 50.0 }
            }
        },
    }
end

CFG.MaxErrors = 6
CFG.StallingChance = 1
CFG.TimeToRestart = 3
CFG.SpeedTolerance = 5.0

Modules.Get('driving-school-gta5'):CFG(CFG)