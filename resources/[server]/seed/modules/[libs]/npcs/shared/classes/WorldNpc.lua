--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("npcs")

local WorldSync = Modules.Get('world-sync')

m.NpcsSync = WorldSync.RegisterChannel('npcs', {
    priority = WorldSync.Priority.P0,
    idType = 'str',
    codec = {
        { 'model', 'u32' },
        { 'coords', 'vec3_q' },
        { 'heading', 'u16_s', 100 },
        { 'name', 'intern_str' },
        { 'animDict', 'intern_str' },
        { 'animName', 'intern_str' },
        { 'animFlag', 'i32' },
        { 'flags', 'bitmask', { 'hasInteraction', 'hasAnim', 'isNumericId', 'modelSigned' } },
        { 'componentsBlob', 'str' },
    },
})

function m.EncodeNpcSyncKey(uid)
    if type(uid) == 'number' then
        return 'n:' .. tostring(uid)
    end
    return 's:' .. tostring(uid)
end

function m.DecodeNpcSyncKey(key, isNumericId)
    local prefix = key:sub(1, 2)
    if prefix == 'n:' then
        return tonumber(key:sub(3)) or key:sub(3)
    elseif prefix == 's:' then
        return key:sub(3)
    end
    return isNumericId and (tonumber(key) or key) or key
end

local worldEditorMod = Modules.Get("world-editor")

local WorldNpc = Class.Define('WorldNpc', { extends = worldEditorMod.WorldNode, manual = true })

function WorldNpc.GetEditorFields()
    return {
        {
            name = "model",
            label = 'editor_label_npc_model',
            type = "pedModel",
            default = "A_M_M_Skater_01"
        },
        {
            name = "skin",
            type = "pedSkin",
            label = 'editor_label_npc_skin',
            help = 'editor_help_npc_skin',
            optional = true
        },
        {
            name = "coords",
            label = 'editor_label_npc_coordinates',
            type = "vector4",
            spawnPosition = true,
            placement = {
                type = "ped",
                modelField = "model"
            }
        },
        {
            name = "name",
            type = "string",
            label = 'editor_label_npc_name_optional',
            optional = true
        },
        {
            name = "animation",
            type = "animation",
            label = 'editor_label_npc_animation',
            help = 'editor_help_npc_animation',
            optional = true
        },
        {
            name = "expression",
            type = "expression",
            label = 'editor_label_npc_expression',
            optional = true
        },
        {
            name = "animDict",
            type = "string",
            label = 'editor_label_npc_anim_dict',
            optional = true
        },
        {
            name = "animName",
            type = "string",
            label = 'editor_label_npc_anim_name',
            optional = true
        },
        {
            name = "vehicle",
            type = "node",
            nodeType = "vehicles",
            label = 'editor_label_npc_vehicle',
            optional = true
        },
        {
            name = "seat",
            type = "number",
            label = 'editor_label_npc_seat',
            optional = true,
            default = -1,
            options = {
                { label = 'editor_label_seat_driver', value = -1 },
                { label = 'driveby_seat_front_passenger', value = 0 },
                { label = 'driveby_seat_rear_left', value = 1 },
                { label = 'driveby_seat_rear_right', value = 2 }
            }
        },
        {
            name = "weapon",
            type = "weapon",
            label = 'layouts.words.weapon',
            optional = true
        },
        {
            name = "aiming",
            type = "boolean",
            label = 'aim',
            optional = true
        },
        {
            name = "props",
            label = 'accessories',
            type = "group",
            isArray = true,
            optional = true,
            fields = {
                {
                    name = "anchor",
                    label = 'layouts.words.type',
                    type = "number",
                    options = {
                        { label = 'hat', value = 0 },
                        { label = 'glasses', value = 1 },
                        { label = 'ears', value = 2 },
                        { label = 'layouts.words.watch', value = 6 },
                        { label = 'bracelet', value = 7 }
                    }
                },
                { name = "drawable", label = 'model', type = "number", min = 0 },
                { name = "texture", label = 'editor_label_texture', type = "number", min = 0, optional = true, default = 0 }
            }
        }
    }
end

function WorldNpc.GetEditorProperties()
    return {
        label = i18n('node_type_npcs_label'),
        icon = "people",
        markerStyle = "entity",
        markerLabel = "model",
        description = i18n('node_type_npcs_description')
    }
end

m.WorldNpc = WorldNpc
worldEditorMod.RegisterNodeType("npcs", WorldNpc)
