--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

if MAP == 'ninja' then
    CFG.TextScreens = {}
elseif MAP == 'london' then
    CFG.TextScreens = {}
else
    CFG.TextScreens = {
        {
            Coords = vector3(-831.23, -126.96, 28.98),
            Text = "~o~Bienvenue~s~ sur ~r~" .. SERVER_NAME .. "~s~ !\nPasse un ~g~agréable~s~ moment parmi nous !",
            Size = 0.7,
            Font = 0,
            MaxDistance = 10
        },
        {
            Coords = vector3(-829.16, -106.81, 28.99),
            Text = "Noublie pas de rejoindre notre discord !\n~b~discord.gg/" .. GetConvar('discord_invite', 'invalid') .. "~s~",
            OpenLink = { text = "Rejoindre le discord", url = "https://discord.gg/" .. GetConvar('discord_invite', 'invalid') },
            Size = 0.7,
            Font = 0,
            MaxDistance = 10
        }
    }
end

Modules.Get("world_textscreens"):CFG(CFG)