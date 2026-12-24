--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('graffiti-gta5')

local WorldSync = Modules.Get('world-sync')

m.GraffitiSync = WorldSync.RegisterChannel('graffiti', {
    priority = WorldSync.Priority.P1,
    idType = 'u32',
    spatial = true,
    posField = 'pos',
    codec = {
        { 'pos', 'vec3_q' },
        { 'normal', 'normal3' },
        { 'size', 'u16_s', 10000 },
        { 'url', 'intern_str' },
    },
})

m.REMOVER_ITEM_NAME = 'graffiti_remover'
m.STAFF_REMOVE_PERMISSION = 'staff_remove_billboards'

m.IMAGE_HOSTS = {
    { 'fmfile.com', 'i' },
    { 'fivemanage.com', 'r2' }
}

m.IMAGE_URL_MAX_LENGTH = 200

m.CANVAS = {
    width = 512,
    height = 512,
}

m.DUI_SIZE = {
    min = 0.001,
    max = 0.003,
    default = 0.002
}

m.ANIMATION = {
    approachMaxWait = 1500,
    tag = {
        dict = "anim@scripted@freemode@postertag@graffiti_spray@male@",
        name = "spray_can_var_01_male",
        duration = 4500,
        showBeforeEnd = 1200,
        wallDistance = 1.0,
        prop = {
            model = `prop_cs_spray_can`,
            bone = 28422,
            offset = vec3(0.0, 0.0, 0.07),
            rotation = vec3(0.0, 0.0, 0.0),
        },
        ptfx = {
            asset = 'scr_playerlamgraff',
            name = 'scr_lamgraff_paint_spray',
            offset = vec3(0.0, 0.0, 0.0),
            rotation = vec3(0.0, 0.0, 0.0),
            scale = 1.0,
        },
    },
    clean = {
        dict = "amb@world_human_maid_clean@",
        name = "base",
        duration = 3000,
        prop = {
            model = `prop_sponge_01`,
            bone = 28422,
            offset = vec3(0.0, 0.0, -0.01),
            rotation = vec3(90.0, 0.0, 0.0),
        },
    }
}