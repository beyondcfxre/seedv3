--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if MAP == 'gta5' then
    E.POB = {
        Other = 0,
        LosSantos = 1,
        SandyShores = 2,
        PaletoBay = 3,
        CayoPerico = 4,
        Roxwood = 5
    }

    E.POB_NUM = 6
    E.POB_DEFAULT = E.POB.LosSantos
elseif MAP == 'rdr3' then
    E.POB = {
        Other = 0,
        Ambarino = 1,
        Lemoyne = 2,
        NewAustin = 3,
        NewHanover = 4,
        WestElizabeth = 5
    }

    E.POB_NUM = 6
    E.POB_DEFAULT = E.POB.Ambarino
elseif MAP == 'london' then
    E.POB = {
        Other = 0,
        London = 1
    }

    E.POB_NUM = 2
    E.POB_DEFAULT = E.POB.London
elseif MAP == 'ninja' then
    E.POB = {
        Other = 0,
        Konoha = 1,
        Suna = 2
    }

    E.POB_NUM = 3
    E.POB_DEFAULT = E.POB.Konoha
end