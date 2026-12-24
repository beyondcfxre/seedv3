--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.HeistYacht = {
    ipl = {
        "hei_yacht_heist",
        "hei_yacht_heist_bar",
        "hei_yacht_heist_bar_lod",
        "hei_yacht_heist_bedrm",
        "hei_yacht_heist_bedrm_lod",
        "hei_yacht_heist_bridge",
        "hei_yacht_heist_bridge_lod",
        "hei_yacht_heist_enginrm",
        "hei_yacht_heist_enginrm_lod",
        "hei_yacht_heist_lod",
        "hei_yacht_heist_lounge",
        "hei_yacht_heist_lounge_lod",
        "hei_yacht_heist_slod"
    },
    Enable = function(state) m.EnableIpl(m.HeistYacht.ipl, state) end,
    Water = {
        modelHash = GetHashKey("apa_mp_apa_yacht_jacuzzi_ripple1"),

        Enable = function(state)
            local handle = GetClosestObjectOfType(-2023.773, -1038.0, 5.40, 5.0, m.HeistYacht.Water.modelHash, false, false, false)

            if state then
                if handle == 0 then
                    RequestModel(m.HeistYacht.Water.modelHash)
                    while not HasModelLoaded(m.HeistYacht.Water.modelHash) do
                        Wait(0)
                    end
        
                    local water = CreateObjectNoOffset(m.HeistYacht.Water.modelHash, -2023.773, -1038.0, 5.40, false, false, false)
                    SetEntityAsMissionEntity(water, false, false)
                end
            else
                if handle ~= 0 then
                    SetEntityAsMissionEntity(handle, false, false)
                    DeleteEntity(handle)
                end
            end
        end
    },
    LoadDefault = function()
        m.HeistYacht.Enable(true)
    end
}
