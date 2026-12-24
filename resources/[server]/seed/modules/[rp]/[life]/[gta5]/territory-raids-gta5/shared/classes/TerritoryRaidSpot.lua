--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("territory-raids-gta5")
local CFG = m:CFG()

local worldEditorMod = Modules.Get("world-editor")

local TerritoryRaidSpot = Class.Define("TerritoryRaidSpot", { extends = worldEditorMod.WorldNode, manual = true })

function TerritoryRaidSpot.GetEditorFields()
    return {
        { name = "name", label = "layouts.words.name", type = "string" },
        { name = "patternId", label = "raid_npc_group", type = "string", options = m.ResidentPatternOptions },
        { name = "center", label = "editor_label_position", type = "vector3", spawnPosition = true },
    }
end

function TerritoryRaidSpot.GetEditorMarkers(values)
    return {
        { type = "sphere", coords = values.center, radius = CFG.RaidZoneRadius }
    }
end

function TerritoryRaidSpot.GetEditorProperties()
    return {
        label = i18n("node_type_territory_raid_spots_label"),
        icon = "groups",
        description = i18n("node_type_territory_raid_spots_description")
    }
end

m.TerritoryRaidSpot = TerritoryRaidSpot
worldEditorMod.RegisterNodeType("territory-raid-spots", TerritoryRaidSpot)
