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

local NO_ACCESS <const> = { key = 'world_editor_error_insufficient_permission' }
local NODE_NOT_FOUND <const> = { key = 'world_editor_error_node_not_found' }
local UNKNOWN <const> = { key = 'world_editor_error_unknown' }

local LIBRARY_NODE_TYPES <const> = {
    weaponCategory = 'weapon-categories',
    restaurantPreset = 'restaurant-presets',
    petsShopPet = 'pets-shop-pets',
    creationOutfitCategory = 'creation-outfit-categories',
    flightPoint = 'flights',
    craftingRecipe = 'crafting-recipes',
    blipCategory = 'blip-categories',
    casino = 'casinos',
}

local function editor(playerId)
    local player = m.GetEditorPlayer(playerId)

    if player then
        m.Sessions.Open(player)
    end

    return player
end

local function onNetLatent(eventName, replyEvent, handler)
    m:OnNet(eventName, function(playerId, requestId, ...)
        handler(playerId, function(...)
            m:EmitClient(replyEvent, playerId, requestId, ...)
        end, ...)
    end)
end

onNetLatent('getWorldEditorFolderTree', 'worldEditorFolderTree', function(playerId, reply)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Folders.Roots(player), m.Store.GetMarkers())
end)

onNetLatent('refreshWorldEditorExplorer', 'worldEditorExplorerRefreshed', function(playerId, reply, nodeId, expandedFolders)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local record = type(nodeId) == 'string' and m.Store.nodes[nodeId] or nil
    local reveal, load = nil, nil

    if record then
        local node, fields = m.NodesApi.Get(nodeId, false)

        reveal = m.NodesApi.Reveal(record.folderId, nodeId)
        load = { node = node, fieldValues = fields, labels = {} }
    end

    reply(nil, m.Folders.Roots(player), m.Store.GetMarkers(), reveal, m.Folders.Listings(player, expandedFolders), load)
end)

onNetLatent('accessWorldEditorNode', 'worldEditorNodeAccess', function(playerId, reply, nodeId, withNode, loadedFolders)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local record = m.Store.nodes[nodeId]

    if not record then
        return reply(NODE_NOT_FOUND)
    end

    local load = nil

    if withNode then
        local node, fields = m.NodesApi.Get(nodeId, false)
        load = { node = node, fieldValues = fields, labels = {} }
    end

    player:SetSession('editorNodeId', nodeId)
    m.Sessions.Open(player).openedNodes[nodeId] = record.version or 1

    reply(nil, m.NodesApi.Reveal(record.folderId, nodeId), m.Folders.Listings(player, loadedFolders), load)
end)

onNetLatent('searchWorldEditorTree', 'worldEditorTreeSearch', function(playerId, reply, query, offset)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.Search(query, offset))
end)

onNetLatent('getWorldEditorLibrary', 'worldEditorLibrary', function(playerId, reply, libraryType)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local nodeType = LIBRARY_NODE_TYPES[libraryType]
    local items = {}

    for id, record in pairs(m.Store.nodes) do
        if record.nodeType == nodeType then
            items[#items + 1] = { model = id, name = record.label, brand = (record.values or {}).brand }
        end
    end

    table.sort(items, function(a, b)
        return (a.name or ''):lower() < (b.name or ''):lower()
    end)

    reply(nil, items)
end)

m:OnNetCb('getWorldEditorFolderChildren', function(playerId, reply, folderId)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Folders.Listing(player, folderId))
end)

m:OnNetCb('getWorldEditorFoldersChildren', function(playerId, reply, folderIds)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Folders.Listings(player, folderIds))
end)

m:OnNetCb('createWorldEditorFolder', function(playerId, reply, parentId, name)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local folder, err = m.Folders.Create(parentId, name, player)

    if not folder then
        return reply(err or UNKNOWN)
    end

    reply(nil, m.Folders.Entry(player, folder))
end)

m:OnNetCb('renameWorldEditorFolder', function(playerId, reply, folderId, name)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.Folders.Rename(folderId, name, player)

    if not result then
        return reply(err or UNKNOWN)
    end

    reply(nil, result)
end)

m:OnNetCb('deleteWorldEditorFolder', function(playerId, reply, folderId)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local ok, err = m.Folders.Delete(folderId, player)

    if not ok then
        return reply(err or UNKNOWN)
    end

    reply(nil, m.History.Peek(player.source))
end)

m:OnNetCb('getWorldEditorRoles', function(playerId, reply)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Folders.Roles(player))
end)

m:OnNetCb('getWorldEditorFolderPermissions', function(playerId, reply, folderId)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local view, err = m.Folders.PermissionsView(player, folderId)

    if not view then
        return reply(err or UNKNOWN)
    end

    reply(nil, view)
end)

m:OnNetCb('setWorldEditorFolderPermissions', function(playerId, reply, folderId, permissions)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.Folders.SetPermissions(folderId, permissions, player)

    if not result then
        return reply(err or UNKNOWN)
    end

    reply(nil, m.Folders.Effective(player, folderId))
end)

m:OnNetCb('syncWorldEditorChildrenPermissions', function(playerId, reply, folderId)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    m.Folders.SyncChildren(folderId, m.Folders.GetPermissions(folderId), player)
    reply(nil, true)
end)

m:OnNetCb('getWorldEditorNode', function(playerId, reply, nodeId, withPosition)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local node, fields, position, labels = m.NodesApi.Get(nodeId, withPosition == true)

    if not node then
        return reply(NODE_NOT_FOUND)
    end

    reply(nil, node, fields, position, labels)
end)

m:OnNetCb('getWorldEditorNodes', function(playerId, reply, nodeIds)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.GetMany(nodeIds))
end)

m:OnNetCb('renameWorldEditorNode', function(playerId, reply, nodeId, name)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local record = m.Store.nodes[nodeId]
    local snapshot = record and m.History.Snapshot(record) or nil
    local label, err = m.NodesApi.Rename(nodeId, name, player)

    if not label then
        return reply(err or NODE_NOT_FOUND)
    end

    m.History.PushSnapshots(player, ('Renamed %s'):format(snapshot.label or nodeId), { snapshot })
    reply(nil, label)
end)

m:OnNetCb('deleteWorldEditorNode', function(playerId, reply, nodeId)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local record = m.Store.nodes[nodeId]

    if not record then
        return reply(NODE_NOT_FOUND)
    end

    local snapshot = m.History.Snapshot(record)
    local ok, err = m.NodesApi.Delete(nodeId, player)

    if not ok then
        return reply(err or NODE_NOT_FOUND)
    end

    m.History.PushSnapshots(player, ('Deleted %s'):format(snapshot.label or nodeId), { snapshot })
    reply(nil, m.History.Peek(player.source))
end)

m:OnNetCb('deleteWorldEditorItems', function(playerId, reply, items)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.DeleteMany(items, player))
end)

m:OnNetCb('pasteWorldEditorItems', function(playerId, reply, mode, items, targetFolderId, overrides)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.Paste(items, mode, targetFolderId, overrides, player))
end)

m:OnNetCb('setWorldEditorItemsDisabled', function(playerId, reply, items, disabled)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.SetDisabled(items, disabled == true, player))
end)

m:OnNetCb('saveWorldEditorBatch', function(playerId, reply, batch)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    if type(batch) ~= 'table' then
        return reply({ key = 'world_editor_error_invalid_node_field_values' })
    end

    local outcome = m.NodesApi.SaveBatch(batch, player)

    if outcome.failure then
        return reply(outcome.failure)
    end

    local snapshots = outcome.snapshots
    outcome.snapshots = nil

    if #snapshots > 0 then
        m.History.PushSnapshots(player, ('Saved %d node(s)'):format(#snapshots), snapshots)
    end

    reply(nil, outcome)
end)

m:OnNetCb('getWorldEditorTransformTargets', function(playerId, reply, items)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local targets = m.NodesApi.TransformTargets(items)

    if #targets > m.MAX_TRANSFORM_TARGETS then
        return reply(m.MANAGE_ERRORS.TOO_MANY_TRANSFORM_TARGETS)
    end

    reply(nil, { targets = targets })
end)

m:OnNetCb('getWorldEditorFolderReveal', function(playerId, reply, folderId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.NodesApi.Reveal(folderId))
end)
