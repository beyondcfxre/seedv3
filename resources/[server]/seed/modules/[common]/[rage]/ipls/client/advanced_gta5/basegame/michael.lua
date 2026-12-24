--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Michael = {
    interiorId = 166657,
    garageId = 166401,
    Style = {
        normal = {"V_Michael_bed_tidy", "V_Michael_M_items", "V_Michael_D_items", "V_Michael_S_items", "V_Michael_L_Items"},
        moved = {"V_Michael_bed_Messy", "V_Michael_M_moved", "V_Michael_D_Moved", "V_Michael_L_Moved", "V_Michael_S_items_swap", "V_Michael_M_items_swap"},
        Set = function(style, refresh)
            m.Michael.Style.Clear(false)
            m.SetIplPropState(m.Michael.interiorId, style, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Michael.interiorId, {m.Michael.Style.normal, m.Michael.Style.moved}, false, refresh) end
    },
    Bed = {
        tidy = "V_Michael_bed_tidy", messy = "V_Michael_bed_Messy",
        Set = function(bed, refresh)
            m.Michael.Bed.Clear(false)
            m.SetIplPropState(m.Michael.interiorId, bed, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Michael.interiorId, {m.Michael.Bed.tidy, m.Michael.Bed.messy}, false, refresh) end
    },
    Garage = {
        scuba = "V_Michael_Scuba",
        Enable = function(scuba, state, refresh) m.SetIplPropState(m.Michael.garageId, scuba, state, refresh) end
    },
    Details = {
        moviePoster = "Michael_premier",
        fameShamePoste = "V_Michael_FameShame",
        planeTicket = "V_Michael_plane_ticket",
        spyGlasses = "V_Michael_JewelHeist",
        bugershot = "burgershot_yoga",

        Enable = function(details, state, refresh) m.SetIplPropState(m.Michael.interiorId, details, state, refresh) end
    },

    LoadDefault = function()
        m.Michael.Garage.Enable(m.Michael.Garage.scuba, false, true)
        m.Michael.Style.Set(m.Michael.Style.normal)
        m.Michael.Bed.Set(m.Michael.Bed.tidy)
        m.Michael.Details.Enable(m.Michael.Details.moviePoster, false)
        m.Michael.Details.Enable(m.Michael.Details.fameShamePoste, false)
        m.Michael.Details.Enable(m.Michael.Details.spyGlasses, false)
        m.Michael.Details.Enable(m.Michael.Details.planeTicket, false)
        m.Michael.Details.Enable(m.Michael.Details.bugershot, false)
        RefreshInterior(m.Michael.interiorId)
    end
}
