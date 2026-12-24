--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.AgentsFactory = {
    interiorId = 297729,

    Ipl = {
        Exterior = {
            ipl = "m24_2_garment_factory",

            Load = function()
                m.EnableIpl(m.AgentsFactory.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.AgentsFactory.Ipl.Exterior.ipl, false)
            end
        }
    },

    Trophy = {
        egg = "set_pent_rob_egg",
        idol01 = "set_pent_rob_idol_01",
        idol02 = "set_pent_rob_idol_02",
        scarab = "set_zanc_scarab",
        drive = "set_whistle_drive",
        plane = "set_cargo",

        Enable = function(trophy, state, refresh)
            m.SetIplPropState(m.AgentsFactory.interiorId, trophy, state, refresh)
        end
    },

    Details = {
        sonar = "set_sonar",
        drive = "set_malware_drive",
        controller = "set_rc_controller",
        thermite = "set_thermal",
        key = "set_smartkey",
        drone = "set_pent_drone",
        case = "set_pent_emp",
        armor = "set_zanc_armor",
        keycard = "set_zanc_keycard",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.AgentsFactory.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.AgentsFactory.Ipl.Exterior.Load()

        m.AgentsFactory.Trophy.Enable(m.AgentsFactory.Trophy.idol01, true, false)
        m.AgentsFactory.Trophy.Enable(m.AgentsFactory.Trophy.idol02, true, false)

        m.AgentsFactory.Details.Enable(m.AgentsFactory.Details.armor, true, false)
        m.AgentsFactory.Details.Enable(m.AgentsFactory.Details.sonar, true, false)
        m.AgentsFactory.Details.Enable(m.AgentsFactory.Details.drive, true, false)

        RefreshInterior(m.AgentsFactory.interiorId)
    end
}
