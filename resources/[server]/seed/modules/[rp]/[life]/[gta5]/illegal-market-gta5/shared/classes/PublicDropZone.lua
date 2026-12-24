--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-market-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDropZone = Class.Define('PublicDropZone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDropZone.GetEditorFields()
    return {
        { name = 'coords', label = 'editor_label_drop_position', type = 'vector3' },
        { name = 'startPos', label = 'editor_label_drone_start_position', type = 'vector3' },
    }
end

function PublicDropZone.GetEditorProperties()
    return {
        label = i18n('node_type_illegal_market_drop_zones_label'),
        icon = 'location_on',
        description = i18n('node_type_illegal_market_drop_zones_description')
    }
end

function m.DropZoneNetEventId(zoneId)
    return ("illegal_market_drop_zone_%s"):format(zoneId)
end

m.PublicDropZone = PublicDropZone
worldEditorMod.RegisterNodeType('illegal-market-drop-zones', PublicDropZone)
