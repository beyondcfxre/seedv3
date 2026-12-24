--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzExhibition = {
    interiorId = 305921,

    Exhibit = {
        art = {
            "set_background_art",
            "set_exhibit_walls",
        },
        cabinets = "set_exhibit_robbable",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.KortzExhibition.interiorId, details, state, refresh)
        end
    },

    Details = {
        banners = "set_exhibit_dressing",
        alarm = "set_alarm_panel",
        button = "set_camera_button",
        cameras = "set_cameras_02",
        keypads = "set_keypads_exhibit",
        glass = "set_glass_pane",
        tvs = "set_tvs",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.KortzExhibition.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.KortzExhibition.Exhibit.Enable(m.KortzExhibition.Exhibit.art, true, false)
        m.KortzExhibition.Exhibit.Enable(m.KortzExhibition.Exhibit.cabinets, true, false)

        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.banners, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.alarm, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.button, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.cameras, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.keypads, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.glass, true, false)
        m.KortzExhibition.Details.Enable(m.KortzExhibition.Details.tvs, true, false)

        RefreshInterior(m.KortzExhibition.interiorId)
    end
}