--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('moneywashing-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicMoneyWashingSpot = Class.Define('PublicMoneyWashingSpot', { extends = worldEditorMod.WorldNode, manual = true })

function PublicMoneyWashingSpot.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_spot_position',
            type = 'vector3',
        },
    }
end

function PublicMoneyWashingSpot.GetEditorProperties()
    return {
        label = i18n('node_type_moneywashing_spots_label'),
        icon = 'local_laundry_service',
        description = i18n('node_type_moneywashing_spots_description')
    }
end

m.PublicMoneyWashingSpot = PublicMoneyWashingSpot
worldEditorMod.RegisterNodeType('moneywashing-spots', PublicMoneyWashingSpot)
