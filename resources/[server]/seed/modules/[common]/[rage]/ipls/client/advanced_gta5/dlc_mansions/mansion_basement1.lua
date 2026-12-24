--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MansionBasement1 = {
    interiorId = 304641,

    Vault = {
        open = "set_vault_door_open",
        closed = "set_vault_door_closed",

        Set = function(state, refresh)
            m.MansionBasement1.Vault.Clear(refresh)

            m.SetIplPropState(m.MansionBasement1.interiorId, state, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement1.interiorId, {
                m.MansionBasement1.Vault.open,
                m.MansionBasement1.Vault.closed
            }, false, refresh)
        end
    },

    Assistant = {
        og = "set_base_ai_tablets_01",
        haviland = "set_base_ai_tablets_02",
        angel = "set_base_ai_tablets_03",

        Set = function(assistant, refresh)
            m.MansionBasement1.Assistant.Clear(refresh)

            m.SetIplPropState(m.MansionBasement1.interiorId, assistant, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement1.interiorId, {
                m.MansionBasement1.Assistant.angel,
                m.MansionBasement1.Assistant.haviland,
                m.MansionBasement1.Assistant.og
            }, false, refresh)
        end
    },

    Decorations = {
        xmas = "set_base_xmas",
        halloween = "set_base_halloween",
        lunar = "set_base_new_year",

        Set = function(decorations, refresh)
            m.MansionBasement1.Decorations.Clear(refresh)

            m.SetIplPropState(m.MansionBasement1.interiorId, decorations, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MansionBasement1.interiorId, {
                m.MansionBasement1.Decorations.xmas,
                m.MansionBasement1.Decorations.halloween,
                m.MansionBasement1.Decorations.lunar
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
            m.SetIplPropState(m.MansionBasement1.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.MansionBasement1.Vault.Set(m.MansionBasement1.Vault.open, false)
        m.MansionBasement1.Assistant.Set(m.MansionBasement1.Assistant.angel, false)

        m.MansionBasement1.Details.Enable(m.MansionBasement1.Details.elevator, true, false)
        m.MansionBasement1.Details.Enable(m.MansionBasement1.Details.money, true, false)

        RefreshInterior(m.MansionBasement1.interiorId)
    end
}