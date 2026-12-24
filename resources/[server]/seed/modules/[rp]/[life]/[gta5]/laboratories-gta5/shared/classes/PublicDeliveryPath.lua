--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('laboratories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDeliveryPath = Class.Define('PublicDeliveryPath', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDeliveryPath.GetEditorFields()
    return {
        {
            name = 'from',
            label = 'layouts.words.starting_point',
            type = 'vector4',
        },
        {
            name = 'to',
            label = 'editor_label_arrival_point',
            type = 'vector4',
        },
        {
            name = 'zone',
            label = 'editor_label_pickup_zone',
            type = 'vector3',
        },
    }
end

function PublicDeliveryPath.GetEditorProperties()
    return {
        label = i18n('node_type_laboratories_delivery_paths_label'),
        icon = 'local_shipping',
        description = i18n('node_type_laboratories_delivery_paths_description')
    }
end

m.PublicDeliveryPath = PublicDeliveryPath
worldEditorMod.RegisterNodeType('laboratories-delivery-paths', PublicDeliveryPath, { serverOnly = true })
