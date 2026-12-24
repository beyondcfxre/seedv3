--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldObject = Class.Define('WorldObject', { extends = m.WorldNode, manual = true })

function WorldObject.GetEditorFields()
    return {
        {
            name = 'model',
            label = 'object_model',
            type = 'objectModel',
        },
        {
            name = 'coords',
            label = 'editor_label_object_coordinates',
            type = 'vector4',
            tilt = true,
            scalable = true,
            spawnPosition = true,
            placement = {
                type = 'object',
                modelField = 'model',
            },
        },
        {
            name = 'frozen',
            label = 'editor_label_object_frozen',
            type = 'boolean',
            optional = true,
            default = true,
        },
    }
end

function WorldObject.GetEditorProperties()
    return {
        label = i18n('object'),
        icon = 'category',
        markerStyle = 'entity',
        markerLabel = 'model',
        description = i18n('node_type_objects_description')
    }
end

m.WorldObject = WorldObject
m.RegisterNodeType('objects', WorldObject)
