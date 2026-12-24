--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.GunrunningBunker = {
    interiorId = 258561,
    Ipl = {
        Interior = {
            ipl = "gr_grdlc_interior_placement_interior_1_grdlc_int_02_milo_",
            Load = function() m.EnableIpl(m.GunrunningBunker.Ipl.Interior.ipl, true) end,

            Remove = function() m.EnableIpl(m.GunrunningBunker.Ipl.Interior.ipl, false) end
        },
    
        Exterior = {
            ipl = {
                "gr_case0_bunkerclosed",
                "gr_case1_bunkerclosed",
                "gr_case2_bunkerclosed",
                "gr_case3_bunkerclosed",
                "gr_case4_bunkerclosed",
                "gr_case5_bunkerclosed",
                "gr_case6_bunkerclosed",
                "gr_case7_bunkerclosed",
                "gr_case9_bunkerclosed",
                "gr_case10_bunkerclosed",
                "gr_case11_bunkerclosed"
            },
            Load = function() m.EnableIpl(m.GunrunningBunker.Ipl.Exterior.ipl, true) end,

            Remove = function() m.EnableIpl(m.GunrunningBunker.Ipl.Exterior.ipl, false) end
        }
    },

    Style = {
        default = "Bunker_Style_A", blue = "Bunker_Style_B", yellow = "Bunker_Style_C",

        Set = function(style, refresh)
            m.GunrunningBunker.Style.Clear(false)
            m.SetIplPropState(m.GunrunningBunker.interiorId, style, true, refresh)
        end,

        Clear = function(refresh) m.SetIplPropState(m.GunrunningBunker.interiorId, {m.GunrunningBunker.Style.default, m.GunrunningBunker.Style.blue, m.GunrunningBunker.Style.yellow}, false, refresh) end
    },

    Tier = {
        default = "standard_bunker_set", upgrade = "upgrade_bunker_set",

        Set = function(tier, refresh)
            m.GunrunningBunker.Tier.Clear(false)
            m.SetIplPropState(m.GunrunningBunker.interiorId, tier, true, refresh)
        end,

        Clear = function(refresh) m.SetIplPropState(m.GunrunningBunker.interiorId, {m.GunrunningBunker.Tier.default, m.GunrunningBunker.Tier.upgrade}, false, refresh) end
    },

    Security = {
        noEntryGate = "", default = "standard_security_set", upgrade = "security_upgrade",

        Set = function(security, refresh)
            m.GunrunningBunker.Security.Clear(false)
            if security ~= "" then
                m.SetIplPropState(m.GunrunningBunker.interiorId, security, true, refresh)
            else
                if refresh then RefreshInterior(m.GunrunningBunker.interiorId) end
            end
        end,

        Clear = function(refresh) m.SetIplPropState(m.GunrunningBunker.interiorId, {m.GunrunningBunker.Security.default, m.GunrunningBunker.Security.upgrade}, false, refresh) end
    },

    Details = {
        office = "Office_Upgrade_set",
        officeLocked = "Office_blocker_set",
        locker = "gun_locker_upgrade",
        rangeLights = "gun_range_lights",
        rangeWall = "gun_wall_blocker",
        rangeLocked = "gun_range_blocker_set",
        schematics = "Gun_schematic_set",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.GunrunningBunker.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.GunrunningBunker.Ipl.Exterior.Load()

    end
}
