--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzWorkshop = {
    interiorId = 306433,

    Hacking = {
        og = {
            "set_vault_door",
            "set_hacking_usb",
            "set_vault_hacking_og"
        },
        haviland = {
            "set_vault_door",
            "set_hacking_usb",
            "set_vault_hacking_haviland"
        },
        angel = {
            "set_vault_door",
            "set_hacking_usb",
            "set_vault_hacking_angel"
        },

        Set = function(assistant, refresh)
            m.KortzWorkshop.Hacking.Clear(refresh)

            m.SetIplPropState(m.KortzWorkshop.interiorId, assistant, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.KortzWorkshop.interiorId, {
                m.KortzWorkshop.Hacking.angel,
                m.KortzWorkshop.Hacking.haviland,
                m.KortzWorkshop.Hacking.og
            }, false, refresh)
        end
    },

    Chairs = {
        easel = "set_chair_easel",
        desk = "set_chair_desk",

        Enable = function(chair, state, refresh)
            m.SetIplPropState(m.KortzWorkshop.interiorId, chair, state, refresh)
        end
    },

    Details = {
        card = "set_card",
        drills = "set_drills",
        cutter = "set_glass_cutter",
        hacking = "set_hacking",
        hazmat = "set_hazmat",
        suits = "set_mail_suits",
        militaryWeapons = "set_military_weapons",
        stealthWeapons = "set_stealth_weapons",
        streetWeapons = "set_street_weapons",
        tactical = "set_tactical",
        thermite = "set_thermite",
        tracker = "set_tracker",
        manholeKey = "set_manhole",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.KortzWorkshop.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.KortzWorkshop.Hacking.Set(m.KortzWorkshop.Hacking.angel, false)
        m.KortzWorkshop.Chairs.Enable(m.KortzWorkshop.Chairs.easel, true, false)

        m.KortzWorkshop.Details.Enable(m.KortzWorkshop.Details.hazmat, true, false)
        m.KortzWorkshop.Details.Enable(m.KortzWorkshop.Details.drills, true, false)

        RefreshInterior(m.KortzWorkshop.interiorId)
    end
}