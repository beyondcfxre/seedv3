--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicImpound = Class.Define('PublicImpound', { extends = worldEditorMod.WorldNode, manual = true })

local PREVIEW_MODELS <const> = {
    [m.IMPOUNDS_TYPES.CAR] = 'infernus',
    [m.IMPOUNDS_TYPES.BOAT] = 'dinghy',
    [m.IMPOUNDS_TYPES.AIRCRAFT] = 'luxor',
}

local function previewModel(values)
    return PREVIEW_MODELS[values.type] or PREVIEW_MODELS[m.IMPOUNDS_TYPES.CAR]
end

function PublicImpound.GetEditorFields()
    return {
        {
            name = "npc",
            label = 'npcs',
            type = "node",
            nodeType = "npcs",
        },
        {
            name = "type",
            label = 'editor_label_vehicle_type',
            type = "number",
            optional = true,
            default = m.IMPOUNDS_TYPES.CAR,
            options = {
                { label = 'editor_label_car', value = m.IMPOUNDS_TYPES.CAR },
                { label = 'boat', value = m.IMPOUNDS_TYPES.BOAT },
                { label = 'editor_label_aerial', value = m.IMPOUNDS_TYPES.AIRCRAFT },
            },
        },
        {
            name = "isCayo",
            label = 'editor_label_cayo_perico_impound',
            type = "boolean",
            optional = true,
        },
        {
            name = "outCoords",
            label = 'editor_label_vehicle_exit_points',
            type = "vector4",
            isArray = true,
            previewModel = previewModel,
        },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
    }
end

function PublicImpound.GetEditorProperties()
    return {
        label = i18n('node_type_impounds_label'),
        icon = 'local_shipping',
        description = i18n('node_type_impounds_description')
    }
end

m.PublicImpound = PublicImpound
worldEditorMod.RegisterNodeType("impounds", PublicImpound)
