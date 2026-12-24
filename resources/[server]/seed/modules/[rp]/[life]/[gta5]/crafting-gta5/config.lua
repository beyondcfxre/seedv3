--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('crafting-gta5')
local CFG = {}

CFG.TableZoneRadius = 2.0
CFG.MaxPlayersPerTable = CHECK_SERVER_ID("unity_legacy") and 1 or nil

CFG.LabCraftTables = {
    {
        interiorId = 'lab_plant',
        name = 'Table de laboratoire',
        coords = vector3(1036.316, -3203.100, -38.197),
        quick = false,
        recipes = {
            {
                id = 'opium_pooch',
                name = "Pochon d'opium",
                description = "Fabriquer un pochon d'opium depuis des capsules d'opium.",
                timeSecs = 5,
                result = { item = 'new_opium_pooch', amount = 1 },
                ingredients = {
                    { item = 'opium_capsule', amount = 3 },
                },
            },
        },
    },
}

m:CFG(CFG)
