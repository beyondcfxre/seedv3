--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("world_textscreens")
local CFG = m:CFG()

local target = Modules.Get("target")

m:OnStart(function()

    for i = 1, #CFG.TextScreens do
        local cfgTextscreen = CFG.TextScreens[i]

        if cfgTextscreen.OpenLink then
            local zone = target.Circle({ coords = cfgTextscreen.Coords - vec3(0.0, 0.0, 1.4), radius = 3.0 }, { mode = 'prompt' })

            zone:AddOption(cfgTextscreen.OpenLink.text):on('select', function()
                SEED.OpenUrl(cfgTextscreen.OpenLink.url)
            end)
        end
    end

    local NEAR_MARGIN <const> = 50.0
    local near, nearLen = {}, 0

    local wakeDraw = SEED.WakeThread(function()
        while nearLen > 0 do
            local PlayerCoords = CPlayer().Coords

            for i = 1, nearLen do
                local cfgTextscreen = near[i]
                if #(PlayerCoords - cfgTextscreen.Coords) < cfgTextscreen.MaxDistance then
                    GAME.DrawText3D(cfgTextscreen.Text, cfgTextscreen.Coords, cfgTextscreen.Size, cfgTextscreen.Font)
                end
            end

            Wait(0)
        end
    end)

    m:Thread(function()
        while true do
            local PlayerCoords = CPlayer().Coords
            local screens <const> = CFG.TextScreens

            nearLen = 0

            for i = 1, #screens do
                local cfgTextscreen = screens[i]
                if #(PlayerCoords - cfgTextscreen.Coords) < cfgTextscreen.MaxDistance + NEAR_MARGIN then
                    nearLen = nearLen + 1
                    near[nearLen] = cfgTextscreen
                end
            end

            if nearLen > 0 then
                wakeDraw()
            end

            Wait(500)
        end
    end)

end)