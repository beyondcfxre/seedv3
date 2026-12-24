--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DiamondPenthouse = {
    interiorId = 274689,

    Ipl = {
        Interior = {
            ipl = "vw_casino_penthouse",
            Load = function()
                m.EnableIpl(m.DiamondPenthouse.Ipl.Interior.ipl, true)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, "Set_Pent_Tint_Shell", true, true)
            end,
            Remove = function() m.EnableIpl(m.DiamondPenthouse.Ipl.Interior.ipl, false) end
        }
    },
    Colors = {
        default = 0,
        sharp = 1,
        vibrant = 2,
        timeless = 3
    },
    Interior = {
        Walls = {
            SetColor = function(color, refresh)
                SetInteriorEntitySetColor(m.DiamondPenthouse.interiorId, "Set_Pent_Tint_Shell", color)
                if refresh then RefreshInterior(m.DiamondPenthouse.interiorId) end
            end
        },
        Pattern = {
            pattern01 = "Set_Pent_Pattern_01", pattern02 = "Set_Pent_Pattern_02", pattern03 = "Set_Pent_Pattern_03",
            pattern04 = "Set_Pent_Pattern_04", pattern05 = "Set_Pent_Pattern_05", pattern06 = "Set_Pent_Pattern_06",
            pattern07 = "Set_Pent_Pattern_07", pattern08 = "Set_Pent_Pattern_08", pattern09 = "Set_Pent_Pattern_09",
            Set = function(pattern, refresh)
                m.DiamondPenthouse.Interior.Pattern.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, pattern, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.Pattern) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end,
            SetColor = function(pattern, color, refresh)
                SetInteriorEntitySetColor(m.DiamondPenthouse.interiorId, pattern, color)
                if refresh then RefreshInterior(m.DiamondPenthouse.interiorId) end
            end
        },
        SpaBar = {
            open = "Set_Pent_Spa_Bar_Open", closed = "Set_Pent_Spa_Bar_Closed",
            Set = function(state, refresh)
                m.DiamondPenthouse.Interior.SpaBar.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, state, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.SpaBar) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        MediaBar = {
            open = "Set_Pent_Media_Bar_Open", closed = "Set_Pent_Media_Bar_Closed",
            Set = function(state, refresh)
                m.DiamondPenthouse.Interior.MediaBar.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, state, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.MediaBar) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        Dealer = {
            open = "Set_Pent_Dealer", closed = "Set_Pent_NoDealer",
            Set = function(state, refresh)
                m.DiamondPenthouse.Interior.Dealer.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, state, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.Dealer) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        Arcade = {
            none = "", retro = "Set_Pent_Arcade_Retro", modern = "Set_Pent_Arcade_Modern",
            Set = function(arcade, refresh)
                m.DiamondPenthouse.Interior.Arcade.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, arcade, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.Arcade) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        Clutter = {
            bar = "Set_Pent_Bar_Clutter", clutter01 = "Set_Pent_Clutter_01", clutter02 = "Set_Pent_Clutter_02", clutter03 = "Set_Pent_Clutter_03",
            Set = function(clutter, refresh)
                m.DiamondPenthouse.Interior.Clutter.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, clutter, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.Clutter) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        BarLight = {
            none = "", light0 = "set_pent_bar_light_0", light1 = "set_pent_bar_light_01", light2 = "set_pent_bar_light_02",
            Set = function(light, refresh)
                m.DiamondPenthouse.Interior.BarLight.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, light, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.BarLight) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        BarParty = {
            none = "", party0 = "set_pent_bar_party_0", party1 = "set_pent_bar_party_1", party2 = "set_pent_bar_party_2", partyafter = "set_pent_bar_party_after",
            Set = function(party, refresh)
                m.DiamondPenthouse.Interior.BarParty.Clear(false)
                m.SetIplPropState(m.DiamondPenthouse.interiorId, party, true, refresh)
            end,
            Clear = function(refresh)
                for key, value in pairs(m.DiamondPenthouse.Interior.BarParty) do
                    if type(value) == "string" then
                        m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                    end
                end
            end
        },
        Blockers = {
            Guest = {
                enabled = "Set_Pent_GUEST_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Guest.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Guest) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            Lounge = {
                enabled = "Set_Pent_LOUNGE_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Lounge.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Lounge) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            Office = {
                enabled = "Set_Pent_OFFICE_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Office.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Office) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            Cinema = {
                enabled = "Set_Pent_CINE_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Cinema.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Cinema) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            Spa = {
                enabled = "Set_Pent_SPA_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Spa.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Spa) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            Bar = {
                enabled = "Set_Pent_BAR_BLOCKER", disabled = "",
                Set = function(blocker, refresh)
                    m.DiamondPenthouse.Interior.Blockers.Bar.Clear(false)
                    m.SetIplPropState(m.DiamondPenthouse.interiorId, blocker, true, refresh)
                end,
                Clear = function(refresh)
                    for key, value in pairs(m.DiamondPenthouse.Interior.Blockers.Bar) do
                        if type(value) == "string" then
                            m.SetIplPropState(m.DiamondPenthouse.interiorId, value, false, refresh)
                        end
                    end
                end
            },
            EnableAllBlockers = function()
                m.DiamondPenthouse.Interior.Blockers.Bar.Set(m.DiamondPenthouse.Interior.Blockers.Bar.enabled)
                m.DiamondPenthouse.Interior.Blockers.Guest.Set(m.DiamondPenthouse.Interior.Blockers.Guest.enabled)
                m.DiamondPenthouse.Interior.Blockers.Spa.Set(m.DiamondPenthouse.Interior.Blockers.Spa.enabled)
                m.DiamondPenthouse.Interior.Blockers.Cinema.Set(m.DiamondPenthouse.Interior.Blockers.Cinema.enabled)
                m.DiamondPenthouse.Interior.Blockers.Lounge.Set(m.DiamondPenthouse.Interior.Blockers.Lounge.enabled)
                m.DiamondPenthouse.Interior.Blockers.Office.Set(m.DiamondPenthouse.Interior.Blockers.Office.enabled)
            end,
            DisableAllBlockers = function()
                m.DiamondPenthouse.Interior.Blockers.Bar.Set(m.DiamondPenthouse.Interior.Blockers.Bar.disabled)
                m.DiamondPenthouse.Interior.Blockers.Guest.Set(m.DiamondPenthouse.Interior.Blockers.Guest.disabled)
                m.DiamondPenthouse.Interior.Blockers.Spa.Set(m.DiamondPenthouse.Interior.Blockers.Spa.disabled)
                m.DiamondPenthouse.Interior.Blockers.Cinema.Set(m.DiamondPenthouse.Interior.Blockers.Cinema.disabled)
                m.DiamondPenthouse.Interior.Blockers.Lounge.Set(m.DiamondPenthouse.Interior.Blockers.Lounge.disabled)
                m.DiamondPenthouse.Interior.Blockers.Office.Set(m.DiamondPenthouse.Interior.Blockers.Office.disabled)
            end
        }
    },

    LoadDefault = function()
        local styleColor = m.DiamondPenthouse.Colors.sharp
        local stylePattern = m.DiamondPenthouse.Interior.Pattern.pattern01

        m.DiamondPenthouse.Ipl.Interior.Load()

        m.DiamondPenthouse.Interior.Walls.SetColor(styleColor)
        m.DiamondPenthouse.Interior.Pattern.Set(stylePattern)
        m.DiamondPenthouse.Interior.Pattern.SetColor(stylePattern, styleColor)

        m.DiamondPenthouse.Interior.SpaBar.Set(m.DiamondPenthouse.Interior.SpaBar.open)
        m.DiamondPenthouse.Interior.MediaBar.Set(m.DiamondPenthouse.Interior.MediaBar.open)
        m.DiamondPenthouse.Interior.Dealer.Set(m.DiamondPenthouse.Interior.Dealer.open)

        RefreshInterior(m.DiamondPenthouse.interiorId)
    end
}
