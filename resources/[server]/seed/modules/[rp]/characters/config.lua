--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

if MATCH_PROJECT('rp:*') then
    CFG.MaxCharactersPerAccount = DEV and 5 or 2
    CFG.FreeCharacterSlots = DEV and 5 or 1
else
    CFG.MaxCharactersPerAccount = 1
    CFG.FreeCharacterSlots = 1
end

local IS_NINJA = MATCH_PROJECT('rp:ninja')

CFG.MigrationAvailable = false

CFG.MinCharacterAge = 6

CFG.MaxSlotsByCategories = {
    {
        start = 1,
        limit = 1
    },
    {
        label = "MVP",
        reservedRank = 'mvp',
        start = 2,
        limit = 2
    },
    {
        label = "Extra",
        start = IS_NINJA and 3 or 1000,
        limit = IS_NINJA and 5 or 2000,
        hideIfEmpty = true,
        isExtraCharacters = true
    }
}

if not IS_NINJA then
    CFG.MaxSlotsByCategories[#CFG.MaxSlotsByCategories + 1] = {
        label = "Ped",
        start = 2001,
        limit = 3000,
        hideIfEmpty = true,
        isPedCharacters = true
    }
end

if IS_NINJA then
    CFG.FreeHaircutsIdsRange = {
        ['M'] = { min = 82, max = 118 },
        ['F'] = { min = 86, max = 134 }
    }
end

CFG.SelectionScene = {
    instanceIpls = { "sj_selectperso_ymap", "sj_selectperso_intlod_ymap", "uni_creatpers_int" },
    positions = {
        { ped = vec4(96.40, 455.69, 141.23, 195.00), cam = vec3(97.300, 453.900, 142.450), camRot = vec3(-10.000, 0.000, 24.400), fov = 50.0, clipset = { dict = "timetable@ron@ig_3_couch", anim = "base" } },
        { ped = vec4(109.56, 458.59, 141.21, 6.54), cam = vec3(107.650, 460.680, 142.750), camRot = vec3(-12.000, 0.000, 228.750), fov = 50.0, clipset = { dict = "pool_pack_5@dark", anim = "pool_pack_5_clip" }, prop = { model = "prop_pool_cue", bone = 57005, offset = vec3(0.0700, 0.5500, 0.1000), rotation = vec3(-76.6157, -9.5838, 2.9748) } },
        { ped = vec4(110.50, 436.32, 141.20, 55.00), cam = vec3(108.150, 437.250, 142.750), camRot = vec3(-9.680, 0.000, 240.420), fov = 50.0, plusDistance = 2.0, clipset = { dict = "misscarstealfinalecar_5_ig_1", anim = "waitloop_lamar" } }
    },
    camCurves = {
        ["1-2"] = { control = vec3(105.5, 453.0, 146.5) },
        ["1-3"] = { control = vec3(107.0, 457.5, 146.98), turnUntil = 0.35 },
        ["2-3"] = { control = vec3(104.4, 454.6, 146.65), turnUntil = 0.55 }
    }
}

Modules.Get('characters'):CFG(CFG)