--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('failed-xmas-event-gta5')

m.eTEAMS = {
    ELF = 1,
    SNOWMAN = 2
}

m.OUTFITS = {
    [`mp_m_freemode_01`] = {
        [m.eTEAMS.ELF] = {
            mask = 0, maskTexture = 0,
            torso = 1, torsoTexture = 0,
            torso2 = 'Male_xmas:1', torso2Texture = 1,
            undershirt = 'Male_xmas:0', undershirtTexture = 1,
            legs = 'Male_xmas:0', legsTexture = 1,
            shoes = 'Male_xmas:0', shoesTexture = 0,
            decal = 0, decalTexture = 0,
            accessory = 0, accessoryTexture = 0
        },
        [m.eTEAMS.SNOWMAN] = {
            mask = 'mp_m_2023_02:0', maskTexture = 0,
            torso = 'mp_m_2023_02:0', torsoTexture = 0,
            torso2 = 'mp_m_2023_02:1', torso2Texture = 0,
            undershirt = 'mp_m_2023_02:1', undershirtTexture = 0,
            legs = 'mp_m_2023_02:1', legsTexture = 0,
            shoes = 13, shoesTexture = 0,
            decal = 0, decalTexture = 0,
            accessory = 'mp_m_2023_02:0', accessoryTexture = 0,
        }
    },
    [`mp_f_freemode_01`] = {
        [m.eTEAMS.ELF] = {
            torso = 1, torsoTexture = 0,
            torso2 = 'Female_xmas:1', torso2Texture = 1,
            undershirt = 'Female_xmas:0', undershirtTexture = 1,
            legs = 'Female_xmas:0', legsTexture = 1,
            shoes = 'Female_xmas:0', shoesTexture = 0,
            decal = 0, decalTexture = 0,
            accessory = 0, accessoryTexture = 0
        },
        [m.eTEAMS.SNOWMAN] = {
            mask = 'mp_f_2023_02:0', maskTexture = 0,
            torso = 'mp_f_2023_02:0', torsoTexture = 0,
            torso2 = 'mp_f_2023_02:1', torso2Texture = 0,
            undershirt = 'mp_f_2023_02:1', undershirtTexture = 0,
            legs = 'mp_f_2023_02:1', legsTexture = 0,
            shoes = 'Female_Apt01:0', shoesTexture = 0,
            decal = 0, decalTexture = 0,
            accessory = 'mp_f_2023_02:0', accessoryTexture = 0,
        }
    }
}