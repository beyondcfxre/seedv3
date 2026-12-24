--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MansionBasement3 = {
    interiorId = 303873,

    Vault = {
        open = "set_vault_door_open",
        closed = "set_vault_door_closed",

        Set = function(state, refresh)
            m.MansionBasement3.Vault.Clear(refresh)

            m.SetIplPropState(m.MansionBasement3.interiorId, state, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement3.interiorId, {
                m.MansionBasement3.Vault.open,
                m.MansionBasement3.Vault.closed
            }, false, refresh)
        end
    },

    Assistant = {
        og = "set_base_ai_tablets_01",
        haviland = "set_base_ai_tablets_02",
        angel = "set_base_ai_tablets_03",

        Set = function(assistant, refresh)
            m.MansionBasement3.Assistant.Clear(refresh)

            m.SetIplPropState(m.MansionBasement3.interiorId, assistant, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement3.interiorId, {
                m.MansionBasement3.Assistant.angel,
                m.MansionBasement3.Assistant.haviland,
                m.MansionBasement3.Assistant.og
            }, false, refresh)
        end
    },

    Decorations = {
        xmas = "set_base_xmas",
        halloween = "set_base_halloween",
        lunar = "set_base_new_year",

        Set = function(decorations, refresh)
            m.MansionBasement3.Decorations.Clear(refresh)

            m.SetIplPropState(m.MansionBasement3.interiorId, decorations, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement3.interiorId, {
                m.MansionBasement3.Decorations.xmas,
                m.MansionBasement3.Decorations.halloween,
                m.MansionBasement3.Decorations.lunar
            }, false, refresh)
        end
    },

    Details = {
        elevator = "set_elev_std",
        money = {
            "set_base_vault_00",
            "set_base_vault_01",
            "set_base_vault_02",
            "set_base_vault_03",
            "set_base_vault_04"
        },

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.MansionBasement3.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.MansionBasement3.Vault.Set(m.MansionBasement3.Vault.open, false)
        m.MansionBasement3.Assistant.Set(m.MansionBasement3.Assistant.angel, false)

        m.MansionBasement3.Details.Enable(m.MansionBasement3.Details.elevator, true, false)
        m.MansionBasement3.Details.Enable(m.MansionBasement3.Details.money, true, false)

        RefreshInterior(m.MansionBasement3.interiorId)
    end
}