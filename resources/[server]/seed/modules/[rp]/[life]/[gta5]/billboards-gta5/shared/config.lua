--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('billboards-gta5')

local CFG = {}

CFG.drawDistance = 400.0

CFG.pricePerFacePerDay = 1000
CFG.maxReservationDays = 7

CFG.textureQualityFactor = 0.7

CFG.Errors = {
    [0x1] = i18n('generic_error'),
    [0x2] = i18n('not_enough_perms'),
    [0x3] = i18n('invalid_input'),
}

CFG.models = {
    rcore_billboard_01 = {
        camPos = vec3(10.0, -30.0, 28.0),
        size = {
            w = 865,
            h = 295
        },
        faces = {
            {
                offsetPos = vec3(5.3, 2.3, 21.38),
                offsetNormal = vec3(-0.086870148777962, 0.99621969461441, -9.2348855105229e-05)
            },
            {
                offsetPos = vec3(5.3, -2.27, 21.38),
                offsetNormal = vec3(-0.086287885904312, -0.99627029895782, 3.2936768548097e-05)
            }
        }
    },
    rcore_billboard_02 = {
        camPos = vec3(-7.0, -25.0, 30.0),
        size = {
            w = 710,
            h = 295
        },
        faces = {
            {
                offsetPos = vec3(-0.36293035745621, -1.7812992334366, 21.13),
                offsetNormal = vec3(-0.087173655629158, -0.99619311094284, 6.2039866861596e-06)
            },
            {
                offsetPos = vec3(-0.45811158418655, 1.6393047571182, 21.13),
                offsetNormal = vec3(-0.087152503430843, 0.99619501829147, -1.6211365618801e-06)
            }
        }
    },
    rcore_billboard_03 = {
        camPos = vec3(0.0, -25.0, 20.0),
        size = {
            w = 750,
            h = 290
        },
        faces = {
            {
                offsetPos = vec3(9.2241487503052, -0.64406228065491, 15.0),
                offsetNormal = vec3(2.1969311703174e-08, -1.0, -9.7519699428358e-15)
            }
        }
    },
    rcore_billboard_04 = {
        camPos = vec3(0.0, -25.0, 20.0),
        size = {
            w = 735,
            h = 345
        },
        faces = {
            {
                offsetPos = vec3(-3.9512240886688, -0.55659806728363, 15.02),
                offsetNormal = vec3(2.3187847546069e-05, -1.0, -2.1619197543288e-09)
            }
        }
    },
    rcore_billboard_05 = {
        camPos = vec3(0.0, -25.0, 22.0),
        size = {
            w = 660,
            h = 300
        },
        faces = {
            {
                offsetPos = vec3(-5.61, -0.89693576097488, 17.12),
                offsetNormal = vec3(-1.5560377505608e-05, -1.0, 0.0)
            }
        },
    },
    rcore_billboard_06 = {
        camPos = vec3(-12.0, 4.0, 12.0),
        size = {
            w = 490,
            h = 190
        },
        faces = {
            {
                offsetPos = vec3(0.59717309474945, -0.071832083165646, 9.55),
                offsetNormal = vec3(-1.0000001192093, -4.9246689741267e-05, 0.0)
            },
            {
                offsetPos = vec3(2.2165110111237, -0.0023842602968216, 9.55),
                offsetNormal = vec3(1.0000001192093, 4.9246689741267e-05, -3.2078691702964e-08)
            }
        },
    },
    rcore_billboard_08 = {
        camPos = vec3(-12.0, 4.0, 12.0),
        size = {
            w = 530,
            h = 190
        },
        faces = {
            {
                offsetPos = vec3(-6.2477998733521, -1.4155451059341, 12.940391540527),
                offsetNormal = vec3(1.5851241187192e-05, -1.0, 1.1216468726039e-11)
            }
        },
    },
    rcore_billboard_09 = {
        camPos = vec3(10.0, 20.0, 15.0),
        size = {
            w = 700,
            h = 270
        },
        faces = {
            {
                offsetPos = vec3(1.4512249231339, 2.254691362381, 10.2),
                offsetNormal = vec3(0.28157284855843, 0.95953983068466, 1.191764476971e-05)
            },
            {
                offsetPos = vec3(0.86334878206253, -2.4183316230774, 10.2),
                offsetNormal = vec3(6.5118229031214e-07, -1.0, -0.0)
            }
        },
    },
    rcore_billboard_10 = {
        camPos = vec3(5.0, -20.0, 10.0),
        size = {
            w = 600,
            h = 220
        },
        faces = {
            {
                offsetPos = vec3(0.004638671875, -1.79248046875, 4.7557849884033),
                offsetNormal = vec3(1.947071837094e-07, -1.0, 0.0)
            }
        },
    },
    rcore_billboard_11 = {
        camPos = vec3(5.0, 25.0, 17.0),
        size = {
            w = 1010,
            h = 370
        },
        faces = {
            {
                offsetPos = vec3(0.095170915126801, 1.4106504917145, 13.0),
                offsetNormal = vec3(1.4602953513076e-07, 1.0, 0.0)
            },
            {
                offsetPos = vec3(0.040755815804005, -0.21773490309715, 13.0),
                offsetNormal = vec3(2.0079858586541e-05, -1.0, 4.9715292993469e-10)
            }
        },
    },
    rcore_hayes_billboard_01 = {
        camPos = vec3(5.0, 25.0, 17.0),
        size = {
            w = 550,
            h = 290
        },
        faces = {
            {
                offsetPos = vec3(1.3123037815094, 0.38409146666527, 5.4),
                offsetNormal = vec3(0.96823883056641, 0.25002729892731, -8.4750304552017e-08)
            }
        },
    },
    rcore_vanillaunicorn_billboard_03 = {
        camPos = vec3(5.0, -15.0, 4.0),
        size = {
            w = 550,
            h = 280
        },
        faces = {
            {
                offsetPos = vec3(-0.013896996155381, -0.12, 0.0),
                offsetNormal = vec3(8.0079013287104e-07, -1.0, 0.0)
            }
        },
    },
}

m:CFG(CFG)
