--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.TunerMeetup = {
    interiorId = 285697,
    Ipl = {
        Exterior = {
            ipl = {
                'tr_tuner_meetup',
                'tr_tuner_race_line',
            }
        },
        Load = function()
            m.EnableIpl(m.TunerMeetup.Ipl.Exterior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.TunerMeetup.Ipl.Exterior.ipl, false)
        end,
    },
    Entities = {
        entity_set_meet_crew = true,
        entity_set_meet_lights = true,
        entity_set_meet_lights_cheap = true,
        entity_set_player = true,
        entity_set_test_crew = false,
        entity_set_test_lights = true,
        entity_set_test_lights_cheap = true,
        entity_set_time_trial = true,

        Set = function(name, state)
            m.TunerMeetup.Entities[name] = state
            m.TunerMeetup.Entities.Clear()
            m.TunerMeetup.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.TunerMeetup.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.TunerMeetup.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.TunerMeetup.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.TunerMeetup.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.TunerMeetup.interiorId, entity)
                end
            end
        end
    },
    LoadDefault = function()
        m.TunerMeetup.Ipl.Load()
        m.TunerMeetup.Entities.Load()

        RefreshInterior(m.TunerMeetup.interiorId)
    end
}