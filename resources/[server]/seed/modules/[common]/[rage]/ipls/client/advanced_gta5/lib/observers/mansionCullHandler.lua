--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

local _scanDelay = 1000

local _mansions = {
    {
        coords = vector3(543.852, 712.754, 201.0),
        ipl = "apa_ch2_04_mansion_generic"
    },
    {
        coords = vector3(-1630.434, 470.852, 128.0),
        ipl = "hei_ch1_06e_mansion_generic"
    },
    {
        coords = vector3(-2601.712, 1874.826, 166.0),
        ipl = "hei_ch1_09_mansion_generic"
    }
}

m:Thread(function()
    if not IsDlcPresent(`mp2026_01`) then
        return
    end

    while true do
        local PlayerCoords = CPlayer().Coords

        for i = 1, #_mansions do
            local mansion = _mansions[i]
            local close = #(PlayerCoords - mansion.coords) < 200

            m.EnableIpl(mansion.ipl, not close)
        end

        Wait(_scanDelay)
    end
end)
