--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DiamondArcadeBasement = {
    interiorId = 278529,

    Style = {
        derelict = "set_plan_pre_setup",
        normal = {
            "set_plan_setup",
            "set_plan_scribbles"
        },

        Set = function(style, refresh)
            m.DiamondArcadeBasement.Style.Clear(false)

            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, {
                m.DiamondArcadeBasement.Style.derelict,
                m.DiamondArcadeBasement.Style.normal
            }, false, refresh)
        end
    },

    Garage = {
        garage = "set_plan_garage",
        wall = "set_plan_wall",

        Set = function(garage, refresh)
            m.DiamondArcadeBasement.Garage.Clear(false)

            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, garage, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, {
                m.DiamondArcadeBasement.Garage.garage,
                m.DiamondArcadeBasement.Garage.wall
            }, false, refresh)
        end
    },

    Bed = {
        bed = "set_plan_bed",
        trash = "set_plan_no_bed",

        Set = function(bed, refresh)
            m.DiamondArcadeBasement.Bed.Clear(false)

            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, bed, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, {
                m.DiamondArcadeBasement.Bed.bed,
                m.DiamondArcadeBasement.Bed.trash
            }, false, refresh)
        end
    },

    Details = {
        computer = "set_plan_computer",
        cabinets = "set_plan_arcade_x4",
        plans = "set_plan_plans",
        casino = "set_plan_casino",
        keypad = "set_plan_keypad",
        vault = "set_plan_vault",
        mechanic = "set_plan_mechanic",
        hacker = "set_plan_hacker",
        weapons = "set_plan_weapons",
        vaultLaser = "set_plan_vault_laser",
        vaultDrill = "set_plan_vault_drill",
        drill = "set_plan_electric_drill",
        explosives = "set_plan_plastic_explosives",
        dongle = "set_plan_hacking_device",
        cockroaches = "set_plan_cockroaches",
        stealthOutfits = "set_plan_stealth_outfits",
        securityOutfits = "set_plan_gruppe_sechs_outfits",
        helmet = "set_plan_fireman_helmet",
        drone = "set_plan_drone_parts",
        keycards = "set_plan_vault_keycard_01a",
        keycard1 = "set_plan_swipe_card_01a",
        keycard2 = "set_plan_swipe_card_01b",
        vaultLaser2 = "set_plan_vault_laser_alt",
        vaultDrill2 = "set_plan_vault_drill_alt",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.DiamondArcadeBasement.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.DiamondArcadeBasement.Style.Set(m.DiamondArcadeBasement.Style.normal, false)
        m.DiamondArcadeBasement.Garage.Set(m.DiamondArcadeBasement.Garage.garage, false)
        m.DiamondArcadeBasement.Bed.Set(m.DiamondArcadeBasement.Bed.bed, false)

        m.DiamondArcadeBasement.Details.Enable(m.DiamondArcadeBasement.Details.computer, true, false)
        m.DiamondArcadeBasement.Details.Enable(m.DiamondArcadeBasement.Details.plans, true, false)
        m.DiamondArcadeBasement.Details.Enable(m.DiamondArcadeBasement.Details.mechanic, true, false)
        m.DiamondArcadeBasement.Details.Enable(m.DiamondArcadeBasement.Details.cockroaches, true, false)

        RefreshInterior(m.DiamondArcadeBasement.interiorId)
    end
}