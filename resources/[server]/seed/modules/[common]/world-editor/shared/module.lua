--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Errors = m.Errors
local Fields = m.Fields
local Nodes = m.Nodes
local Positions = m.Positions
local Settings = m.Settings
local Tree = m.Tree
local Values = m.Values

m.MAX_TRANSFORM_TARGETS = 500
m.INIT_SETTINGS_SEGMENT = '@settings'

local FIELD_TYPE_MAP <const> = {
    string = 'text',
    number = 'number',
    boolean = 'toggle',
    color = 'color',
    vector3 = 'vector3',
    vector4 = 'vector4',
}

local FIELD_DEFAULTS <const> = {
    string = '',
    markdown = '',
    number = 0,
    boolean = false,
    color = '#ffffff',
    vector3 = { x = 0.0, y = 0.0, z = 0.0 },
    vector4 = { x = 0.0, y = 0.0, z = 0.0, w = 0.0 },
}

local SPAWN_POSITION_TYPES <const> = {
    vector3 = true,
    vector4 = true,
}

local SIMPLE_TYPES <const> = {
    ['string'] = function(value)
        return type(value) == 'string', value
    end,
    ['number'] = function(value)
        if type(value) == 'number' then
            return true, value
        end

        local num = tonumber(value)
        return type(num) == 'number', num
    end,
    ['boolean'] = function(value)
        return type(value) == 'boolean', value
    end,
    ['pedSkin'] = function(value)
        return type(value) == 'string', value
    end,
    ['pedOutfit'] = function(value)
        if type(value) ~= 'table' then
            return false
        end

        local outfit = { components = {}, props = {} }

        for listName, list in pairs(outfit) do
            for _, slot in ipairs(type(value[listName]) == 'table' and value[listName] or {}) do
                local id, drawable, texture = tonumber(slot.id), tonumber(slot.drawable), tonumber(slot.texture or 0)

                if id and type(slot.hash) == 'string' and slot.hash:match('^[%w_]+$') then
                    list[#list + 1] = { id = math.floor(id), hash = slot.hash }
                elseif not id or not drawable or not texture then
                    return false
                else
                    list[#list + 1] = { id = math.floor(id), drawable = math.floor(drawable), texture = math.floor(texture) }
                end
            end
        end

        return true, outfit
    end,
    ['markdown'] = function(value)
        return type(value) == 'string', value
    end,
    ['lucideIcon'] = function(value)
        return type(value) == 'string' and value:match('^%u%w*$') ~= nil, value
    end,
    ['color'] = function(value)
        if type(value) ~= 'string' then
            return false
        end

        local hex = value:match('^#?(%x%x%x%x%x%x)$') or value:match('^#?(%x%x%x)$')
        if not hex then
            return false
        end

        if #hex == 3 then
            hex = hex:gsub('%x', '%0%0')
        end

        return true, '#' .. hex:lower()
    end,
    ['vector2'] = function(value)
        if type(value) == 'vector2' then
            return true, value
        end

        if type(value) == 'table' then
            return type(value.x) == 'number' and type(value.y) == 'number', vector2(value.x, value.y)
        end

        return false
    end,
    ['vector3'] = function(value)
        if type(value) == 'vector3' then
            return true, value
        end

        if type(value) == 'table' then
            return type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number', vector3(value.x, value.y, value.z)
        end

        return false
    end,
    ['vector4'] = function(value)
        if type(value) == 'vector4' then
            return true, value
        end

        if type(value) == 'table' then
            return type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number' and type(value.w) == 'number', vector4(value.x, value.y, value.z, value.w)
        end

        return false
    end,
    ['prop'] = function(value)
        if type(value) ~= 'table' then
            return false
        end

        local model = value.model
        local modelOk = type(model) == 'number' or (type(model) == 'string' and #model > 0)

        local c = value.coords
        local coordsOk = type(c) == 'vector3' or (type(c) == 'table' and type(c.x) == 'number' and type(c.y) == 'number' and type(c.z) == 'number')

        if not modelOk or not coordsOk then
            return false
        end

        return true, { model = model, coords = { x = c.x, y = c.y, z = c.z } }
    end,
}

local POSITION_FIELD_TYPES <const> = {
    vector3 = true,
    vector4 = true,
    prop = true,
}

local RESERVED_FIELD_NAMES <const> = {
    id = true,
    nodeType = true,
    nodeLabel = true,
    nodeDisabled = true,
    folderId = true,
    isMaster = true,
    masterNode = true,
    dormant = true,
    clientVisible = true,
    baseNode = true,
    _id = true,
    node_type = true,
    node_label = true,
    node_disabled = true,
    folder_id = true,
    parent_id = true,
    parent_field = true,
    parent_index = true,
}

local settingsTargets = {}

local settingsItemSyncs = {}

local pendingNodeRefs = nil

function m.GetNodeManager(nodeType)
    local managers = IS_SERVER and m.WorldRoot.nodeManagers or m.nodeManagers
    return managers and managers[nodeType]
end

function Nodes.GetClass(nodeType)
    local manager = m.GetNodeManager(nodeType)
    return manager and manager.nodeClass or nil
end

function Fields.IsChild(fieldDef)
    return fieldDef.type == 'node' and fieldDef.nodeType ~= nil
end

function Fields.Text(text)
    if rawtype(text) ~= 'string' then
        return text
    end

    return getLocaleKey(text) or text
end

function Fields.Label(fieldDef)
    return Fields.Text(fieldDef.label or fieldDef.name)
end

function Fields.Map(fields)
    local byName = {}

    for _, fieldDef in ipairs(fields) do
        byName[fieldDef.name] = fieldDef
    end

    return byName
end

function Fields.FindReservedName(nodeClass)
    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        if RESERVED_FIELD_NAMES[fieldDef.name] then
            return fieldDef.name
        end
    end

    return nil
end

function Errors.Msg(key, ...)
    return { key = key, args = { ... } }
end

function Errors.Wrap(err)
    if rawtype(err) == 'number' then
        return { code = err }
    end

    return err
end

function Errors.List(messages, separator)
    return { list = messages, sep = separator }
end

function Errors.Text(err)
    if err == nil then
        return nil
    end

    local kind = rawtype(err)

    if kind == 'string' then
        return err
    end

    if kind == 'table' then
        if err.code then
            return Errors.Text(err.code)
        end

        if err.list then
            local parts = {}

            for i = 1, #err.list do
                parts[i] = Errors.Text(err.list[i])
            end

            return table.concat(parts, err.sep or ' ')
        end

        local args, count = {}, #(err.args or {})

        for i = 1, count do
            local arg = err.args[i]

            args[i] = rawtype(arg) == 'table' and Errors.Text(arg) or arg
        end

        return i18n(err.key, table.unpack(args, 1, count))
    end

    local key = m.ErrorKeys[err] or m.ErrorKeys[m.MANAGE_ERRORS.UNKNOWN]

    return i18n(key, table.unpack(m.ErrorArgs[err] or {}))
end

local function coerceLeaf(fieldType, value)
    local lib = m.LIBRARIES and m.LIBRARIES[fieldType]
    if lib then
        if lib.nodeType and pendingNodeRefs and pendingNodeRefs[value] == lib.nodeType then
            return true, value
        end

        if lib.normalize then
            value = lib.normalize(value)
        end

        return lib.isExisting(value), value
    end

    local coerce = SIMPLE_TYPES[fieldType]
    if not coerce then
        return nil
    end

    return coerce(value)
end

local function clampToFieldRange(value, fieldDef)
    if type(value) ~= 'number' then
        return value
    end

    if fieldDef.min ~= nil and value < fieldDef.min then
        return fieldDef.min
    end

    if fieldDef.max ~= nil and value > fieldDef.max then
        return fieldDef.max
    end

    return value
end

local function isAllowedOption(fieldDef, value)
    local options = Fields.NormalizeOptions(fieldDef.options)
    if not options then
        return true
    end

    for _, opt in ipairs(options) do
        if opt.value == value then
            return true
        end
    end

    return false
end

local function isLeafField(fieldDef)
    return not fieldDef.isArray and fieldDef.type ~= 'group'
end

local function tiltAngle(value, key)
    local angle = rawtype(value) == 'table' and value[key] or 0
    return tonumber(angle)
end

local function scaleComponent(value, key)
    local raw = rawtype(value) == 'table' and value[key] or nil
    if raw == nil then
        return 1.0
    end
    local n = tonumber(raw)
    if not n then
        return nil
    end
    return math.max(0.25, math.min(4.0, n))
end

local function isScaleAxisModified(sx, sy, sz)
    return math.abs(sx - 1.0) > 0.002 or math.abs(sy - 1.0) > 0.002 or math.abs(sz - 1.0) > 0.002
end

local function withCoordsExtras(coords, value, hasTilt, hasScale)
    local out = {
        x = coords.x,
        y = coords.y,
        z = coords.z,
        w = coords.w,
    }

    if hasTilt then
        local pitch, roll = tiltAngle(value, 'pitch'), tiltAngle(value, 'roll')
        if not pitch or not roll then
            return false
        end
        out.pitch = pitch ~= 0 and pitch or nil
        out.roll = roll ~= 0 and roll or nil
    end

    if hasScale then
        local sx = scaleComponent(value, 'sx')
        local sy = scaleComponent(value, 'sy')
        local sz = scaleComponent(value, 'sz')
        if not sx or not sy or not sz then
            return false
        end
        if isScaleAxisModified(sx, sy, sz) then
            out.sx = sx
            out.sy = sy
            out.sz = sz
        end
    end

    return true, out
end

local function convertLeaf(fieldDef, value)
    if fieldDef.optional and (value == nil or value == '') then
        return true, value
    end

    local ok, v = coerceLeaf(fieldDef.type, value)

    if ok == nil then
        return nil
    end

    if not ok then
        return false
    end

    if (fieldDef.tilt or fieldDef.scalable) and fieldDef.type == 'vector4' then
        return withCoordsExtras(v, value, fieldDef.tilt == true, fieldDef.scalable == true)
    end

    v = clampToFieldRange(v, fieldDef)
    if not isAllowedOption(fieldDef, v) then
        return false
    end

    return true, v
end

local function describeRefusal(fieldDef, value)
    local lib = m.LIBRARIES and m.LIBRARIES[fieldDef.type]

    if value == nil or value == '' then
        return Errors.Msg('world_editor_refusal_empty')
    end

    if lib then
        return Errors.Msg('world_editor_refusal_unknown_in_library', tostring(value), Fields.Text(lib.label or fieldDef.type))
    end

    if fieldDef.options then
        return Errors.Msg('world_editor_refusal_not_proposed', tostring(value))
    end

    return Errors.Msg('world_editor_refusal_not_accepted', tostring(value))
end

local function arraySizeError(fieldDef, count, path)
    local minItems, maxItems = fieldDef.minItems, fieldDef.maxItems

    if maxItems and count > maxItems then
        return Errors.Msg('world_editor_list_too_long', path, maxItems, count)
    end

    if minItems and count < minItems and not (count == 0 and fieldDef.optional) then
        return Errors.Msg('world_editor_list_too_short', path, minItems, count)
    end

    return nil
end

local function isBlank(value)
    if rawtype(value) ~= 'table' then
        return value == nil
    end

    for _, item in pairs(value) do
        if not isBlank(item) then
            return false
        end
    end

    return true
end

local function isAbsentOptionalGroup(fieldDef, value)
    return fieldDef.optional and not fieldDef.isArray and isBlank(value)
end

local function convertField(fieldDef, value, strict, path, lenient)
    path = path or Fields.Label(fieldDef)

    if fieldDef.type == 'group' then
        if isAbsentOptionalGroup(fieldDef, value) then
            return true, fieldDef.default
        end

        local records = fieldDef.isArray and value or { value }

        if rawtype(records) ~= 'table' then
            if strict then
                return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_list_expected', path)
            end

            return true, {}
        end

        local out = {}

        for i, record in ipairs(records) do
            local recordPath = fieldDef.isArray and ('%s[%d]'):format(path, i) or path

            if rawtype(record) ~= 'table' then
                if strict then
                    return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_object_expected', recordPath)
                end

                out[#out + 1] = {}
            else
                local rec = {}

                for _, sub in ipairs(fieldDef.fields or {}) do
                    local sv = record[sub.name]
                    local subPath = ('%s › %s'):format(recordPath, Fields.Label(sub))
                    local ok, converted, detail

                    if sv == nil and strict then
                        if not sub.optional then
                            return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_required_field_missing', subPath)
                        end

                        ok, converted = true, sub.isArray and {} or sub.default
                    else
                        ok, converted, detail = convertField(sub, sv, strict, subPath, lenient)
                    end

                    if not ok then
                        return false, converted, detail
                    end

                    rec[sub.name] = converted
                end

                out[#out + 1] = rec
            end
        end

        if fieldDef.isArray then
            local sizeError = strict and not lenient and arraySizeError(fieldDef, #out, path)
            if sizeError then
                return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, sizeError
            end

            return true, out
        end

        return true, out[1] or {}
    end

    if fieldDef.isArray then
        if rawtype(value) ~= 'table' then
            if strict then
                return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_list_expected', path)
            end

            return true, {}
        end

        local arr = {}

        for i, item in ipairs(value) do
            local ok, v = convertLeaf(fieldDef, item)

            if ok then
                arr[#arr + 1] = v
            elseif ok == nil then
                if strict then
                    return nil, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_unhandled_field_type', tostring(fieldDef.type), path)
                end

                arr[#arr + 1] = item
            elseif strict then
                return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_value_refused_item', path, i, describeRefusal(fieldDef, item))
            else
                arr[#arr + 1] = item
            end
        end

        local sizeError = strict and not lenient and arraySizeError(fieldDef, #arr, path)
        if sizeError then
            return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, sizeError
        end

        return true, arr
    end

    local ok, v = convertLeaf(fieldDef, value)

    if ok then
        return true, v
    end

    if not strict then
        return true, value
    end

    if ok == nil then
        return nil, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_unhandled_field_type', tostring(fieldDef.type), path)
    end

    return false, m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES, Errors.Msg('world_editor_value_refused', path, describeRefusal(fieldDef, value))
end

function Fields.Convert(fieldDef, value, strict)
    return convertField(fieldDef, value, strict)
end

local function eachRecordLeaf(fieldDef, record, fn, context, path)
    if rawtype(record) ~= 'table' then
        return
    end

    for _, sub in ipairs(fieldDef.fields or {}) do
        local subPath = path and ('%s › %s'):format(path, Fields.Label(sub))
        Fields.EachLeaf(sub, record[sub.name], fn, context, subPath)
    end
end

function Fields.EachLeaf(fieldDef, value, fn, context, path)
    if fieldDef.type == 'group' and not fieldDef.isArray then
        eachRecordLeaf(fieldDef, value, fn, context, path)
        return
    end

    if not fieldDef.isArray then
        fn(context, fieldDef, value, path)
        return
    end

    if rawtype(value) ~= 'table' then
        return
    end

    for i, item in ipairs(value) do
        local itemPath = path and ('%s[%d]'):format(path, i)

        if fieldDef.type == 'group' then
            eachRecordLeaf(fieldDef, item, fn, context, itemPath)
        else
            fn(context, fieldDef, item, itemPath)
        end
    end
end

local normalizedOptions = setmetatable({}, { __mode = 'k' })

function Fields.NormalizeOptions(rawOptions)
    if rawtype(rawOptions) ~= 'table' or #rawOptions == 0 then
        return nil
    end

    local cached = normalizedOptions[rawOptions]

    if cached then
        return cached
    end

    local options = {}
    for i, opt in ipairs(rawOptions) do
        if rawtype(opt) == 'table' then
            options[i] = { label = opt.label, value = opt.value }
        else
            options[i] = { label = opt, value = i }
        end
    end

    normalizedOptions[rawOptions] = options

    return options
end

function Fields.Serialize(fields, fieldValues, lenient)
    local INVALID <const> = m.MANAGE_ERRORS.INVALID_NODE_FIELD_VALUES
    local out = {}
    local substituted

    for _, fieldDef in ipairs(fields) do
        local value = fieldValues[fieldDef.name]

        if value == nil then
            if not fieldDef.optional and not (lenient and fieldDef.type == 'node') then
                return false, INVALID, Errors.Msg('world_editor_required_field_missing', Fields.Label(fieldDef))
            end

            out[fieldDef.name] = fieldDef.isArray and {} or nil

        elseif fieldDef.type == 'node' then
            local subClass = Nodes.GetClass(fieldDef.nodeType)
            if not subClass then
                return false, INVALID, Errors.Msg('world_editor_unknown_node_type_on_field', tostring(fieldDef.nodeType), Fields.Label(fieldDef))
            end

            if type(value) ~= 'table' then
                return false, INVALID, Errors.Msg('world_editor_object_expected', Fields.Label(fieldDef))
            end

            local items = fieldDef.isArray and value or { value }
            local arr = {}

            for i, item in ipairs(items) do
                local ok, res, detail, subSubstituted = Fields.Serialize(subClass.GetEditorFields(), item, lenient)

                if not ok and not lenient then
                    local subPath = fieldDef.isArray and ('%s[%d]'):format(Fields.Label(fieldDef), i) or Fields.Label(fieldDef)
                    return false, res, Errors.Msg('world_editor_detail_path', subPath, detail or '')
                end

                if ok then
                    if subSubstituted then
                        substituted = substituted or {}
                        substituted[#substituted + 1] = fieldDef.name
                    end

                    arr[#arr + 1] = res
                end
            end

            out[fieldDef.name] = fieldDef.isArray and arr or arr[1]

        else
            local ok, converted, detail = convertField(fieldDef, value, true, nil, lenient)

            if ok then
                out[fieldDef.name] = converted

            elseif ok == false and fieldDef.optional and isLeafField(fieldDef) then
                out[fieldDef.name] = fieldDef.default
                substituted = substituted or {}
                substituted[#substituted + 1] = fieldDef.name

            else
                return false, converted, detail
            end
        end
    end

    return true, out, nil, substituted
end

function Fields.SerializeNode(nodeClass, fieldValues, lenient)
    return Fields.Serialize(nodeClass.GetEditorFields(), fieldValues, lenient)
end

function m.SerializeNodeFields(nodeClass, fieldValues, lenient)
    return Fields.SerializeNode(nodeClass, fieldValues, lenient)
end

function Fields.WithPendingRefs(refs, fn, ...)
    local previous = pendingNodeRefs
    pendingNodeRefs = refs
    local results = table.pack(pcall(fn, ...))
    pendingNodeRefs = previous

    if not results[1] then
        error(results[2], 0)
    end

    return table.unpack(results, 2, results.n)
end

local function applyField(node, fieldDef, value)
    if fieldDef.type == 'node' then
        if fieldDef.isArray then
            if node[fieldDef.name] == nil then
                node[fieldDef.name] = rawtype(value) == 'table' and value or {}
            end

            return true
        end

        local sub = node[fieldDef.name]
        if rawtype(value) ~= 'table' or rawtype(sub) ~= 'table' then
            return false
        end

        Fields.ApplyNode(sub, value)
        return true
    end

    local ok, converted

    if isLeafField(fieldDef) then
        ok, converted = convertLeaf(fieldDef, value)
    else
        ok, converted = convertField(fieldDef, value, true)
    end

    if ok == false then
        return false
    end

    if ok == nil then
        converted = value
    end

    node[fieldDef.name] = converted

    return true
end

function Fields.Apply(target, fields, values)
    local fieldMap = Fields.Map(fields)

    local rejected
    for name, value in pairs(values) do
        local fieldDef = fieldMap[name]
        if fieldDef and not applyField(target, fieldDef, value) then
            rejected = rejected or {}
            rejected[#rejected + 1] = name
        end
    end

    return rejected
end

function Fields.ApplyNode(node, values)
    return Fields.Apply(node, node.GetEditorFields(), values)
end

function m.ApplyNodeFields(node, values)
    return Fields.ApplyNode(node, values)
end

local function valuesEqual(a, b)
    if a == b then
        return true
    end

    if rawtype(a) ~= 'table' or rawtype(b) ~= 'table' then
        return false
    end

    for key, value in pairs(a) do
        if not valuesEqual(value, b[key]) then
            return false
        end
    end

    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end

    return true
end

function Values.Equal(a, b)
    return valuesEqual(a, b)
end

local function isSequence(value)
    return rawtype(value) == 'table' and #value > 0
end

local function isRecord(value)
    return rawtype(value) == 'table' and #value == 0 and next(value) ~= nil
end

function Values.Merge(target, values)
    for name, value in pairs(values) do
        if isRecord(value) and isRecord(target[name]) then
            Values.Merge(target[name], value)
        else
            target[name] = value
        end
    end
end

function Values.MergeLive(data, live)
    for key, value in pairs(live) do
        local current = data[key]

        if rawtype(value) == 'table' and rawtype(current) == 'table' then
            Values.MergeLive(current, value)
        else
            data[key] = value
        end
    end
end

function Values.CleanName(value)
    if rawtype(value) ~= 'string' or #value > m.MAX_NAME_LENGTH then
        return nil
    end

    local name = value:match('^%s*(.-)%s*$')
    local length = utf8.len(name) or #name

    if length == 0 or length > m.MAX_NAME_LENGTH then
        return nil
    end

    return name
end

function Values.Overlaid(reference, value)
    if not isRecord(reference) or not isRecord(value) then
        return value
    end

    local out = table.clone(reference)

    for name, sub in pairs(value) do
        out[name] = Values.Overlaid(reference[name], sub)
    end

    return out
end

local function diffValues(previous, data)
    local changed, nested, removed
    local hasChange = false

    for key, value in pairs(data) do
        local prev = previous[key]

        if rawtype(value) == 'table' and rawtype(prev) == 'table'
            and not isSequence(value) and not isSequence(prev) then
            local subPatch = diffValues(prev, value)

            if subPatch then
                nested = nested or {}
                nested[key] = subPatch
                hasChange = true
            end
        elseif not valuesEqual(prev, value) then
            changed = changed or {}
            changed[key] = value
            hasChange = true
        end
    end

    for key in pairs(previous) do
        if data[key] == nil then
            removed = removed or {}
            removed[#removed + 1] = key
            hasChange = true
        end
    end

    if not hasChange then
        return nil
    end

    return { changed = changed, nested = nested, removed = removed }
end

function Values.Diff(previous, data)
    return diffValues(previous, data)
end

local function eachChild(node, fn, context, stopOnResult)
    if rawtype(node.GetEditorFields) ~= 'function' then
        return nil
    end

    for _, fieldDef in ipairs(node.GetEditorFields()) do
        local value = node[fieldDef.name]

        if Fields.IsChild(fieldDef) and rawtype(value) == 'table' then
            if fieldDef.isArray then
                for index, child in ipairs(value) do
                    if rawtype(child) == 'table' then
                        local result, extra = fn(context, child, fieldDef, index, node)

                        if stopOnResult and result ~= nil then
                            return result, extra
                        end
                    end
                end
            else
                local result, extra = fn(context, value, fieldDef, nil, node)

                if stopOnResult and result ~= nil then
                    return result, extra
                end
            end
        end
    end

    return nil
end

local function walkTree(walk, node, fieldDef, index, parent)
    if not walk.bottomUp then
        local result, extra = walk.fn(walk.context, node, fieldDef, index, parent)

        if walk.stopOnResult and result ~= nil then
            return result, extra
        end
    end

    local result, extra = eachChild(node, walkTree, walk, walk.stopOnResult)

    if result ~= nil then
        return result, extra
    end

    if walk.bottomUp then
        walk.fn(walk.context, node, fieldDef, index, parent)
    end

    return nil
end

function Tree.EachChild(node, fn, context)
    eachChild(node, fn, context, false)
end

function Tree.FindChild(node, fn, context)
    return eachChild(node, fn, context, true)
end

function Tree.Each(root, fn, context)
    walkTree({ fn = fn, context = context, stopOnResult = false, bottomUp = false }, root)
end

function Tree.EachBottomUp(root, fn, context)
    walkTree({ fn = fn, context = context, stopOnResult = false, bottomUp = true }, root)
end

function Tree.Find(root, fn, context)
    return walkTree({ fn = fn, context = context, stopOnResult = true, bottomUp = false }, root)
end

local function anyChild()
    return true
end

function Tree.HasChildren(node)
    return Tree.FindChild(node, anyChild) == true
end

local function collectChildIds(acc, child, fieldDef)
    if child.id then
        Tree.CollectIds(child, fieldDef.nodeType, acc)
    end
end

function Tree.CollectIds(node, nodeType, acc)
    acc = acc or {}
    acc[#acc + 1] = { nodeType = nodeType, id = node.id }

    Tree.EachChild(node, collectChildIds, acc)

    return acc
end

local function registerChild(master, child, fieldDef)
    if not child.id then
        return
    end

    child.dormant = master.dormant

    local manager = m.GetNodeManager(fieldDef.nodeType)
    if manager then
        local existing = manager:FindNode(child.id)
        if existing ~= child then
            if existing then
                manager:RemoveNode(child.id)
            end

            manager:AddNode(child)
        end
    end

    child.masterNode = master
    Tree.EachChild(child, registerChild, master)
end

function Tree.RegisterChildren(node, master)
    Tree.EachChild(node, registerChild, master or node)
end

local function unregisterChild(_, child, fieldDef)
    if not child.id then
        return
    end

    local manager = m.GetNodeManager(fieldDef.nodeType)
    if manager then
        manager:RemoveNode(child.id)
    end

    Tree.EachChild(child, unregisterChild)
end

function Tree.UnregisterChildren(node)
    Tree.EachChild(node, unregisterChild)
end

local function destroyNode(_, node)
    node:Destroy()
end

function Tree.Destroy(node)
    Tree.EachBottomUp(node, destroyNode)
end

local function toPosition(value)
    local t = rawtype(value)
    if t ~= 'vector3' and t ~= 'vector4' and t ~= 'table' then
        return nil
    end

    if type(value.x) ~= 'number' or type(value.y) ~= 'number' or type(value.z) ~= 'number' then
        return nil
    end

    if value.x == 0 and value.y == 0 and value.z == 0 then
        return nil
    end

    local heading = nil
    if t ~= 'vector3' and type(value.w) == 'number' then
        heading = value.w
    end

    return vector3(value.x, value.y, value.z), heading
end

local function toFieldPosition(fieldDef, value)
    if fieldDef.type == 'prop' then
        return toPosition(rawtype(value) == 'table' and value.coords or nil)
    end

    return toPosition(value)
end

function Positions.Center(positions)
    if rawtype(positions) ~= 'table' then
        return nil
    end

    local sum, count = vector3(0.0, 0.0, 0.0), 0

    for _, value in ipairs(positions) do
        local coords = toPosition(value)
        if coords then
            sum = sum + coords
            count = count + 1
        end
    end

    if count == 0 then
        return nil
    end

    return sum / count
end

function m.GetPositionsCenter(positions)
    return Positions.Center(positions)
end

function Positions.CreateTransform(transform)
    local pivot = transform.pivot or { x = 0.0, y = 0.0, z = 0.0 }
    local delta = transform.delta or { x = 0.0, y = 0.0, z = 0.0 }
    local yaw = tonumber(transform.yaw) or 0.0
    local radians = math.rad(yaw)

    local scale = rawtype(transform.scale) == 'table' and {
        x = math.max(0.25, math.min(4.0, tonumber(transform.scale.x) or 1.0)),
        y = math.max(0.25, math.min(4.0, tonumber(transform.scale.y) or 1.0)),
        z = math.max(0.25, math.min(4.0, tonumber(transform.scale.z) or 1.0)),
    } or nil

    return {
        pivot = vector3(pivot.x + 0.0, pivot.y + 0.0, pivot.z + 0.0),
        delta = vector3(delta.x + 0.0, delta.y + 0.0, delta.z + 0.0),
        yaw = yaw,
        pitch = tonumber(transform.pitch),
        roll = tonumber(transform.roll),
        scale = scale,
        cos = math.cos(radians),
        sin = math.sin(radians),
    }
end

function Positions.TransformPoint(point, transform)
    local dx, dy = point.x - transform.pivot.x, point.y - transform.pivot.y

    return vector3(
        transform.pivot.x + dx * transform.cos - dy * transform.sin + transform.delta.x,
        transform.pivot.y + dx * transform.sin + dy * transform.cos + transform.delta.y,
        point.z + transform.delta.z
    )
end

function Positions.TransformHeading(heading, transform)
    return (heading + transform.yaw) % 360.0
end

local function setCoordsExtras(out, transform, isTilted, isScalable)
    if isTilted and transform.pitch ~= nil and transform.roll ~= nil then
        out.pitch = transform.pitch ~= 0 and transform.pitch or nil
        out.roll = transform.roll ~= 0 and transform.roll or nil
    end

    if isScalable and transform.scale ~= nil then
        local sx, sy, sz = transform.scale.x, transform.scale.y, transform.scale.z
        if isScaleAxisModified(sx, sy, sz) then
            out.sx = sx
            out.sy = sy
            out.sz = sz
        else
            out.sx = nil
            out.sy = nil
            out.sz = nil
        end
    end

    return out
end

local function transformVector(value, transform, isHeaded, isTilted, isScalable)
    local point = Positions.TransformPoint(value, transform)
    local valueType = rawtype(value)

    if valueType == 'vector3' then
        return point
    end

    if valueType == 'vector4' then
        local heading = isHeaded and Positions.TransformHeading(value.w, transform) or value.w

        if isTilted or isScalable then
            return setCoordsExtras({ x = point.x, y = point.y, z = point.z, w = heading }, transform, isTilted, isScalable)
        end

        return vector4(point.x, point.y, point.z, heading)
    end

    local out = table.clone(value)
    out.x, out.y, out.z = point.x, point.y, point.z

    if isHeaded and type(value.w) == 'number' then
        out.w = Positions.TransformHeading(value.w, transform)
    end

    if isTilted or isScalable then
        setCoordsExtras(out, transform, isTilted, isScalable)
    end

    return out
end

local function transformPosition(fieldDef, value, transform)
    if fieldDef.type == 'prop' then
        if rawtype(value) ~= 'table' or not toPosition(value.coords) then
            return value
        end

        local out = table.clone(value)
        out.coords = transformVector(value.coords, transform, false)

        return out
    end

    if not toPosition(value) then
        return value
    end

    return transformVector(value, transform, fieldDef.type == 'vector4', fieldDef.tilt == true, fieldDef.scalable == true)
end

local function nestedFieldsOf(fieldDef)
    if fieldDef.type == 'group' then
        return fieldDef.fields or {}
    end

    if fieldDef.type == 'node' then
        local subClass = Nodes.GetClass(fieldDef.nodeType)
        return subClass and subClass.GetEditorFields() or nil
    end

    return nil
end

local function transformFieldValues(fields, values, transform)
    local out = table.clone(values)

    for _, fieldDef in ipairs(fields) do
        local value = values[fieldDef.name]

        if value ~= nil and not fieldDef.relative and (not fieldDef.isArray or rawtype(value) == 'table') then
            local nested = nestedFieldsOf(fieldDef)
            local items = fieldDef.isArray and value or { value }
            local transformed = {}

            for i, item in ipairs(items) do
                if nested then
                    transformed[i] = rawtype(item) == 'table' and transformFieldValues(nested, item, transform) or item
                elseif POSITION_FIELD_TYPES[fieldDef.type] then
                    transformed[i] = transformPosition(fieldDef, item, transform)
                else
                    transformed[i] = item
                end
            end

            out[fieldDef.name] = fieldDef.isArray and transformed or transformed[1]
        end
    end

    return out
end

local function withValue(values, key, value)
    local out = table.clone(values)
    out[key] = value

    return out
end

local function locateKeyPosition(fields, values, transform)
    for _, fieldDef in ipairs(fields) do
        if not fieldDef.isArray and not fieldDef.relative and POSITION_FIELD_TYPES[fieldDef.type] then
            local value = values[fieldDef.name]
            local coords, heading = toFieldPosition(fieldDef, value)

            if coords then
                if not transform then
                    return coords, heading
                end

                return coords, heading, withValue(values, fieldDef.name, transformPosition(fieldDef, value, transform))
            end
        end
    end

    for _, fieldDef in ipairs(fields) do
        local value = values[fieldDef.name]
        local nested = fieldDef.isArray or fieldDef.type == 'group' or fieldDef.type == 'node'

        if nested and not fieldDef.relative and rawtype(value) == 'table' then
            local items = fieldDef.isArray and value or { value }
            local subClass = fieldDef.type == 'node' and Nodes.GetClass(fieldDef.nodeType)

            for index, item in ipairs(items) do
                local coords, heading, moved

                if fieldDef.type == 'group' and rawtype(item) == 'table' then
                    coords, heading, moved = locateKeyPosition(fieldDef.fields or {}, item, transform)
                elseif subClass and rawtype(item) == 'table' then
                    coords, heading, moved = Positions.LocateKey(subClass, item, transform)
                elseif POSITION_FIELD_TYPES[fieldDef.type] then
                    coords, heading = toFieldPosition(fieldDef, item)

                    if coords and transform then
                        moved = transformPosition(fieldDef, item, transform)
                    end
                end

                if coords then
                    if not transform then
                        return coords, heading
                    end

                    if fieldDef.isArray then
                        moved = withValue(value, index, moved)
                    end

                    return coords, heading, withValue(values, fieldDef.name, moved)
                end
            end
        end
    end

    return nil
end

local function ownFieldsOf(nodeClass)
    local fields = {}

    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        if fieldDef.type ~= 'node' then
            fields[#fields + 1] = fieldDef
        end
    end

    return fields
end

function Positions.LocateKey(nodeClass, values, transform)
    if rawtype(nodeClass) ~= 'table' or rawtype(values) ~= 'table' then
        return nil
    end

    if rawtype(nodeClass.GetEditorPosition) ~= 'function' then
        return locateKeyPosition(nodeClass.GetEditorFields(), values, transform)
    end

    local coords, heading = toPosition(nodeClass.GetEditorPosition(values))
    if not coords or not transform then
        return coords, heading
    end

    return coords, heading, transformFieldValues(ownFieldsOf(nodeClass), values, transform)
end

function Positions.ResolveNode(nodeClass, values)
    local coords, heading = Positions.LocateKey(nodeClass, values)
    return coords, heading
end

function Positions.ResolveTilt(nodeClass, values)
    if rawtype(nodeClass) ~= 'table' or rawtype(values) ~= 'table' or rawtype(nodeClass.GetEditorPosition) == 'function' then
        return nil
    end

    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        local value = values[fieldDef.name]

        if not fieldDef.isArray and not fieldDef.relative and POSITION_FIELD_TYPES[fieldDef.type] and toFieldPosition(fieldDef, value) then
            if not fieldDef.tilt then
                return nil
            end

            return tiltAngle(value, 'pitch') or 0.0, tiltAngle(value, 'roll') or 0.0
        end
    end

    return nil
end

function Positions.ResolveScale(nodeClass, values)
    if rawtype(nodeClass) ~= 'table' or rawtype(values) ~= 'table' or rawtype(nodeClass.GetEditorPosition) == 'function' then
        return nil
    end

    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        local value = values[fieldDef.name]

        if not fieldDef.isArray and not fieldDef.relative and POSITION_FIELD_TYPES[fieldDef.type] and toFieldPosition(fieldDef, value) then
            if not fieldDef.scalable then
                return nil
            end

            return {
                x = scaleComponent(value, 'sx') or 1.0,
                y = scaleComponent(value, 'sy') or 1.0,
                z = scaleComponent(value, 'sz') or 1.0,
            }
        end
    end

    return nil
end

function Positions.TransformKey(nodeClass, values, transform)
    local _, _, moved = Positions.LocateKey(nodeClass, values, transform)
    return moved
end

local function collectPositionChanges(nodeClass, nodeId, before, after, changes)
    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        local name = fieldDef.name
        local old, new = before[name], after[name]
        local subClass = fieldDef.type == 'node' and Nodes.GetClass(fieldDef.nodeType)

        if not subClass then
            if not Values.Equal(old, new) then
                changes[nodeId] = changes[nodeId] or {}
                changes[nodeId][name] = new
            end
        elseif old ~= new and rawtype(old) == 'table' and rawtype(new) == 'table' then
            local oldItems = fieldDef.isArray and old or { old }
            local newItems = fieldDef.isArray and new or { new }

            for i, item in ipairs(oldItems) do
                local moved = newItems[i]

                if moved ~= item and rawtype(item) == 'table' and rawtype(moved) == 'table' and item.id then
                    collectPositionChanges(subClass, item.id, item, moved, changes)
                end
            end
        end
    end
end

local function findField(fields, name)
    for _, fieldDef in ipairs(fields) do
        if fieldDef.name == name then
            return fieldDef
        end
    end

    return nil
end

local function withStep(steps, step)
    local out = table.clone(steps)
    out[#out + 1] = step

    return out
end

local function collectPoints(fields, values, steps, prefix, out)
    for _, fieldDef in ipairs(fields) do
        local value = values[fieldDef.name]

        if value ~= nil and fieldDef.type ~= 'node' and not fieldDef.hidden and not fieldDef.relative then
            local items = fieldDef.isArray and value or { value }

            if rawtype(items) == 'table' then
                local label = Fields.Label(fieldDef)

                for index, item in ipairs(items) do
                    local itemLabel = fieldDef.isArray and ('%s %d'):format(label, index) or label
                    local fullLabel = prefix and ('%s › %s'):format(prefix, itemLabel) or itemLabel
                    local path = withStep(steps, { field = fieldDef.name, index = fieldDef.isArray and index or nil })

                    if fieldDef.type == 'group' then
                        if rawtype(item) == 'table' then
                            collectPoints(fieldDef.fields or {}, item, path, fullLabel, out)
                        end
                    elseif POSITION_FIELD_TYPES[fieldDef.type] then
                        local coords, heading = toFieldPosition(fieldDef, item)

                        if coords then
                            out[#out + 1] = { path = path, label = fullLabel, x = coords.x, y = coords.y, z = coords.z, w = heading }
                        end
                    end
                end
            end
        end
    end
end

local function findKeyPoint(points, key)
    local nested

    for i, point in ipairs(points) do
        if point.x == key.x and point.y == key.y and point.z == key.z then
            if #point.path == 1 and not point.path[1].index then
                return i
            end

            nested = nested or i
        end
    end

    return nested
end

function Positions.ListPoints(nodeClass, values)
    local points = {}

    if rawtype(nodeClass) ~= 'table' or rawtype(values) ~= 'table' then
        return points
    end

    collectPoints(nodeClass.GetEditorFields(), values, {}, nil, points)

    local key = Positions.LocateKey(nodeClass, values)
    local keyIndex = key and #points == 1 and findKeyPoint(points, key)

    if keyIndex then
        table.remove(points, keyIndex)
    end

    return points
end

local function moveAlongPath(fields, values, steps, depth, transform)
    local step = steps[depth]
    local fieldDef = rawtype(step) == 'table' and findField(fields, step.field)
    local value = fieldDef and values[fieldDef.name]

    if not fieldDef or fieldDef.relative or value == nil then
        return values
    end

    local isLast = depth == #steps

    local function moveItem(item)
        if isLast then
            return POSITION_FIELD_TYPES[fieldDef.type] and transformPosition(fieldDef, item, transform) or item
        end

        if fieldDef.type == 'group' and rawtype(item) == 'table' then
            return moveAlongPath(fieldDef.fields or {}, item, steps, depth + 1, transform)
        end

        return item
    end

    local out = table.clone(values)

    if step.index then
        local items = rawtype(value) == 'table' and value or nil

        if not items or items[step.index] == nil then
            return values
        end

        local list = table.clone(items)
        list[step.index] = moveItem(items[step.index])
        out[fieldDef.name] = list
    else
        out[fieldDef.name] = moveItem(value)
    end

    return out
end

function Positions.MovePoints(nodeClass, values, transform, paths)
    local fields = nodeClass.GetEditorFields()
    local moved = values

    for _, steps in ipairs(paths) do
        moved = moveAlongPath(fields, moved, steps, 1, transform)
    end

    return moved
end

function Positions.Changes(nodeClass, nodeId, values, transform, whole, points)
    local changes = {}

    if rawtype(nodeClass) ~= 'table' or rawtype(values) ~= 'table' or rawtype(transform) ~= 'table' then
        return changes
    end

    local prepared = Positions.CreateTransform(transform)
    local pointPaths = rawtype(points) == 'table' and points or nil
    local moved

    if pointPaths and #pointPaths > 0 then
        moved = Positions.MovePoints(nodeClass, values, prepared, pointPaths)
    elseif whole then
        moved = transformFieldValues(nodeClass.GetEditorFields(), values, prepared)
    else
        moved = Positions.TransformKey(nodeClass, values, prepared)
    end

    if moved then
        collectPositionChanges(nodeClass, nodeId, values, moved, changes)
    end

    return changes
end

function Fields.Describe(field, describe)
    local subFields

    if field.type == 'group' and field.fields then
        subFields = {}

        for i, sub in ipairs(field.fields) do
            subFields[i] = Fields.Describe(sub, describe)
        end
    end

    local library = m.LIBRARIES and m.LIBRARIES[field.type] or nil

    return describe(field, library, Fields.NormalizeOptions(field.options), subFields)
end

local function initialFieldValue(field, options)
    if field.default ~= nil then
        return field.default
    end

    if options and not field.optional then
        return options[1] and options[1].value
    end

    return FIELD_DEFAULTS[field.type]
end

local function editorField(field, library, options, subFields)
    local entry = {
        key = field.name,
        label = field.label or field.name,
        help = field.help,
        section = field.section,
        type = library and 'library' or (options and 'dropdown' or (FIELD_TYPE_MAP[field.type] or field.type)),
        optional = field.optional or false,
        libraryType = library and field.type or nil,
        hasCurrent = library and library.getCurrent ~= nil or nil,
        dependsOn = library and field.dependsOn or nil,
        libraryContext = library and field.libraryContext or nil,
        options = options,
        min = field.min,
        max = field.max,
        tilt = field.tilt or nil,
        scalable = field.scalable or nil,
        minItems = field.minItems,
        maxItems = field.maxItems,
        fixedItems = field.fixedItems or nil,
        hidden = field.hidden or nil,
        autoNumber = field.autoNumber,
        itemLink = field.itemLink,
        value = field.isArray and {} or initialFieldValue(field, options),
        nodeType = field.nodeType or nil,
        childDefaults = field.childDefaults,
        isArray = field.isArray or false,
        route = field.route or nil,
        routeStop = field.routeStop,
        routeFrom = field.routeFrom,
        modelField = field.modelField,
        modelOffset = field.modelOffset,
        angles = field.angles or nil,
        attachPreview = field.attachPreview and {
            kind = field.attachPreview.kind,
            modelField = field.attachPreview.modelField,
            rotationField = field.attachPreview.rotationField,
        } or nil,
        placement = field.placement and {
            modelField = field.placement.modelField,
            rotationField = field.placement.rotationField,
            noOffsetField = field.placement.noOffsetField,
        } or nil,
        fields = subFields,
    }

    if subFields and not field.isArray and entry.value == nil then
        local record = {}

        for _, sub in ipairs(subFields) do
            record[sub.key] = sub.value
        end

        entry.value = record
    end

    return entry
end

function Fields.BuildEditorField(field)
    return Fields.Describe(field, editorField)
end

local function spawnFieldValue(field, spawnCoords)
    if field.type == 'vector4' then
        return { x = spawnCoords.x, y = spawnCoords.y, z = spawnCoords.z, w = spawnCoords.w or 0.0 }
    end

    return { x = spawnCoords.x, y = spawnCoords.y, z = spawnCoords.z }
end

local function applySpawnPosition(field, entry, spawnCoords)
    if field.isArray then
        return
    end

    if field.spawnPosition and SPAWN_POSITION_TYPES[field.type] then
        entry.value = spawnFieldValue(field, spawnCoords)
        return
    end

    if field.type ~= 'group' or not field.fields or rawtype(entry.value) ~= 'table' then
        return
    end

    local record = {}
    for key, value in pairs(entry.value) do
        record[key] = value
    end

    for index, sub in ipairs(field.fields) do
        local subEntry = entry.fields and entry.fields[index]

        if subEntry then
            applySpawnPosition(sub, subEntry, spawnCoords)
            record[sub.name] = subEntry.value
        end
    end

    entry.value = record
end

function Fields.BuildDefaults(nodeClass, spawnCoords)
    local values = {}

    for _, field in ipairs(nodeClass.GetEditorFields()) do
        local entry = Fields.BuildEditorField(field)

        if spawnCoords then
            applySpawnPosition(field, entry, spawnCoords)
        end

        values[field.name] = entry.value
    end

    return values
end

local function addLibraryLabel(labels, leafDef, value)
    local lib = m.LIBRARIES[leafDef.type]
    if value == nil or not lib or not lib.getLabel then
        return
    end

    local byValue = labels[leafDef.type]
    if not byValue then
        byValue = {}
        labels[leafDef.type] = byValue
    end

    byValue[tostring(value)] = lib.getLabel(value)
end

function Fields.AddLibraryLabels(labels, fieldDef, value)
    Fields.EachLeaf(fieldDef, value, addLibraryLabel, labels)
end

function Settings.FieldKey(settingsId, fieldName)
    return ('%s|%s'):format(settingsId, fieldName)
end

function Settings.SplitFieldKey(key)
    if rawtype(key) ~= 'string' then
        return nil, nil
    end

    return key:match('^([^|]+)|(.+)$')
end

function m.RegisterSettingsTarget(settingsId, moduleName, getConfig)
    if not Modules.Get(moduleName) or rawtype(getConfig) ~= 'function' then
        IO.Warn(('World editor: cannot bind the settings target %s to %s'):format(tostring(settingsId), tostring(moduleName)))
        return
    end

    settingsTargets[settingsId] = { module = moduleName, getConfig = getConfig }
end

function Settings.RegisteredTargetIds()
    local ids = {}

    for settingsId in pairs(settingsTargets) do
        ids[#ids + 1] = settingsId
    end

    return ids
end

function Settings.GetModule(settingsId)
    local target = settingsTargets[settingsId]
    return Modules.Get(target and target.module or settingsId)
end

function Settings.GetConfig(settingsId)
    local module = Settings.GetModule(settingsId)
    if not module then
        return nil, nil
    end

    local target = settingsTargets[settingsId]
    local cfg

    if target then
        cfg = target.getConfig()
    else
        cfg = module:CFG()
    end

    return rawtype(cfg) == 'table' and cfg or nil, module
end

function Settings.SyncItems()
    for i = 1, #settingsItemSyncs do
        local ok, err = pcall(settingsItemSyncs[i])

        if not ok then
            IO.Warn(('World editor: settings items sync failed: %s'):format(tostring(err)))
        end
    end

    table.wipe(settingsItemSyncs)
end

function m.BindSettingsItems(moduleName, buildItems)
    local module = Modules.Get(moduleName)
    if not module or rawtype(buildItems) ~= 'function' then
        IO.Warn(('World editor: cannot bind the settings items of %s'):format(tostring(moduleName)))
        return
    end

    local function syncItems()
        SEED.SyncOwnedItems(moduleName, buildItems())
    end

    if IS_SERVER then
        settingsItemSyncs[#settingsItemSyncs + 1] = syncItems
    end

    module:On('settingsInit', syncItems)
    module:On('settingsChanged', syncItems)
end

function m.HasSettingChanged(changed, ...)
    if rawtype(changed) ~= 'table' then
        return false
    end

    for i = 1, select('#', ...) do
        local name = select(i, ...)

        for j = 1, #changed do
            if changed[j] == name then
                return true
            end
        end
    end

    return false
end
