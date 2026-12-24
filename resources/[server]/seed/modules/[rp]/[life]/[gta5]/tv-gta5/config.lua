--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DefaultRenderDist = 30.0
CFG.DefaultMaxVolume = 30
CFG.DuiWidth = 1280
CFG.DuiHeight = 720

CFG.MaxAmountPlayerTvs = 1
CFG.MaxAmountStaffTvs = 10

CFG.TwitchApiPublicUrl = 'https://unitytv.ceeb.dev'

CFG.TvModels = {
    [`des_tvsmash_start`] = {
        scale = 2.05434,
        offset = vec3(0.0, 0.10956, 0.32798),
        rotation = vec3(0.0, 0.0, 0.0)
    },
    [`prop_flatscreen_overlay`] = {
        scale = 2.003,
        offset = vec3(0.0, 0.0005, 0.0),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_laptop_lester2`] = {
        scale = 0.345,
        offset = vec3(0.0, -0.03, 0.151),
        rotation = vec3(-15.0, 0.0, -90.0)
    },
    [`prop_monitor_02`] = {
        scale = 0.44,
        offset = vec3(0.0, 0.09, 0.265),
        rotation = vec3(-5.0, 0.0, -90.0)
    },
    [`prop_trev_tv_01`] = {
        scale = 0.5,
        offset = vec3(0.0, 0.007, 0.14),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_02`] = {
        scale = 0.44,
        offset = vec3(0.00605, 0.097, 0.02),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_03_overlay`] = {
        scale = 0.72,
        offset = vec3(0.0, 0.105, 0.016),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_06`] = {
        scale = 0.65,
        offset = vec3(0.0, 0.09, 0.04),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_01`] = {
        scale = 2.14,
        offset = vec3(0.0, 0.052, 0.472),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_01_screen`] = {
        scale = 2.135,
        offset = vec3(0.0, 0.056, 0.467),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_02b`] = {
        scale = 1.09,
        offset = vec3(0.0, 0.01, 0.247),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_03`] = {
        scale = 0.665,
        offset = vec3(0.0, 0.008, 0.224),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_03b`] = {
        scale = 0.67,
        offset = vec3(0.0, 0.062, 0.0235),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_michael`] = {
        scale = 1.47,
        offset = vec3(0.01, 0.054, 0.042),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_03`] = {
        scale = 0.78,
        offset = vec3(0.0, 0.12, 0.0),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_tv_flat_02`] = {
        scale = 1.08,
        offset = vec3(0.0, 0.01, 0.245),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`prop_huge_display_01`] = {
        scale = 40.0,
        offset = vec3(0.0, 0.22691, 0.5),
        rotation = vec3(0.0, 0.0, 90.0),
        renderDist = 120.0
    },
    [`apa_mp_h_str_avunits_01`] = {
        scale = 2.1,
        offset = vec3(0.0, 0.29, 1.54),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`apa_mp_h_str_avunitm_01`] = {
        scale = 2.125,
        offset = vec3(-0.01, 0.295, 1.5355),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`apa_mp_h_str_avunits_04`] = {
        scale = 2.12,
        offset = vec3(0.04, 0.33, 1.425),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`apa_mp_h_str_avunitl_04`] = {
        scale = 2.13,
        offset = vec3(0.72, 0.40375, 1.52),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`apa_mp_h_str_avunitm_03`] = {
        scale = 2.15,
        offset = vec3(0.0, 0.3, 1.54),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`hei_heist_str_avunitl_03`] = {
        scale = 2.1,
        offset = vec3(-0.1185, 0.366, 1.5),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`vw_prop_vw_cinema_tv_01`] = {
        scale = 2.98,
        offset = vec3(0.0, 0.046, 0.0),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`apa_mp_h_str_avunitl_01_b`] = {
        scale = 2.125,
        offset = vec3(0.59, 0.13, 1.335),
        rotation = vec3(0.0, 0.0, -90.0)
    },
    [`props_utv_screen1`] = {
        scale = 12.3,
        offset = vec3(0.0, 0.1, 0.0),
        rotation = vec3(0.0, 0.0, -90.0),
        renderDist = 250.0
    },
    [`props_utv_screen2`] = {
        scale = 20.7,
        offset = vec3(0.0, 0.1, 0.0),
        rotation = vec3(0.0, 0.0, -90.0),
        renderDist = 250.0
    },
    [`props_utv_screen3`] = {
        scale = 30.1,
        offset = vec3(0.0, 0.15, 0.0),
        rotation = vec3(0.0, 0.0, -90.0),
        renderDist = 250.0
    }
}

CFG.BigScreenModels = {
    [`props_utv_screen1`] = true,
    [`props_utv_screen2`] = true,
    [`props_utv_screen3`] = true,
}

Modules.Get('tv-gta5'):CFG(CFG)
