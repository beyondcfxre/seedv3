--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.AfterHoursNightclubBasement = {
    interiorId = 271873,

    Floor = {
        default = "",
        floor1 = "int02_ba_floor01",
        floor2 = "int02_ba_floor02",
        floor3 = "int02_ba_floor03",
        floor4 = "int02_ba_floor04",
        floor5 = "int02_ba_floor05",

        Set = function(floor, refresh)
            m.AfterHoursNightclubBasement.Floor.Clear(false)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, floor, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, {
                m.AfterHoursNightclubBasement.Floor.floor1,
                m.AfterHoursNightclubBasement.Floor.floor2,
                m.AfterHoursNightclubBasement.Floor.floor3,
                m.AfterHoursNightclubBasement.Floor.floor4,
                m.AfterHoursNightclubBasement.Floor.floor5
            }, false, refresh)
        end
    },

    Drugs = {
        Coke = {
            coke1 = "int02_ba_coke01",
            coke2 = "int02_ba_coke02",
            cokeequiptment = "int02_ba_coke_eqp",

            Enable = function(item, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, item, state, refresh)
            end
        },

        Meth = {
            meth1 = "int02_ba_meth01",
            meth2 = "int02_ba_meth02",
            meth3 = "int02_ba_meth03",
            meth4 = "int02_ba_meth04",
            methequiptment = "int02_ba_meth_eqp",

            Enable = function(item, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, item, state, refresh)
            end
        },

        Weed = {
            weed1 = "int02_ba_weed01",
            weed2 = "int02_ba_weed02",
            weed3 = "int02_ba_weed03",
            weed4 = "int02_ba_weed04",
            weed5 = "int02_ba_weed05",
            weed6 = "int02_ba_weed06",
            weed7 = "int02_ba_weed07",
            weed8 = "int02_ba_weed08",
            weed9 = "int02_ba_weed09",
            weed10 = "int02_ba_weed10",
            weed11 = "int02_ba_weed11",
            weed12 = "int02_ba_weed12",
            weed13 = "int02_ba_weed13",
            weed14 = "int02_ba_weed14",
            weed15 = "int02_ba_weed15",
            weed16 = "int02_ba_weed16",
            weedequiptment = "int02_ba_weed_eqp",

            Enable = function(item, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, item, state, refresh)
            end
        },

        Forged = {
            forged1 = "int02_ba_forged01",
            forged2 = "int02_ba_forged02",
            forged3 = "int02_ba_forged03",
            forged4 = "int02_ba_forged04",
            forged5 = "int02_ba_forged05",
            forged6 = "int02_ba_forged06",
            forged7 = "int02_ba_forged07",
            forged8 = "int02_ba_forged08",
            forged9 = "int02_ba_forged09",
            forged10 = "int02_ba_forged10",
            forged11 = "int02_ba_forged11",
            forged12 = "int02_ba_forged12",
            forgedequiptment = "int02_ba_forged_eqp",

            Enable = function(item, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, item, state, refresh)
            end
        },

        Cash = {
            cash1 = "int02_ba_cash01",
            cash2 = "int02_ba_cash02",
            cash3 = "int02_ba_cash03",
            cash4 = "int02_ba_cash04",
            cash5 = "int02_ba_cash05",
            cash6 = "int02_ba_cash06",
            cash7 = "int02_ba_cash07",
            cash8 = "int02_ba_cash08",
            cashequiptment = "int02_ba_cash_eqp",

            Enable = function(item, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, item, state, refresh)
            end
        }
    },

    AccessBlockers = {
        fan = "int02_ba_fanblocker01",
        storage = "int02_ba_storage_blocker",
        garage = "int02_ba_garage_blocker",

        Enable = function(blocker, state, refresh)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, blocker, state, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, {
                m.AfterHoursNightclubBasement.AccessBlockers.fan,
                m.AfterHoursNightclubBasement.AccessBlockers.storage,
                m.AfterHoursNightclubBasement.AccessBlockers.garage
            }, false, refresh)
        end
    },

    Upgrades = {
        security = "int02_ba_sec_upgrade_grg",
        equipment = "int02_ba_equipment_upgrade",
        storage = "int02_ba_sec_upgrade_strg",
        truck = "int02_ba_truckmod",

        Enable = function(upgrade, state, refresh)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, upgrade, state, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, {
                m.AfterHoursNightclubBasement.Upgrades.security,
                m.AfterHoursNightclubBasement.Upgrades.equipment,
                m.AfterHoursNightclubBasement.Upgrades.storage,
                m.AfterHoursNightclubBasement.Upgrades.truck
            }, false, refresh)
        end
    },

    Desk = {
        basic = {
            front = "int02_ba_deskpc",
            back = "int02_ba_sec_desks_l1",

            Set = function(desk, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, desk, state, refresh)
            end,

            Clear = function(refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, {
                    m.AfterHoursNightclubBasement.Desk.basic.front,
                    m.AfterHoursNightclubBasement.Desk.basic.back
                }, false, refresh)
            end
        },

        upgrade = {
            front = "int02_ba_deskpc",
            frontupgrade = "int02_ba_sec_upgrade_desk",
            back = "int02_ba_sec_desks_l2345",
            backupgrade = "int02_ba_sec_upgrade_desk02",

            Set = function(desk, state, refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, desk, state, refresh)
            end,

            Clear = function(refresh)
                m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, {
                    m.AfterHoursNightclubBasement.Desk.upgrade.front,
                    m.AfterHoursNightclubBasement.Desk.upgrade.frontupgrade,
                    m.AfterHoursNightclubBasement.Desk.upgrade.back,
                    m.AfterHoursNightclubBasement.Desk.upgrade.backupgrade
                }, false, refresh)
            end
        },
    },

    Clutter = {
        clutter = "int02_ba_clutterstuff",

        Enable = function(clutter, state, refresh)
            m.AfterHoursNightclubBasement.Desk.basic.Clear(false)
            m.AfterHoursNightclubBasement.Desk.upgrade.Clear(false)
            m.SetIplPropState(m.AfterHoursNightclubBasement.interiorId, clutter, state, refresh)
        end
    },

    LoadDefault = function()
        m.AfterHoursNightclubBasement.Floor.Set(m.AfterHoursNightclubBasement.Floor.floor1, false)

        m.AfterHoursNightclubBasement.AccessBlockers.Enable(m.AfterHoursNightclubBasement.AccessBlockers.fan, true, false)
        m.AfterHoursNightclubBasement.AccessBlockers.Enable(m.AfterHoursNightclubBasement.AccessBlockers.storage, false, false)
        m.AfterHoursNightclubBasement.AccessBlockers.Enable(m.AfterHoursNightclubBasement.AccessBlockers.garage, false, false)

        m.AfterHoursNightclubBasement.Upgrades.Enable(m.AfterHoursNightclubBasement.Upgrades.security, true, false)
        m.AfterHoursNightclubBasement.Upgrades.Enable(m.AfterHoursNightclubBasement.Upgrades.equipment, true, false)
        m.AfterHoursNightclubBasement.Upgrades.Enable(m.AfterHoursNightclubBasement.Upgrades.storage, true, false)
        m.AfterHoursNightclubBasement.Upgrades.Enable(m.AfterHoursNightclubBasement.Upgrades.truck, true, false)

        RefreshInterior(m.AfterHoursNightclubBasement.interiorId)
    end,
}