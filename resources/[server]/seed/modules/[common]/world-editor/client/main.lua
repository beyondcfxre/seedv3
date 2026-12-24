--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Markers = m.Markers
local Nodes = m.Nodes
local Placement = m.Placement
local Preview = m.Preview
local Settings = m.Settings
local Tree = m.Tree
local Values = m.Values

local SEGMENT_KVP_PREFIX <const> = ('world_editor:%s:init_cache:v1'):format(SERVER_ID)

local KVP_ESCAPES <const> = { ['\0'] = '\1\2', ['\1'] = '\1\1' }
local KVP_UNESCAPES <const> = { ['\1'] = '\1', ['\2'] = '\0' }

local pendingInit = nil

local pendingEvents = {}

local deferredNodes = {}

local settingsPreviews = {}

local pagePreviews = {}

local lastNodeData = {}

local nodeDataByType = {}

m.nodeManagers = {}

m.nodesLoaded = false

local function applyPatch(previous, patch)
    local data = table.clone(previous)

    for key, value in pairs(patch.changed or {}) do
        data[key] = value
    end

    for key, subPatch in pairs(patch.nested or {}) do
        local prev = data[key]
        if rawtype(prev) == 'table' then
            data[key] = applyPatch(prev, subPatch)
        end
    end

    for i = 1, #(patch.removed or {}) do
        data[patch.removed[i]] = nil
    end

    return data
end

local function mergePatch(patch)
    local previous = lastNodeData[patch.nodeId]
    if not previous then
        return nil
    end

    local data = applyPatch(previous, patch)
    lastNodeData[patch.nodeId] = data
    return data
end

local function buildNode(manager, data)
    local shouldDisplay = manager.nodeClass.ShouldDisplay
    if shouldDisplay and not shouldDisplay(data) then
        return false
    end

    return manager.nodeClass.FromClientData(data)
end

local function rebuildNode(manager, data, previous)
    local existing = manager:GetNode(data.nodeId)
    if existing then
        Tree.UnregisterChildren(existing)
    end

    manager:RemoveNode(data.nodeId)

    local ok, node = pcall(buildNode, manager, data)
    if node == false then
        return
    end

    if not ok or not node then
        IO.Warn(('World editor: cannot build node %s (%s): %s'):format(tostring(data.nodeId), tostring(manager.name), tostring(node)))
        return
    end

    Preview.TakeEntities(node, previous)
    manager:AddNode(node)
    Tree.RegisterChildren(node)
end

function m.GetNodeData(nodeId)
    return lastNodeData[nodeId]
end

local function trackNodeData(manager, data)
    lastNodeData[data.nodeId] = data

    local byId = nodeDataByType[manager.name]
    if not byId then
        byId = {}
        nodeDataByType[manager.name] = byId
    end

    byId[data.nodeId] = data
end

local function applyNodeData(manager, data)
    trackNodeData(manager, data)
    Markers.RefreshLabel(data.nodeId)

    if Preview.IsPreviewed(data.nodeId) then
        deferredNodes[data.nodeId] = { manager = manager, data = data }
        return
    end

    rebuildNode(manager, data)
end

local function forgetNode(manager, nodeId)
    lastNodeData[nodeId] = nil
    deferredNodes[nodeId] = nil

    local byId = nodeDataByType[manager.name]
    if byId then
        byId[nodeId] = nil
    end

    Preview.Clear(nodeId)
end

local function removeNode(manager, nodeId)
    local existing = manager:GetNode(nodeId)
    if existing then
        Placement.ClearPickHover()
        Tree.UnregisterChildren(existing)
    end

    forgetNode(manager, nodeId)
    manager:RemoveNode(nodeId)
end

function Nodes.RestoreDeferred(nodeId, previous)
    local deferred = deferredNodes[nodeId]
    if not deferred then
        return false
    end

    deferredNodes[nodeId] = nil
    rebuildNode(deferred.manager, deferred.data, previous)
    return true
end

function Nodes.RestoreTracked(nodeId, nodeType, previous)
    local manager = nodeType and m.nodeManagers[nodeType]
    local data = lastNodeData[nodeId]

    if not manager or not data or manager:IsExist(nodeId) then
        return false
    end

    rebuildNode(manager, data, previous)
    return true
end

function m.RegisterNodeType(nodeType, nodeClass, options)
    m.nodeManagers[nodeType] = m.WorldManager.New(nodeType, nodeClass, options, Modules.GetCallerModuleName(2))
end

local function applyNodes(nodesByType, live)
    for nodeType, typeNodes in pairs(nodesByType) do
        local manager = m.nodeManagers[nodeType]
        if manager then
            for i = 1, #typeNodes do
                local data = typeNodes[i]
                local liveData = live[data.nodeId]

                if liveData then
                    Values.MergeLive(data, liveData)
                end

                applyNodeData(manager, data)
            end
        end
    end
end

local function writeSettings(settingsId, values)
    local cfg, module = Settings.GetConfig(settingsId)

    if not cfg then
        return nil
    end

    Values.Merge(cfg, values)

    return module
end

local function nameList(values)
    local names = {}

    for name in pairs(values) do
        names[#names + 1] = name
    end

    return names
end

local function applyPublishedSettings(settingsId, values, isInit)
    local preview = settingsPreviews[settingsId]
    local pending = {}

    for name, value in pairs(values) do
        local reference = preview and preview.reference[name]
        if reference then
            Values.Merge(reference, { value = value })
        else
            pending[name] = value
        end
    end

    local module = writeSettings(settingsId, pending)

    if module and not isInit and next(pending) then
        module:Emit('settingsChanged', nameList(pending), settingsId)
    end
end

local function patchInto(target, patch)
    for name, value in pairs(patch.changed or {}) do
        target[name] = value
    end

    for name, sub in pairs(patch.nested or {}) do
        if rawtype(target[name]) ~= 'table' then
            target[name] = {}
        end

        patchInto(target[name], sub)
    end

    for _, name in ipairs(patch.removed or {}) do
        target[name] = nil
    end
end

local function applySettingsPatch(settingsId, patch)
    local cfg, module = Settings.GetConfig(settingsId)

    if not cfg then
        return
    end

    local preview = settingsPreviews[settingsId]
    local names = {}

    local function claim(name)
        local reference = preview and preview.reference[name]

        if reference then
            return reference, 'value'
        end

        names[#names + 1] = name

        return cfg, name
    end

    for name, value in pairs(patch.changed or {}) do
        local target, key = claim(name)
        target[key] = value
    end

    for name, sub in pairs(patch.nested or {}) do
        local target, key = claim(name)

        if rawtype(target[key]) ~= 'table' then
            target[key] = {}
        end

        patchInto(target[key], sub)
    end

    for _, name in ipairs(patch.removed or {}) do
        local target, key = claim(name)
        target[key] = nil
    end

    if #names > 0 then
        module:Emit('settingsChanged', names, settingsId)
    end
end

local function applyInitialSettings(settingsId, values)
    local cfg = Settings.GetConfig(settingsId)

    if not cfg then
        return
    end

    local preview = settingsPreviews[settingsId]
    local previewed = {}

    for name in pairs(preview and preview.reference or {}) do
        previewed[name] = cfg[name]
    end

    Values.Merge(cfg, values)

    for name, value in pairs(previewed) do
        cfg[name] = value
    end
end

local settingsInitDone = {}

local function applyInitSettings(payload)
    for settingsId, values in pairs(payload) do
        applyPublishedSettings(settingsId, values, true)
    end

    for settingsId, values in pairs(payload) do
        local module = Settings.GetModule(settingsId)

        if module then
            applyInitialSettings(settingsId, values)
            settingsInitDone[module] = true
            settingsInitDone[settingsId] = true
            module:Emit('settingsInit', settingsId)
        end
    end

    for _, settingsId in ipairs(Settings.RegisteredTargetIds and Settings.RegisteredTargetIds() or {}) do
        local module = not settingsInitDone[settingsId] and Settings.GetModule(settingsId)

        if module then
            settingsInitDone[settingsId] = true

            local ok, err = pcall(module.Emit, module, 'settingsInit', settingsId)

            if not ok then
                IO.Warn(('World editor: settingsInit of %s failed: %s'):format(tostring(settingsId), tostring(err)))
            end
        end
    end

    for _, module in ipairs(Modules.GetList()) do
        if not settingsInitDone[module] then
            settingsInitDone[module] = true

            local ok, err = pcall(module.Emit, module, 'settingsInit', module.name)

            if not ok then
                IO.Warn(('World editor: settingsInit of %s failed: %s'):format(tostring(module.name), tostring(err)))
            end
        end
    end
end

local function fromUiValue(value)
    if rawtype(value) ~= 'table' then
        return value
    end

    local count = 0

    for _ in pairs(value) do
        count = count + 1
    end

    if count >= 2 and count <= 4 and type(value.x) == 'number' and type(value.y) == 'number' then
        if count == 2 then
            return vector2(value.x, value.y)
        end

        if type(value.z) == 'number' then
            if count == 3 then
                return vector3(value.x, value.y, value.z)
            end

            if type(value.w) == 'number' then
                return vector4(value.x, value.y, value.z, value.w)
            end
        end
    end

    local out = {}

    for name, sub in pairs(value) do
        out[name] = fromUiValue(sub)
    end

    return out
end

local function setModulePreview(settingsId, fieldValues)
    local cfg, module = Settings.GetConfig(settingsId)

    if not cfg or rawtype(fieldValues) ~= 'table' then
        return false
    end

    local preview = settingsPreviews[settingsId]

    if not preview then
        preview = { reference = {} }
        settingsPreviews[settingsId] = preview
    end

    local names = {}

    for name, reference in pairs(preview.reference) do
        if fieldValues[name] == nil then
            cfg[name] = reference.value
            preview.reference[name] = nil
            names[#names + 1] = name
        end
    end

    for name, value in pairs(fieldValues) do
        local reference = preview.reference[name]

        if not reference then
            reference = { value = cfg[name] }
            preview.reference[name] = reference
        end

        cfg[name] = Values.Overlaid(reference.value, fromUiValue(value))
        names[#names + 1] = name
    end

    if #names > 0 then
        module:Emit('settingsChanged', names, settingsId)
    end

    return true
end

local function clearModulePreview(settingsId)
    local preview = settingsPreviews[settingsId]
    if not preview then
        return false
    end

    settingsPreviews[settingsId] = nil

    local cfg, module = Settings.GetConfig(settingsId)

    if not cfg then
        return true
    end

    local names = {}

    for name, reference in pairs(preview.reference) do
        names[#names + 1] = name
        cfg[name] = reference.value
    end

    if #names > 0 then
        module:Emit('settingsChanged', names, settingsId)
    end

    return true
end

local function refreshModulePreviews(settingsIds)
    local applied = false

    for settingsId in pairs(settingsIds) do
        local merged = nil

        for _, groups in pairs(pagePreviews) do
            for fieldName, value in pairs(groups[settingsId] or {}) do
                merged = merged or {}
                merged[fieldName] = value
            end
        end

        if merged then
            applied = setModulePreview(settingsId, merged) or applied
        else
            clearModulePreview(settingsId)
        end
    end

    return applied
end

function Settings.SetPreview(pageId, fieldValues)
    if rawtype(fieldValues) ~= 'table' then
        return false
    end

    local groups = {}

    for key, value in pairs(fieldValues) do
        local settingsId, fieldName = Settings.SplitFieldKey(key)

        if settingsId then
            groups[settingsId] = groups[settingsId] or {}
            groups[settingsId][fieldName] = value
        end
    end

    local touched = {}

    for settingsId in pairs(pagePreviews[pageId] or {}) do
        touched[settingsId] = true
    end

    for settingsId in pairs(groups) do
        touched[settingsId] = true
    end

    pagePreviews[pageId] = groups

    return refreshModulePreviews(touched)
end

function Settings.ClearPreview(pageId)
    local groups = pagePreviews[pageId]
    if not groups then
        return false
    end

    pagePreviews[pageId] = nil
    refreshModulePreviews(groups)

    return true
end

function Settings.ClearAllPreviews()
    table.wipe(pagePreviews)

    for settingsId in pairs(settingsPreviews) do
        clearModulePreview(settingsId)
    end
end

function m.RebuildNodes(nodeType, filter)
    local manager = m.nodeManagers[nodeType]
    if not manager then
        return false
    end

    for _, data in pairs(nodeDataByType[nodeType] or {}) do
        if not filter or filter(data) then
            applyNodeData(manager, data)
        end
    end

    return true
end

local function runWorldEvent(handler, ...)
    if m.nodesLoaded then
        handler(...)
        return
    end

    pendingEvents[#pendingEvents + 1] = table.pack(handler, ...)
end

function m.RunWorldEvent(handler, ...)
    runWorldEvent(handler, ...)
end

function m.OnWorldNet(module, eventName, handler)
    module:OnNet(eventName, function(...)
        runWorldEvent(handler, ...)
    end)
end

function m.DropPendingEvents()
    pendingEvents = {}
end

local function flushPendingEvents()
    local i = 1

    while i <= #pendingEvents do
        local event = pendingEvents[i]
        local ok, err = pcall(event[1], table.unpack(event, 2, event.n))

        if not ok then
            IO.Warn(('World editor: deferred event failed: %s'):format(tostring(err)))
        end

        i = i + 1
    end

    pendingEvents = {}
end

m.OnWorldNet(m, 'updateSettings', function(settingsId, values)
    applyPublishedSettings(settingsId, values)
end)

m.OnWorldNet(m, 'patchSettings', function(settingsId, patch)
    applySettingsPatch(settingsId, patch)
end)

local function applyFullInit(settings, nodes, live)
    applyInitSettings(settings)

    for _, manager in pairs(m.nodeManagers) do
        manager:ClearNodes()
    end

    lastNodeData = {}
    nodeDataByType = {}
    deferredNodes = {}

    applyNodes(nodes, live)
end

local function segmentMetaKey(key)
    return ('%s:%s'):format(SEGMENT_KVP_PREFIX, key)
end

local function segmentDataKey(key)
    return ('%s:%s:data'):format(SEGMENT_KVP_PREFIX, key)
end

local function escapeForKvp(blob)
    return (blob:gsub('[\0\1]', KVP_ESCAPES))
end

local function unescapeFromKvp(text)
    return (text:gsub('\1(.)', KVP_UNESCAPES))
end

local function decodeSegment(blob)
    local ok, content = pcall(msgpack.unpack, blob)
    if not ok or rawtype(content) ~= 'table' then
        return nil
    end

    return content
end

local function readSegmentMeta(key)
    local fingerprint, size, checksum = (GetResourceKvpString(segmentMetaKey(key)) or ''):match('^(%x+):(%d+):(%x+)$')
    if not fingerprint then
        return nil
    end

    return { fingerprint = fingerprint, size = tonumber(size), checksum = checksum }
end

local function deleteSegment(key)
    if not GetResourceKvpString(segmentMetaKey(key)) then
        return
    end

    DeleteResourceKvp(segmentMetaKey(key))
    DeleteResourceKvp(segmentDataKey(key))
end

local function readCachedSegment(key, fingerprint)
    local meta = readSegmentMeta(key)
    if not meta then
        return nil, 'not in the cache'
    end

    if meta.fingerprint ~= fingerprint then
        return nil, ('outdated, the server fingerprint is %s and the cache has %s'):format(fingerprint, meta.fingerprint)
    end

    local text = GetResourceKvpString(segmentDataKey(key))
    if not text then
        return nil, 'its data is missing from the cache', true
    end

    local blob = unescapeFromKvp(text)
    if #blob ~= meta.size then
        return nil, ('damaged, %d byte(s) cached instead of %d'):format(#blob, meta.size), true
    end

    if Crypto.hash64(blob) ~= meta.checksum then
        return nil, 'damaged, its checksum does not match', true
    end

    local content = decodeSegment(blob)
    if not content then
        return nil, 'damaged, it cannot be decoded', true
    end

    return content
end

local function writeSegment(key, segment)
    SetResourceKvp(segmentDataKey(key), escapeForKvp(segment.blob))
    SetResourceKvp(segmentMetaKey(key), ('%s:%d:%s'):format(segment.fingerprint, #segment.blob, Crypto.hash64(segment.blob)))
end

local function saveSegments(segments)
    m:Thread(function()
        for key, segment in pairs(segments) do
            writeSegment(key, segment)
            Wait(0)
        end
    end)
end

local function deleteSegmentsNotIn(manifest)
    for nodeType in pairs(m.nodeManagers) do
        if not manifest[nodeType] then
            deleteSegment(nodeType)
        end
    end
end

local function applyContents(contents, live)
    local nodes = {}
    for key, content in pairs(contents) do
        if key ~= m.INIT_SETTINGS_SEGMENT then
            nodes[key] = content
        end
    end

    applyFullInit(contents[m.INIT_SETTINGS_SEGMENT] or {}, nodes, live)
end

local function finishInit(contents, live, downloaded)
    local ok, err = pcall(applyContents, contents, live)
    if ok then
        saveSegments(downloaded)
    else
        IO.Warn(('World editor: init failed: %s'):format(tostring(err)))

        for key in pairs(contents) do
            deleteSegment(key)
        end
    end

    flushPendingEvents()
    m.nodesLoaded = true
end

m:OnNet('initWorldEditor', function(manifest, live)
    local contents, missing = {}, {}
    for key, fingerprint in pairs(manifest) do
        local reason, damaged
        contents[key], reason, damaged = readCachedSegment(key, fingerprint)
        if not contents[key] then
            missing[key] = true

            local message = ('Segment %s is downloaded again, %s'):format(key, reason)
            if damaged then
                IO.Warn(message)
            else
                IO.Debug(message)
            end
        end
    end

    deleteSegmentsNotIn(manifest)

    if not next(missing) then
        finishInit(contents, live, {})
        IO.Info('All world editor segments are loaded from the cache #GoodJob')
        return
    end

    pendingInit = { contents = contents, live = live }
    m:EmitServer('requestInitSegments', next(contents) and missing or true)
end)

m:OnNet('initWorldEditorSegments', function(segments)
    local pending = pendingInit
    if not pending then
        return
    end

    pendingInit = nil

    local downloaded = {}
    for key, segment in pairs(segments) do
        local content = decodeSegment(segment.blob)
        pending.contents[key] = content

        if content then
            downloaded[key] = segment
        else
            IO.Warn(('Segment %s received from the server cannot be decoded, it is not cached'):format(key))
            deleteSegment(key)
        end
    end

    finishInit(pending.contents, pending.live, downloaded)
end)

m.OnWorldNet(m, 'syncNodes', function(batch)
    for nodeType, entry in pairs(batch) do
        local manager = m.nodeManagers[nodeType]
        if manager then
            for _, nodeId in ipairs(entry.removed or {}) do
                removeNode(manager, nodeId)
            end

            for _, data in ipairs(entry.updated or {}) do
                applyNodeData(manager, data)
            end

            for _, patch in ipairs(entry.patched or {}) do
                local data = mergePatch(patch)
                if data then
                    applyNodeData(manager, data)
                end
            end
        end
    end
end)
