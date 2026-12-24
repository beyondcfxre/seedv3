--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

NpcCoords = vec4(1837.587, 3155.224, 44.818, 252.022)

Teams = {
    {
        label = i18nU("red"),
        color = "#dc1e1e",
        spawns = {
            vec4(1877.484, 3158.766, 46.103, 220.0),
            vec4(1873.480, 3154.964, 46.103, 220.0),
            vec4(1869.639, 3149.961, 46.102, 220.0),
            vec4(1865.490, 3146.293, 46.102, 220.0),
            vec4(1862.111, 3142.821, 46.101, 220.0),
            vec4(1858.923, 3139.514, 46.101, 220.0)
        }
    },
    {
        label = i18nU("blue"),
        color = "#1e5ae6",
        spawns = {
            vec4(1893.379, 3104.368, 46.104, 40.0),
            vec4(1898.099, 3107.198, 46.104, 40.0),
            vec4(1900.847, 3109.698, 46.104, 40.0),
            vec4(1904.271, 3112.913, 46.104, 40.0),
            vec4(1911.878, 3120.396, 46.104, 40.0),
            vec4(1887.008, 3095.367, 46.104, 40.0)
        }
    }
}

Outfits = {
    { model = "MP_M_Freemode_01", mask = 52, maskTexture = 0, kevlar = 1, kevlarTexture = 0 },
    { model = "MP_F_Freemode_01", mask = 52, maskTexture = 0, kevlar = 1, kevlarTexture = 0 }
}

RoundDuration = 3 * 60

Weapons = { "weapon_paintball", "weapon_destroyer", "weapon_destroyer2", "weapon_tarantula" }

MaxRounds = 3
