--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-territories-gta5")
local CFG = m:CFG()

local worldEditorMod = Modules.Get("world-editor")

local TerritoryAttackZone = Class.Define("TerritoryAttackZone", { extends = worldEditorMod.WorldNode, manual = true })

function TerritoryAttackZone.GetEditorFields()
    return {
        { name = "coords", label = "editor_label_position", type = "vector3", spawnPosition = true },
        { name = "radius", label = "radius", type = "number", min = 1, default = CFG.AttackZoneDefaultRadius },
    }
end

function TerritoryAttackZone.GetEditorMarkers(values)
    return {
        { type = "sphere", coords = values.coords, radius = values.radius }
    }
end

function TerritoryAttackZone.GetEditorProperties()
    return {
        label = i18n("node_type_territory_attack_zones_label"),
        icon = "my_location",
        description = i18n("node_type_territory_attack_zones_description")
    }
end

m.TerritoryAttackZone = TerritoryAttackZone
worldEditorMod.RegisterNodeType("territory-attack-zones", TerritoryAttackZone, { serverOnly = true })
