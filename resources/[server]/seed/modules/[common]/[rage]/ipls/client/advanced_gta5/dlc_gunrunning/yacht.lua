--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.GunrunningYacht = {
    ipl = {
        "gr_heist_yacht2",
        "gr_heist_yacht2_bar",
        "gr_heist_yacht2_bar_lod",
        "gr_heist_yacht2_bedrm",
        "gr_heist_yacht2_bedrm_lod",
        "gr_heist_yacht2_bridge",
        "gr_heist_yacht2_bridge_lod",
        "gr_heist_yacht2_enginrm",
        "gr_heist_yacht2_enginrm_lod",
        "gr_heist_yacht2_lod",
        "gr_heist_yacht2_lounge",
        "gr_heist_yacht2_lounge_lod",
        "gr_heist_yacht2_slod",
    },
    Enable = function(state) m.EnableIpl(m.GunrunningYacht.ipl, state) end,
    Water = {
        modelHash = GetHashKey("apa_mp_apa_yacht_jacuzzi_ripple1"),

        Enable = function(state)
            local handle = GetClosestObjectOfType(-1369.0, 6736.0, 5.40, 5.0, m.GunrunningYacht.Water.modelHash, false, false, false)

            if state then
                if handle == 0 then
                    RequestModel(m.GunrunningYacht.Water.modelHash)
                    while not HasModelLoaded(m.GunrunningYacht.Water.modelHash) do
                        Wait(0)
                    end

                    local water = CreateObjectNoOffset(m.GunrunningYacht.Water.modelHash, -1369.0, 6736.0, 5.40, false, false, false)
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
        m.GunrunningYacht.Enable(true)
    end
}
