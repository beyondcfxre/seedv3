--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.CayoPericoSubmarine = {
    interiorId = 281345,

    Workshop = {
        brig = "entity_set_brig",
        workshop = "entity_set_weapons",

        Set = function(room, refresh)
            m.CayoPericoSubmarine.Workshop.Clear(false)

            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, room, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, {
                m.CayoPericoSubmarine.Workshop.brig,
                m.CayoPericoSubmarine.Workshop.workshop
            }, false, refresh)
        end
    },

    Chairs = {
        chairs = "entity_set_guide",

        Enable = function(state, refresh)
            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, m.CayoPericoSubmarine.Chairs.chairs, state, refresh)
        end
    },

    Lights = {
        on = "entity_set_hatch_lights_on",
        off = "entity_set_hatch_lights_off",

        Set = function(lights, refresh)
            m.CayoPericoSubmarine.Lights.Clear(false)

            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, lights, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, {
                m.CayoPericoSubmarine.Lights.on,
                m.CayoPericoSubmarine.Lights.off
            }, false, refresh)
        end
    },

    Details = {
        bomb = "entity_set_demolition",
        torch = "entity_set_acetylene",
        cutter = "entity_set_plasma",
        fingerprint = "entity_set_fingerprint",
        suppressors = "entity_set_suppressors",
        jammer = "entity_set_jammer",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.CayoPericoSubmarine.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.CayoPericoSubmarine.Workshop.Set(m.CayoPericoSubmarine.Workshop.brig, false)
        m.CayoPericoSubmarine.Chairs.Enable(true, false)
        m.CayoPericoSubmarine.Lights.Set(m.CayoPericoSubmarine.Lights.off, false)

        RefreshInterior(m.CayoPericoSubmarine.interiorId)
    end
}