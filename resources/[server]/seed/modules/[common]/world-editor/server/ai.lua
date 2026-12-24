--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local Ai = m.Ai
local Errors = m.MANAGE_ERRORS

local MAX_STEPS <const> = 12
local MAX_MESSAGES <const> = 60
local CONFIRM_TIMEOUT <const> = 120000
local PROBE_TIMEOUT <const> = 10000
local LIST_LIMIT <const> = 40

local sessions = {}
local probeCounter = 0

Ai.probes = {}

local SYSTEM_PROMPT <const> = [=[
You are the assistant of the SEED world editor. Staff use you to inspect and edit world nodes (blips, objects, vehicles, shops, garages, doors, NPCs...), folders and module settings through tools.

Rules:
- Answer in the language of the user. Be short and concrete.
- Use tools to read before you write. Never invent node ids, node types, field names or models: call list_node_types, get_node_type_schema, search_nodes or get_node first.
- Coordinates are {x, y, z} tables, headings are numbers.
- When you mention a node, folder or settings page, write it as [[node:ID|label]], [[folder:ID|label]] or [[settings:ID|label]] so the editor can link it.
- Destructive tools ask the staff for confirmation. Fill the "reason" argument with one short sentence in the user's language.
- If a request is ambiguous, ask one short question instead of guessing.
- In voice mode answer in one or two plain sentences without markdown.
]=]

local function vector(args, prefix)
    local source = prefix and args[prefix] or args

    if type(source) ~= 'table' then
        return nil
    end

    local x, y, z = tonumber(source.x), tonumber(source.y), tonumber(source.z)

    if x and y and z then
        return vector3(x, y, z)
    end

    return nil
end

local function sessionOf(player)
    local session = sessions[player.source]

    if not session then
        session = { messages = {}, busy = false, epoch = 0, decision = nil }
        sessions[player.source] = session
    end

    return session
end

local function emit(player, event)
    m:EmitClient('worldEditorAiEvent', player.source, event)
end

local function undoLabel(player)
    local session = m.Sessions.Get(player.source)
    local action = session and session.history[#session.history]

    return action and action.ai and action.label or nil
end

local function emitError(player, code)
    emit(player, {
        type = 'error',
        message = { key = m.ErrorKeys[code] or 'world_editor_error_unknown' },
        undo = undoLabel(player),
    })
end

local function readyClient()
    local client = Modules.Get('openrouter')

    if not client or not client.IsConfigured() then
        return nil, Errors.AI_UNAVAILABLE
    end

    return client
end

local function encode(value)
    local ok, encoded = pcall(json.encode, value == nil and {} or value)

    return ok and encoded or '{}'
end

local function decodeArguments(raw)
    if type(raw) == 'table' then
        return raw
    end

    if type(raw) ~= 'string' or raw == '' then
        return {}
    end

    local ok, decoded = pcall(json.decode, raw)

    return ok and type(decoded) == 'table' and decoded or {}
end

local function nodeSummary(record)
    local coords = m.Store.ResolveCoords(record)

    return {
        id = record.id,
        label = record.label,
        nodeType = record.nodeType,
        folderId = record.folderId or 'root',
        disabled = record.disabled == true or nil,
        position = coords and { x = coords.x, y = coords.y, z = coords.z } or nil,
    }
end

local function limitOf(args)
    return math.max(1, math.min(tonumber(args.limit) or LIST_LIMIT, 100))
end

local function commit(player, label, snapshots, updated, removed)
    m.Sync.Nodes(updated, removed, player)

    if #snapshots > 0 then
        m.History.Push(player, { label = label, snapshots = snapshots, ai = true })
    end
end

local function awaitDecision(player, session, summary)
    local epoch = session.epoch

    session.decision = nil

    emit(player, { type = 'confirm', summary = summary, undo = undoLabel(player) })

    local deadline = GetGameTimer() + CONFIRM_TIMEOUT

    while session.decision == nil and session.epoch == epoch and GetGameTimer() < deadline do
        Wait(100)
    end

    local decision = session.decision
    session.decision = nil

    return decision == 'confirm'
end

local function probe(player, kind, payload)
    probeCounter = probeCounter + 1

    local id = ('%d:%d'):format(player.source, probeCounter)
    local entry = { playerId = player.source }

    Ai.probes[id] = entry

    m:EmitClient('worldEditorAiProbe', player.source, id, kind, payload)

    local deadline = GetGameTimer() + PROBE_TIMEOUT

    while entry.result == nil and GetGameTimer() < deadline do
        Wait(50)
    end

    Ai.probes[id] = nil

    return entry.result
end

function Ai.ProbeResult(player, id, result)
    local entry = type(id) == 'string' and Ai.probes[id] or nil

    if entry and entry.playerId == player.source then
        entry.result = result == nil and false or result
    end
end

local function defaultsOf(nodeType)
    local manager = m.GetNodeManager(nodeType)

    if not manager then
        return {}
    end

    local ok, defaults = pcall(m.Fields.BuildDefaults, manager.nodeClass, nil)

    return ok and type(defaults) == 'table' and defaults or {}
end

local function validate(nodeType, fields)
    local ok, detail = m.Store.SerializeValues(nodeType, fields, false)

    if ok then
        return true
    end

    return false, ('invalid field values: %s'):format(encode(detail):sub(1, 400))
end

local function fieldSchema(field)
    local sub = nil

    if field.fields then
        sub = {}

        for i = 1, #field.fields do
            sub[i] = fieldSchema(field.fields[i])
        end
    end

    return {
        name = field.name,
        type = field.type,
        label = m.Fields.Text(field.label or field.name),
        isArray = field.isArray or nil,
        optional = field.optional or nil,
        nodeType = field.nodeType,
        options = field.options and m.Fields.NormalizeOptions(field.options) or nil,
        fields = sub,
    }
end

local function typeInfo(nodeType, manager)
    local props = manager.nodeClass.GetEditorProperties() or {}

    return {
        type = nodeType,
        label = m.Fields.Text(props.label or nodeType),
        description = m.Fields.Text(props.description or ''),
        module = manager.moduleName,
    }
end

local HANDLERS = {}

function HANDLERS.list_node_types()
    local list = {}

    for nodeType, manager in pairs(m.WorldRoot.nodeManagers) do
        list[#list + 1] = typeInfo(nodeType, manager)
    end

    table.sort(list, function(a, b)
        return a.type < b.type
    end)

    return { nodeTypes = list }
end

function HANDLERS.get_node_type_schema(_, _, args)
    local manager = m.WorldRoot.nodeManagers[args.nodeType]

    if not manager then
        return nil, 'unknown node type'
    end

    local fields = {}

    for i, field in ipairs(manager.nodeClass.GetEditorFields()) do
        fields[i] = fieldSchema(field)
    end

    return { info = typeInfo(args.nodeType, manager), fields = fields, defaults = defaultsOf(args.nodeType) }
end

function HANDLERS.browse_folders(player, _, args)
    local folderId = type(args.folderId) == 'string' and args.folderId or 'root'

    if folderId ~= 'root' and not m.Store.GetFolder(folderId) then
        return nil, 'folder not found'
    end

    local children, nodes = m.Folders.Listing(player, folderId)
    local folders, entries = {}, {}

    for id, entry in pairs(children) do
        folders[#folders + 1] = { id = id, name = entry.name }
    end

    for id, entry in pairs(nodes) do
        entries[#entries + 1] = { id = id, label = entry.label, nodeType = entry.nodeType }
    end

    return { folderId = folderId, path = m.Folders.Path(folderId), folders = folders, nodes = entries }
end

function HANDLERS.create_folder(player, _, args)
    local folder, err = m.Folders.Create(args.parentId, args.name, player)

    if not folder then
        return nil, m.ErrorKeys[err] or 'could not create folder'
    end

    return { id = folder.id, name = folder.name }
end

function HANDLERS.search_nodes(_, _, args)
    local needle = type(args.query) == 'string' and args.query:lower() or ''
    local found = {}

    for _, record in pairs(m.Store.nodes) do
        if (not args.nodeType or record.nodeType == args.nodeType)
            and (not args.folderId or (record.folderId or 'root') == args.folderId)
            and (needle == '' or (record.label or ''):lower():find(needle, 1, true)) then
            found[#found + 1] = nodeSummary(record)
        end
    end

    table.sort(found, function(a, b)
        return (a.label or ''):lower() < (b.label or ''):lower()
    end)

    for i = #found, limitOf(args) + 1, -1 do
        found[i] = nil
    end

    return { nodes = found }
end

function HANDLERS.get_node(_, _, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local summary = nodeSummary(record)
    summary.fields = record.values or {}

    return summary
end

function HANDLERS.get_nodes_near(_, _, args)
    local center = vector(args)

    if not center then
        return nil, 'x, y and z are required'
    end

    local radius = tonumber(args.radius) or 50.0
    local found = {}

    for _, record in pairs(m.Store.nodes) do
        local coords = (not args.nodeType or record.nodeType == args.nodeType) and m.Store.ResolveCoords(record) or nil

        if coords and #(coords - center) <= radius then
            local summary = nodeSummary(record)
            summary.distance = math.floor(#(coords - center) * 100 + 0.5) / 100
            found[#found + 1] = summary
        end
    end

    table.sort(found, function(a, b)
        return a.distance < b.distance
    end)

    for i = #found, limitOf(args) + 1, -1 do
        found[i] = nil
    end

    return { nodes = found }
end

function HANDLERS.create_node(player, _, args)
    if not m.WorldRoot.nodeManagers[args.nodeType] then
        return nil, 'unknown node type'
    end

    local fields = defaultsOf(args.nodeType)

    for key, value in pairs(type(args.fields) == 'table' and args.fields or {}) do
        fields[key] = value
    end

    local valid, reason = validate(args.nodeType, fields)

    if not valid then
        return nil, reason
    end

    local folderId = type(args.folderId) == 'string' and args.folderId or 'root'
    local record, err = m.NodesApi.Create(args.nodeType, fields, folderId, player, args.label)

    if not record then
        return nil, m.ErrorKeys[err] or 'could not create node'
    end

    m.Timeline.Add(player, 'node.create', { kind = 'node', id = record.id, label = record.label })
    commit(player, ('Created %s'):format(record.label), { { kind = 'created', id = record.id } }, { record }, nil)

    return nodeSummary(record)
end

local function updateRecord(player, record, fields)
    local snapshot = m.History.Snapshot(record)
    local ok, values = m.NodesApi.ApplyFields(record, fields, player)

    if not ok then
        return nil, m.ErrorKeys[values] or 'invalid field values'
    end

    m.Timeline.Add(player, 'node.save', { kind = 'node', id = record.id, label = record.label }, {
        previous = { nodeId = record.id, values = snapshot.values, label = snapshot.label },
    })

    return snapshot
end

function HANDLERS.update_node(player, _, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    if type(args.fields) ~= 'table' then
        return nil, 'fields is required'
    end

    local snapshot, err = updateRecord(player, record, args.fields)

    if not snapshot then
        return nil, err
    end

    commit(player, ('Updated %s'):format(record.label), { snapshot }, { record }, nil)

    return nodeSummary(record)
end

function HANDLERS.bulk_update_nodes(player, session, args)
    if type(args.fields) ~= 'table' or type(args.nodeIds) ~= 'table' then
        return nil, 'nodeIds and fields are required'
    end

    if not awaitDecision(player, session, args.reason or ('Update %d node(s)'):format(#args.nodeIds)) then
        return nil, 'cancelled by the user'
    end

    local snapshots, updated, failed = {}, {}, {}

    for _, nodeId in ipairs(args.nodeIds) do
        local record = m.Store.nodes[nodeId]

        if not record then
            failed[#failed + 1] = { id = nodeId, error = 'node not found' }
        else
            local snapshot, err = updateRecord(player, record, args.fields)

            if snapshot then
                snapshots[#snapshots + 1] = snapshot
                updated[#updated + 1] = record
            else
                failed[#failed + 1] = { id = nodeId, error = err }
            end
        end
    end

    commit(player, ('Updated %d node(s)'):format(#updated), snapshots, updated, nil)

    return { updated = #updated, failed = failed }
end

function HANDLERS.rename_node(player, _, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local snapshot = m.History.Snapshot(record)
    local label, err = m.NodesApi.Rename(args.nodeId, args.name, player)

    if not label then
        return nil, m.ErrorKeys[err] or 'could not rename node'
    end

    commit(player, ('Renamed %s'):format(snapshot.label), { snapshot }, nil, nil)

    return { id = args.nodeId, label = label }
end

function HANDLERS.move_node(player, _, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local snapshot = m.History.Snapshot(record)
    local ok, err = m.NodesApi.Move(args.nodeId, args.folderId, player)

    if not ok then
        return nil, m.ErrorKeys[err] or 'could not move node'
    end

    commit(player, ('Moved %s'):format(snapshot.label), { snapshot }, nil, nil)

    return nodeSummary(record)
end

function HANDLERS.delete_node(player, session, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local summary = args.reason or ('Delete [[node:%s|%s]]'):format(record.id, record.label)

    if not awaitDecision(player, session, summary) then
        return nil, 'cancelled by the user'
    end

    local snapshot = m.History.Snapshot(record)
    local ok, err = m.NodesApi.Delete(args.nodeId, player)

    if not ok then
        return nil, m.ErrorKeys[err] or 'could not delete node'
    end

    commit(player, ('Deleted %s'):format(snapshot.label), { snapshot }, nil, nil)

    return { deleted = args.nodeId }
end

function HANDLERS.duplicate_node(player, _, args)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local fields = Utils.Table.DeepClone(record.values or {})

    for key, value in pairs(type(args.fields) == 'table' and args.fields or {}) do
        fields[key] = value
    end

    local copy, err = m.NodesApi.Create(record.nodeType, fields, args.folderId or record.folderId, player, args.label or record.label)

    if not copy then
        return nil, m.ErrorKeys[err] or 'could not duplicate node'
    end

    m.Timeline.Add(player, 'node.create', { kind = 'node', id = copy.id, label = copy.label })
    commit(player, ('Created %s'):format(copy.label), { { kind = 'created', id = copy.id } }, { copy }, nil)

    return nodeSummary(copy)
end

local function editListItem(player, args, remove)
    local record = m.Store.nodes[args.nodeId]

    if not record then
        return nil, 'node not found'
    end

    local current = (record.values or {})[args.field]

    if type(current) ~= 'table' then
        return nil, 'field is not a list'
    end

    local list = Utils.Table.DeepClone(current)
    local index = math.tointeger(tonumber(args.index))

    if remove then
        if not index or not list[index] then
            return nil, 'index out of range'
        end

        table.remove(list, index)
    elseif index and list[index] then
        list[index] = args.value
    else
        list[#list + 1] = args.value
    end

    local snapshot, err = updateRecord(player, record, { [args.field] = list })

    if not snapshot then
        return nil, err
    end

    commit(player, ('Updated %s'):format(record.label), { snapshot }, { record }, nil)

    return { id = record.id, field = args.field, size = #list }
end

function HANDLERS.set_node_list_item(player, _, args)
    return editListItem(player, args, false)
end

function HANDLERS.remove_node_list_item(player, _, args)
    return editListItem(player, args, true)
end

local function resolvePoint(args)
    local record = type(args.nodeId) == 'string' and m.Store.nodes[args.nodeId] or nil

    if record then
        return m.Store.ResolveCoords(record)
    end

    return vector(args)
end

local function moveCamera(player, coords)
    m:EmitClient('worldEditorAiClientAction', player.source, { action = 'camera', coords = { x = coords.x, y = coords.y, z = coords.z } })
end

function HANDLERS.teleport_to(player, _, args)
    local coords = resolvePoint(args)

    if not coords then
        return nil, 'no position'
    end

    SetEntityCoords(GetPlayerPed(player.source), coords.x, coords.y, coords.z, false, false, false, false)
    moveCamera(player, coords)

    return { x = coords.x, y = coords.y, z = coords.z }
end

function HANDLERS.move_camera_to(player, _, args)
    local coords = resolvePoint(args)

    if not coords then
        return nil, 'no position'
    end

    moveCamera(player, coords)

    return { x = coords.x, y = coords.y, z = coords.z }
end

function HANDLERS.undo_last_action(player)
    local result, err = m.History.Undo(player)

    if not result then
        return nil, m.ErrorKeys[err] or 'nothing to undo'
    end

    return { undone = result.label }
end

function HANDLERS.list_settings()
    local list = {}

    for _, entry in ipairs(m.Settings.Catalog().entries) do
        list[#list + 1] = { id = entry.id, label = entry.label }
    end

    return { settings = list }
end

function HANDLERS.get_settings_schema(_, _, args)
    local result, err = m.Settings.Get(args.settingsId)

    if not result then
        return nil, m.ErrorKeys[err] or 'settings not found'
    end

    return { id = result.id, fields = result.fields }
end

function HANDLERS.get_settings(_, _, args)
    local result, err = m.Settings.Get(args.settingsId)

    if not result then
        return nil, m.ErrorKeys[err] or 'settings not found'
    end

    return { id = result.id, values = result.values }
end

function HANDLERS.update_settings(player, session, args)
    if type(args.values) ~= 'table' then
        return nil, 'values is required'
    end

    local summary = args.reason or ('Update settings [[settings:%s|%s]]'):format(args.settingsId, args.settingsId)

    if not awaitDecision(player, session, summary) then
        return nil, 'cancelled by the user'
    end

    local saved, err = m.Settings.Save(args.settingsId, args.values, player)

    if not saved then
        return nil, m.ErrorKeys[err] or 'settings not found'
    end

    m.Timeline.Add(player, 'settings.edit', { kind = 'settings', id = args.settingsId, label = args.settingsId })

    return { id = saved.id, changed = saved.changed }
end

function HANDLERS.cast_rays(player, _, args)
    if type(args.rays) ~= 'table' or #args.rays == 0 then
        return nil, 'rays is required'
    end

    local rays = {}

    for i = 1, math.min(#args.rays, 50) do
        local from, to = vector(args.rays[i], 'from'), vector(args.rays[i], 'to')

        if not from or not to then
            return nil, 'every ray needs from and to'
        end

        rays[i] = { from = { x = from.x, y = from.y, z = from.z }, to = { x = to.x, y = to.y, z = to.z } }
    end

    local result = probe(player, 'rays', rays)

    if not result then
        return nil, 'the client did not answer'
    end

    return { rays = result }
end

function HANDLERS.list_world_objects(player, _, args)
    local center = vector(args)

    if not center then
        return nil, 'x, y and z are required'
    end

    local result = probe(player, 'objects', {
        x = center.x,
        y = center.y,
        z = center.z,
        radius = tonumber(args.radius) or 30.0,
        model = args.model,
        limit = limitOf(args),
    })

    if not result then
        return nil, 'the client did not answer'
    end

    return result
end

function HANDLERS.capture_camera_view(player)
    local result = probe(player, 'screenshot', {})

    if not result or not result.image then
        return nil, 'screenshot failed'
    end

    return { camera = result.camera }, nil, result.image
end

function HANDLERS.batch(player, session, args)
    local results = {}

    for i, call in ipairs(type(args.calls) == 'table' and args.calls or {}) do
        local handler = type(call) == 'table' and call.tool ~= 'batch' and HANDLERS[call.tool] or nil

        if not handler then
            results[i] = { error = 'unknown tool' }
        else
            local ok, result, err = pcall(handler, player, session, type(call.args) == 'table' and call.args or {})

            results[i] = ok and (result or { error = err }) or { error = tostring(result) }
        end
    end

    return { results = results }
end

local STRING <const> = { type = 'string' }
local NUMBER <const> = { type = 'number' }
local OBJECT <const> = { type = 'object' }
local ANY <const> = { description = 'Any JSON value' }
local REASON <const> = { type = 'string', description = 'One short sentence describing the action, in the user language' }

local function tool(name, description, properties, required)
    return {
        type = 'function',
        ['function'] = {
            name = name,
            description = description,
            parameters = { type = 'object', properties = properties, required = required },
        },
    }
end

local TOOLS <const> = {
    tool('list_node_types', 'List every node type with label and owning module.'),
    tool('get_node_type_schema', 'Fields and defaults of a node type.', { nodeType = STRING }, { 'nodeType' }),
    tool('browse_folders', 'List sub folders and nodes of a folder (default root).', { folderId = STRING }),
    tool('create_folder', 'Create a folder.', { parentId = STRING, name = STRING }, { 'name' }),
    tool('search_nodes', 'Search nodes by label, type or folder.', { query = STRING, nodeType = STRING, folderId = STRING, limit = NUMBER }),
    tool('get_node', 'Read a node with all its field values.', { nodeId = STRING }, { 'nodeId' }),
    tool('get_nodes_near', 'Nodes with a position around a point.', { x = NUMBER, y = NUMBER, z = NUMBER, radius = NUMBER, nodeType = STRING, limit = NUMBER }, { 'x', 'y', 'z' }),
    tool('create_node', 'Create a node. fields overrides the defaults of the node type.', { nodeType = STRING, label = STRING, folderId = STRING, fields = OBJECT }, { 'nodeType' }),
    tool('update_node', 'Change field values of a node (only the given fields).', { nodeId = STRING, fields = OBJECT }, { 'nodeId', 'fields' }),
    tool('rename_node', 'Rename a node.', { nodeId = STRING, name = STRING }, { 'nodeId', 'name' }),
    tool('move_node', 'Move a node to another folder.', { nodeId = STRING, folderId = STRING }, { 'nodeId', 'folderId' }),
    tool('delete_node', 'Delete a node. Needs staff confirmation.', { nodeId = STRING, reason = REASON }, { 'nodeId' }),
    tool('duplicate_node', 'Copy a node, optionally overriding fields.', { nodeId = STRING, label = STRING, folderId = STRING, fields = OBJECT }, { 'nodeId' }),
    tool('bulk_update_nodes', 'Apply the same field values to several nodes. Needs staff confirmation.', { nodeIds = { type = 'array', items = STRING }, fields = OBJECT, reason = REASON }, { 'nodeIds', 'fields' }),
    tool('set_node_list_item', 'Set or append an item of a list field of a node.', { nodeId = STRING, field = STRING, index = NUMBER, value = ANY }, { 'nodeId', 'field', 'value' }),
    tool('remove_node_list_item', 'Remove an item of a list field of a node.', { nodeId = STRING, field = STRING, index = NUMBER }, { 'nodeId', 'field', 'index' }),
    tool('teleport_to', 'Teleport the staff player and camera to a point or a node.', { x = NUMBER, y = NUMBER, z = NUMBER, nodeId = STRING }),
    tool('move_camera_to', 'Move the editor camera above a point or a node.', { x = NUMBER, y = NUMBER, z = NUMBER, nodeId = STRING }),
    tool('undo_last_action', 'Undo the last change made in the editor.'),
    tool('list_settings', 'List module settings pages.'),
    tool('get_settings_schema', 'Fields of a settings page.', { settingsId = STRING }, { 'settingsId' }),
    tool('get_settings', 'Current values of a settings page.', { settingsId = STRING }, { 'settingsId' }),
    tool('update_settings', 'Change settings values by field name. Needs staff confirmation.', { settingsId = STRING, values = OBJECT, reason = REASON }, { 'settingsId', 'values' }),
    tool('cast_rays', 'Cast line of sight rays in the world, returns hit point, normal and entity.', { rays = { type = 'array', items = OBJECT, description = 'Each item: {from:{x,y,z}, to:{x,y,z}}' } }, { 'rays' }),
    tool('list_world_objects', 'Objects of the loaded world around a point.', { x = NUMBER, y = NUMBER, z = NUMBER, radius = NUMBER, model = STRING, limit = NUMBER }, { 'x', 'y', 'z' }),
    tool('capture_camera_view', 'Take a screenshot of the editor camera.'),
    tool('batch', 'Run several tool calls in order. Each item: {tool, args}.', { calls = { type = 'array', items = OBJECT } }, { 'calls' }),
}

local function runTool(player, session, name, args)
    emit(player, { type = 'tool', name = name, status = 'start' })

    local handler = HANDLERS[name]

    if not handler then
        emit(player, { type = 'tool', name = name, status = 'error', error = 'unknown tool' })
        return { error = 'unknown tool' }
    end

    local ok, result, err, image = pcall(handler, player, session, args)

    if not ok then
        IO.Warn(('world-editor AI: tool %s failed: %s'):format(name, tostring(result)))
        result, err = nil, 'internal error'
    end

    if result == nil then
        emit(player, { type = 'tool', name = name, status = 'error', error = err or 'failed' })
        return { error = err or 'failed' }
    end

    emit(player, { type = 'tool', name = name, status = 'done', image = image, done = name == 'undo_last_action' or nil, undo = undoLabel(player) })

    return result, image
end

local function trim(messages)
    while #messages > MAX_MESSAGES do
        table.remove(messages, 1)
    end

    while messages[1] and messages[1].role ~= 'user' do
        table.remove(messages, 1)
    end
end

local function withSystem(session, voice)
    local nodeTypes = {}

    for nodeType in pairs(m.WorldRoot.nodeManagers) do
        nodeTypes[#nodeTypes + 1] = nodeType
    end

    table.sort(nodeTypes)

    local prompt = ('%s\nNode types: %s\nVoice mode: %s'):format(SYSTEM_PROMPT, table.concat(nodeTypes, ', '), voice and 'yes' or 'no')
    local messages = { { role = 'system', content = prompt } }

    for i = 1, #session.messages do
        messages[#messages + 1] = session.messages[i]
    end

    return messages
end

local function run(player, session, client, epoch, voice)
    for _ = 1, MAX_STEPS do
        local completion, err = client.Complete(withSystem(session, voice), { tools = TOOLS, maxTokens = 1500, temperature = 0.3 })

        if session.epoch ~= epoch then
            return
        end

        if session.imageIndex then
            local message = session.messages[session.imageIndex]

            if message then
                message.content = '[screenshot omitted]'
            end

            session.imageIndex = nil
        end

        if not completion then
            IO.Warn(('world-editor AI: %s'):format(err and err.message or 'no answer'))
            session.busy = false
            return emitError(player, Errors.AI_FAILED)
        end

        local calls = completion.toolCalls

        if type(calls) ~= 'table' or #calls == 0 then
            session.messages[#session.messages + 1] = { role = 'assistant', content = completion:GetContent() }
            session.busy = false

            return emit(player, { type = 'assistant', text = completion:GetContent(), done = true, undo = undoLabel(player) })
        end

        session.messages[#session.messages + 1] = completion:ToAssistantMessage()

        local images = {}

        for _, call in ipairs(calls) do
            local fn = call['function'] or {}
            local result, image = runTool(player, session, fn.name, decodeArguments(fn.arguments))

            if session.epoch ~= epoch then
                return
            end

            session.messages[#session.messages + 1] = { role = 'tool', tool_call_id = call.id, content = encode(result):sub(1, 12000) }

            if image then
                images[#images + 1] = image
            end
        end

        for _, image in ipairs(images) do
            session.messages[#session.messages + 1] = {
                role = 'user',
                content = {
                    { type = 'text', text = 'Screenshot of the editor camera.' },
                    { type = 'image_url', image_url = { url = image } },
                },
            }
            session.imageIndex = #session.messages
        end
    end

    session.busy = false
    emit(player, { type = 'assistant', text = 'Too many steps, stopping here.', done = true, undo = undoLabel(player) })
end

local function contextText(context)
    return encode(type(context) == 'table' and context or {}):sub(1, 4000)
end

local function start(player, text, context)
    local client, code = readyClient()

    if not client then
        return emitError(player, code)
    end

    local session = sessionOf(player)

    if session.busy then
        return emitError(player, Errors.AI_BUSY)
    end

    local voice = type(context) == 'table' and context.voiceMode == true
    local nodeId = type(context) == 'table' and context.selectedNodeId or nil
    local selected = type(nodeId) == 'string' and m.Store.nodes[nodeId] or nil

    session.busy = true
    session.messages[#session.messages + 1] = {
        role = 'user',
        content = ('%s\n\nContext: %s\nSelected node: %s'):format(text, contextText(context), selected and encode(nodeSummary(selected)) or 'none'),
    }
    trim(session.messages)

    local epoch = session.epoch

    CreateThread(function()
        run(player, session, client, epoch, voice)
    end)
end

function Ai.Chat(player, text, context)
    text = type(text) == 'string' and text:sub(1, 4000) or ''

    if text == '' then
        return emitError(player, Errors.AI_INVALID_INPUT)
    end

    start(player, text, context)
end

function Ai.QuickAction(player, action, nodeId)
    local record = type(nodeId) == 'string' and m.Store.nodes[nodeId] or nil

    if not record then
        return emitError(player, Errors.NODE_NOT_FOUND)
    end

    local session = sessionOf(player)

    if session.busy then
        return emitError(player, Errors.AI_BUSY)
    end

    local name = action == 'teleport' and 'teleport_to' or action == 'delete' and 'delete_node' or nil

    if not name then
        return emitError(player, Errors.AI_INVALID_INPUT)
    end

    local epoch = session.epoch

    CreateThread(function()
        session.busy = true
        runTool(player, session, name, { nodeId = nodeId })

        if session.epoch == epoch then
            session.busy = false
        end
    end)
end

function Ai.Reset(player)
    local session = sessionOf(player)

    session.epoch = session.epoch + 1
    session.messages = {}
    session.busy = false
    session.decision = 'cancel'
    session.imageIndex = nil
end

function Ai.Confirm(player, decision)
    local session = sessions[player.source]

    if session then
        session.decision = decision == 'confirm' and 'confirm' or 'cancel'
    end
end

function Ai.Undo(player)
    local result = m.History.Undo(player)

    emit(player, {
        type = 'tool',
        name = 'undo_last_action',
        status = result and 'done' or 'error',
        error = (not result) and 'nothing to undo' or nil,
        done = true,
        undo = undoLabel(player),
    })
end

function Ai.Transcribe(audio, format, cb)
    if type(audio) ~= 'string' or #audio < 1000 then
        return cb(nil, Errors.AI_INVALID_INPUT)
    end

    local client, code = readyClient()

    if not client then
        return cb(nil, code)
    end

    CreateThread(function()
        local completion = client.Complete({
            {
                role = 'user',
                content = {
                    { type = 'text', text = 'Transcribe this audio exactly. Reply with the transcription only.' },
                    { type = 'input_audio', input_audio = { data = audio, format = format == 'wav' and 'wav' or 'mp3' } },
                },
            },
        }, { model = GetConvar('seed_worldEditorAiAudioModel', 'google/gemini-2.5-flash'), maxTokens = 600, temperature = 0.0 })

        local text = completion and completion:GetContent():match('^%s*(.-)%s*$') or ''

        if text == '' then
            return cb(nil, Errors.AI_FAILED)
        end

        cb(text)
    end)
end

function Ai.Voice(player, audio, format, context)
    Ai.Transcribe(audio, format, function(text, code)
        if not text then
            return emitError(player, code)
        end

        emit(player, { type = 'transcript', text = text })
        start(player, text, context)
    end)
end

function Ai.Patchnote(_, lines, cb)
    local client, code = readyClient()

    if not client then
        return cb(nil, code)
    end

    local plain = {}

    for i = 1, #(type(lines) == 'table' and lines or {}) do
        plain[#plain + 1] = tostring(lines[i])
    end

    CreateThread(function()
        local completion = client.Complete({
            { role = 'system', content = 'Rewrite these world editor change lines as clear release note lines. Keep every fact and the order. Reply with one line per input line, no numbering, no introduction.' },
            { role = 'user', content = table.concat(plain, '\n') },
        }, { maxTokens = 800, temperature = 0.3 })

        if not completion then
            return cb(nil, Errors.AI_FAILED)
        end

        local out = {}

        for line in completion:GetContent():gmatch('[^\r\n]+') do
            line = line:gsub('^%s*[-*]%s*', '')

            if line ~= '' then
                out[#out + 1] = line
            end
        end

        cb(#out > 0 and out or plain)
    end)
end

AddEventHandler('playerDropped', function()
    sessions[source] = nil
end)
