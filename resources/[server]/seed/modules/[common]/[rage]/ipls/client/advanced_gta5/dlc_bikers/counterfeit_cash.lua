--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerCounterfeit = {
    interiorId = 247809,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_5_biker_dlc_int_ware04_milo",
            Load = function() m.EnableIpl(m.BikerCounterfeit.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerCounterfeit.Ipl.Interior.ipl, false) end
        },
    },
    Printer = {
        none = "",
        basic = "counterfeit_standard_equip_no_prod", basicProd = "counterfeit_standard_equip",
        upgrade = "counterfeit_upgrade_equip_no_prod", upgradeProd = "counterfeit_upgrade_equip",
        Set = function(printer, refresh)
            m.BikerCounterfeit.Printer.Clear(false)
            if printer ~= "" then
                m.SetIplPropState(m.BikerCounterfeit.interiorId, printer, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCounterfeit.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Printer.basic, m.BikerCounterfeit.Printer.basicProd, m.BikerCounterfeit.Printer.upgrade, m.BikerCounterfeit.Printer.upgradeProd}, false, refresh)
        end
    },
    Security = {
        basic = "counterfeit_low_security", upgrade = "counterfeit_security",
        Set = function(security, refresh)
            m.BikerCounterfeit.Security.Clear(false)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, security, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Security.basic, m.BikerCounterfeit.Security.upgrade}, false, refresh)
        end
    },
    Dryer1 = {
        none = "", on = "dryera_on", off = "dryera_off", open = "dryera_open",
        Set = function(dryer, refresh)
            m.BikerCounterfeit.Dryer1.Clear(false)
            if dryer ~= "" then
                m.SetIplPropState(m.BikerCounterfeit.interiorId, dryer, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCounterfeit.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Dryer1.on, m.BikerCounterfeit.Dryer1.off, m.BikerCounterfeit.Dryer1.open}, false, refresh)
        end
    },
    Dryer2 = {
        none = "", on = "dryerb_on", off = "dryerb_off", open = "dryerb_open",
        Set = function(dryer, refresh)
            m.BikerCounterfeit.Dryer2.Clear(false)
            if dryer ~= "" then
                m.SetIplPropState(m.BikerCounterfeit.interiorId, dryer, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCounterfeit.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Dryer2.on, m.BikerCounterfeit.Dryer2.off, m.BikerCounterfeit.Dryer2.open}, false, refresh)
        end
    },
    Dryer3 = {
        none = "", on = "dryerc_on", off = "dryerc_off", open = "dryerc_open",
        Set = function(dryer, refresh)
            m.BikerCounterfeit.Dryer3.Clear(false)
            if dryer ~= "" then
                m.SetIplPropState(m.BikerCounterfeit.interiorId, dryer, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCounterfeit.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Dryer3.on, m.BikerCounterfeit.Dryer3.off, m.BikerCounterfeit.Dryer3.open}, false, refresh)
        end
    },
    Dryer4 = {
        none = "", on = "dryerd_on", off = "dryerd_off", open = "dryerd_open",
        Set = function(dryer, refresh)
            m.BikerCounterfeit.Dryer4.Clear(false)
            if dryer ~= "" then
                m.SetIplPropState(m.BikerCounterfeit.interiorId, dryer, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCounterfeit.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, {m.BikerCounterfeit.Dryer4.on, m.BikerCounterfeit.Dryer4.off, m.BikerCounterfeit.Dryer4.open}, false, refresh)
        end
    },
    Details = {
        Cash10 = {
            A = "counterfeit_cashpile10a", B = "counterfeit_cashpile10b",
            C = "counterfeit_cashpile10c", D = "counterfeit_cashpile10d",
        },
        Cash20 = {
            A = "counterfeit_cashpile20a", B = "counterfeit_cashpile20b",
            C = "counterfeit_cashpile20c", D = "counterfeit_cashpile20d",
        },
        Cash100 = {
            A = "counterfeit_cashpile100a", B = "counterfeit_cashpile100b",
            C = "counterfeit_cashpile100c", D = "counterfeit_cashpile100d",
        },
        chairs = "special_chairs",
        cutter = "money_cutter",
        furnitures = "counterfeit_setup",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.BikerCounterfeit.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.BikerCounterfeit.Ipl.Interior.Load()
        m.BikerCounterfeit.Printer.Set(m.BikerCounterfeit.Printer.basicProd)
        m.BikerCounterfeit.Security.Set(m.BikerCounterfeit.Security.upgrade)
        m.BikerCounterfeit.Dryer1.Set(m.BikerCounterfeit.Dryer1.open)
        m.BikerCounterfeit.Dryer2.Set(m.BikerCounterfeit.Dryer2.on)
        m.BikerCounterfeit.Dryer3.Set(m.BikerCounterfeit.Dryer3.on)
        m.BikerCounterfeit.Dryer4.Set(m.BikerCounterfeit.Dryer4.on)
        m.BikerCounterfeit.Details.Enable(m.BikerCounterfeit.Details.cutter, true)
        m.BikerCounterfeit.Details.Enable(m.BikerCounterfeit.Details.furnitures, true)

        m.BikerCounterfeit.Details.Enable(m.BikerCounterfeit.Details.Cash100, true)


        RefreshInterior(m.BikerCounterfeit.interiorId)
    end
}
