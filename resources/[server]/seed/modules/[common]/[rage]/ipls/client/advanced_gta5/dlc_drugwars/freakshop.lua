--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DrugWarsFreakshop = {
    interiorId = 290817,

    Ipl = {
        Exterior = {
            ipl = {
                "xm3_warehouse",
                "xm3_warehouse_grnd"
            },

            Load = function()
                m.EnableIpl(m.DrugWarsFreakshop.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.DrugWarsFreakshop.Ipl.Exterior.ipl, false)
            end
        }
    },

    Door = {
        opened = "entity_set_roller_door_open",
        closed = "entity_set_roller_door_closed",

        Set = function(door, refresh)
            m.DrugWarsFreakshop.Door.Clear()

            m.SetIplPropState(m.DrugWarsFreakshop.interiorId, door, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DrugWarsFreakshop.interiorId, {
                m.DrugWarsFreakshop.Door.opened,
                m.DrugWarsFreakshop.Door.closed
            }, false, refresh)
        end
    },

    LoadDefault = function()
        m.DrugWarsFreakshop.Ipl.Exterior.Load()

        m.DrugWarsFreakshop.Door.Set(m.DrugWarsFreakshop.Door.closed, false)

        RefreshInterior(m.DrugWarsFreakshop.interiorId)
    end
}
