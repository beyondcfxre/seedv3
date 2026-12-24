--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prospecting-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local function getLootOptions()
    local options = {}
    for lootName in pairs(CFG.LootTables) do
        options[#options + 1] = { label = lootName, value = lootName }
    end
    return options
end

local PublicProspectingZone = Class.Define('PublicProspectingZone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicProspectingZone.GetEditorFields()
    return {
        { name = 'coords', label = 'editor_label_zone_center', type = 'vector3', spawnPosition = true },
        { name = 'radius', label = 'radius', type = 'number', min = 1, default = 200.0 },
        { name = 'spotCount', label = 'editor_label_simultaneous_treasures', type = 'number', min = 1, default = 10 },
        { name = 'loot', label = 'editor_label_loot_table', type = 'string', options = getLootOptions(), default = 'beach' },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
    }
end

function PublicProspectingZone.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.radius },
    }
end

function PublicProspectingZone.GetEditorProperties()
    return {
        label = i18n('prospecting_zone'),
        icon = 'travel_explore',
        description = i18n('node_type_prospecting_zones_description')
    }
end

m.PublicProspectingZone = PublicProspectingZone
worldEditorMod.RegisterNodeType('prospecting-zones', PublicProspectingZone)
