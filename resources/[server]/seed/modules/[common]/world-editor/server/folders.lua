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

local Folders = m.Folders
local Errors = m.MANAGE_ERRORS

local function normalId(folderId)
    if folderId ~= nil and folderId ~= 'root' then
        return folderId
    end

    return nil
end

function Folders.Effective(player, folderId)
    if m.HasEditorAccess(player) or player:HasPermission('world_editor.manage') then
        return m.EditorPermissions.MANAGE
    end

    local folder = m.Store.GetFolder(folderId)

    if not folder then
        return m.EditorPermissions.NONE
    end

    local mask = 0

    for _, role in ipairs(player:GetRoles()) do
        local roleId = role.id or role.roleId

        if roleId and folder.permissions and folder.permissions[tostring(roleId)] then
            mask = mask | (tonumber(folder.permissions[tostring(roleId)]) or 0)
        end
    end

    return mask
end

function Folders.Can(player, folderId, required)
    local mask = Folders.Effective(player, folderId)
    return (mask & required) == required
end

local function hasChildNodes(record)
    local manager = m.GetNodeManager(record.nodeType)

    if not manager then
        return false
    end

    local ok, fields = pcall(manager.nodeClass.GetEditorFields)

    if not ok or type(fields) ~= 'table' then
        return false
    end

    for _, field in ipairs(fields) do
        if field.type == 'node' and field.nodeType then
            local value = (record.values or {})[field.name]

            if type(value) == 'table' and next(value) ~= nil then
                return true
            end
        end
    end

    return false
end

local function sortedByName(list)
    table.sort(list, function(a, b)
        return (a.name or ''):lower() < (b.name or ''):lower()
    end)

    return list
end

function Folders.Entry(player, record)
    return {
        id = record.id,
        name = record.name,
        parentId = record.parentId,
        playerPerm = Folders.Effective(player, record.id),
        disabled = record.disabled == true or nil,
        children = {},
        nodes = {},
        childrenLoaded = false,
    }
end

function Folders.Listing(player, folderId)
    local parentId = normalId(folderId)
    local children, nodes = {}, {}

    for id, record in pairs(m.Store.folders) do
        if (record.parentId or nil) == parentId then
            children[id] = {
                name = record.name,
                playerPerm = Folders.Effective(player, id),
                disabled = record.disabled == true or nil,
            }
        end
    end

    for id, record in pairs(m.Store.nodes) do
        if (record.folderId or 'root') == (parentId or 'root') then
            nodes[id] = {
                label = record.label,
                nodeType = record.nodeType,
                version = record.version or 1,
                disabled = record.disabled == true or nil,
                hasChildren = hasChildNodes(record) or nil,
            }
        end
    end

    return children, nodes
end

function Folders.Listings(player, folderIds)
    local out = {}

    for _, folderId in ipairs(type(folderIds) == 'table' and folderIds or {}) do
        local children, nodes = Folders.Listing(player, folderId)
        out[folderId] = { children = children, nodes = nodes }
    end

    return out
end

function Folders.Roots(player)
    local roots = {}

    for id, record in pairs(m.Store.folders) do
        if not record.parentId then
            roots[id] = Folders.Entry(player, record)
        end
    end

    return roots
end

function Folders.PathIds(folderId)
    local ids = {}
    local current = m.Store.GetFolder(folderId)

    while current do
        table.insert(ids, 1, current.id)
        current = m.Store.GetFolder(current.parentId)
    end

    return ids
end

function Folders.Path(folderId)
    local path = {}
    local current = m.Store.GetFolder(folderId)

    while current do
        table.insert(path, 1, current.name)
        current = m.Store.GetFolder(current.parentId)
    end

    return path
end

local function nameTaken(parentId, name, exceptId)
    local lowered = name:lower()

    for id, record in pairs(m.Store.folders) do
        if id ~= exceptId and (record.parentId or nil) == (parentId or nil) and (record.name or ''):lower() == lowered then
            return true
        end
    end

    return false
end

local function isCircular(parentId, folderId)
    local current = parentId

    while current do
        if current == folderId then
            return true
        end

        local record = m.Store.GetFolder(current)
        current = record and record.parentId or nil
    end

    return false
end

function Folders.Create(parentId, name, actor)
    if parentId and parentId ~= 'root' and not m.Store.GetFolder(parentId) then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    name = m.Values.CleanName(name)

    if not name then
        return nil, Errors.INVALID_NAME
    end

    if nameTaken(normalId(parentId), name) then
        return nil, Errors.NAME_ALREADY_USED_OR_CIRCULAR_MOVE_DETECTED
    end

    if not Folders.Can(actor, parentId, m.EditorPermissions.MODIFY) then
        return nil, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    local record = {
        id = DB.GenerateId(),
        name = name,
        parentId = normalId(parentId),
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = tostring(actor:GetAccountId() or actor.source),
    }

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, 'folder.create', { kind = 'folder', id = record.id, label = name })
    m.Sync.Folders(record)

    return record
end

function Folders.Rename(folderId, name, actor)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    if not Folders.Can(actor, folderId, m.EditorPermissions.MODIFY) then
        return nil, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    name = m.Values.CleanName(name)

    if not name then
        return nil, Errors.INVALID_NAME
    end

    if nameTaken(record.parentId, name, folderId) then
        return nil, Errors.NAME_ALREADY_USED_OR_CIRCULAR_MOVE_DETECTED
    end

    local previous = record.name
    record.name = name
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, 'folder.rename', { kind = 'folder', id = folderId, label = name, previous = previous })
    m.Sync.Folders(record)

    return name
end

function Folders.Move(folderId, targetId, actor)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    local parentId = normalId(targetId)

    if parentId and not m.Store.GetFolder(parentId) then
        return nil, Errors.DATABASE_ERROR_OR_DEST_FOLDER_NOT_FOUND
    end

    if isCircular(parentId, folderId) or nameTaken(parentId, record.name, folderId) then
        return nil, Errors.NAME_ALREADY_USED_OR_CIRCULAR_MOVE_DETECTED
    end

    if not Folders.Can(actor, folderId, m.EditorPermissions.MANAGE) or not Folders.Can(actor, targetId, m.EditorPermissions.MODIFY) then
        return nil, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    local previousParentId = record.parentId

    record.parentId = parentId
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, 'folder.move', { kind = 'folder', id = folderId, label = record.name })
    m.Sync.Folders(record, previousParentId, true)

    return { previousParentId = previousParentId, parentId = parentId }
end

local function descendants(folderId)
    local ids, queue = {}, { folderId }

    while #queue > 0 do
        local current = table.remove(queue)
        ids[#ids + 1] = current

        for id, record in pairs(m.Store.folders) do
            if record.parentId == current then
                queue[#queue + 1] = id
            end
        end
    end

    return ids
end

Folders.Descendants = descendants

function Folders.Copy(folderId, targetId, overrides, actor, folderMap)
    local source = m.Store.GetFolder(folderId)

    if not source then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    local parentId = normalId(targetId)

    if parentId and not m.Store.GetFolder(parentId) then
        return nil, Errors.DATABASE_ERROR_OR_DEST_FOLDER_NOT_FOUND
    end

    if not Folders.Can(actor, targetId, m.EditorPermissions.MODIFY) then
        return nil, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    local childIds, nodeRecords = {}, {}

    for id, child in pairs(m.Store.folders) do
        if child.parentId == folderId then
            childIds[#childIds + 1] = id
        end
    end

    for _, node in pairs(m.Store.nodes) do
        if node.folderId == folderId then
            nodeRecords[#nodeRecords + 1] = node
        end
    end

    local name = source.name

    for index = 2, 1000 do
        if not nameTaken(parentId, name) then
            break
        end

        name = ('%s (%d)'):format(source.name, index)
    end

    local record = {
        id = DB.GenerateId(),
        name = name,
        parentId = parentId,
        permissions = table.clone(source.permissions or {}),
        disabled = source.disabled,
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = tostring(actor:GetAccountId() or actor.source),
    }

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, 'folder.create', { kind = 'folder', id = record.id, label = name })
    m.Sync.Folders(record)

    folderMap[folderId] = record.id

    local created = {}

    for _, node in ipairs(nodeRecords) do
        local fields = Utils.Table.DeepClone(node.values or {})

        for key, value in pairs(type(overrides) == 'table' and overrides[node.id] or {}) do
            fields[key] = value
        end

        local copy = m.NodesApi.Create(node.nodeType, fields, record.id, actor)

        if copy then
            created[#created + 1] = copy
        end
    end

    m.Sync.Nodes(created, nil, actor)

    for _, id in ipairs(childIds) do
        Folders.Copy(id, record.id, overrides, actor, folderMap)
    end

    return record
end

function Folders.SetDisabled(folderId, disabled, actor)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return false, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    if not Folders.Can(actor, folderId, m.EditorPermissions.MANAGE) then
        return false, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    record.disabled = disabled == true or nil
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, disabled and 'folder.disable' or 'folder.enable', { kind = 'folder', id = folderId, label = record.name })
    m.Sync.Folders(record)

    return true
end

function Folders.Delete(folderId, actor)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return false, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    if not Folders.Can(actor, folderId, m.EditorPermissions.MANAGE) then
        return false, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    local folderIds = descendants(folderId)
    local inside = {}

    for _, id in ipairs(folderIds) do
        inside[id] = true
    end

    local removed = {}

    for nodeId, node in pairs(m.Store.nodes) do
        if inside[node.folderId] then
            removed[#removed + 1] = { id = nodeId, nodeType = node.nodeType, folderId = node.folderId }
            m.Store.DeleteNodeRecord(nodeId)
            m.Init.Invalidate(node.nodeType)
        end
    end

    for _, id in ipairs(folderIds) do
        m.Store.DeleteFolderRecord(id)
    end

    m.Timeline.Add(actor, 'folder.delete', { kind = 'folder', id = folderId, label = record.name })
    m.Sync.Nodes(nil, removed, actor)
    m.Sync.FolderRemoved(record.parentId)

    return true
end

function Folders.GetPermissions(folderId)
    local record = m.Store.GetFolder(folderId)
    return record and record.permissions or {}
end

function Folders.Roles(player)
    local admin = Modules.Get('admin')
    local roles = {}

    if not admin or not admin.GetRoles then
        return roles
    end

    local ceiling = nil

    if admin.GetHighestRolePosition and not player:IsOwner() then
        ceiling = admin.GetHighestRolePosition(player)
    end

    for _, role in pairs(admin.GetRoles()) do
        local position = role.position or 0

        roles[#roles + 1] = {
            id = tostring(role.id),
            name = role.name,
            label = role.name,
            position = position,
            editable = ceiling == nil or position < ceiling,
        }
    end

    table.sort(roles, function(a, b)
        return a.position > b.position
    end)

    return roles
end

function Folders.PermissionsView(player, folderId)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    local inherited = {}

    for _, role in ipairs(Folders.Roles(player)) do
        local current = m.Store.GetFolder(record.parentId)
        local mask = m.EditorPermissions.NONE

        while current do
            local value = current.permissions and current.permissions[role.id]

            if value ~= nil then
                mask = tonumber(value) or 0
                break
            end

            current = m.Store.GetFolder(current.parentId)
        end

        inherited[role.id] = mask
    end

    return {
        folderId = folderId,
        folderName = record.name,
        folderPath = table.concat(Folders.Path(folderId), ' / '),
        parentEffective = inherited,
        ownPermissions = record.permissions or {},
    }
end

function Folders.SetPermissions(folderId, permissions, actor)
    local record = m.Store.GetFolder(folderId)

    if not record then
        return nil, Errors.FOLDER_NOT_FOUND_OR_INVALID
    end

    if not Folders.Can(actor, folderId, m.EditorPermissions.MANAGE) then
        return nil, Errors.INSUFFICIENT_FOLDER_PERMISSION
    end

    local clean = {}

    for roleId, mask in pairs(permissions or {}) do
        local value = tonumber(mask)

        if type(roleId) == 'string' and value then
            clean[roleId] = math.max(0, math.min(m.EditorPermissions.MANAGE, math.tointeger(value) or 0))
        end
    end

    record.permissions = clean
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()

    m.Store.SaveFolderRecord(record)
    m.Timeline.Add(actor, 'folder.permissions', { kind = 'folder', id = folderId, label = record.name })
    m.Sync.Folders(record)

    return clean
end

function Folders.SyncChildren(folderId, permissions, actor)
    for _, child in pairs(m.Store.folders) do
        if child.parentId == folderId then
            child.permissions = table.clone(permissions or {})
            child.version = (child.version or 1) + 1
            m.Store.SaveFolderRecord(child)
            m.Sync.Folders(child)
        end
    end

    return true
end

function Folders.Search(query, offset)
    local needle = type(query) == 'string' and query:lower() or ''
    local folders, nodes = {}, {}

    for id, record in pairs(m.Store.folders) do
        if needle == '' or (record.name or ''):lower():find(needle, 1, true) then
            local ids = Folders.PathIds(id)
            ids[#ids] = nil

            local names = Folders.Path(id)
            names[#names] = nil

            folders[#folders + 1] = {
                id = id,
                name = record.name,
                path = table.concat(names, ' / '),
                ancestors = ids,
                inactive = record.disabled == true or nil,
            }
        end
    end

    for id, record in pairs(m.Store.nodes) do
        if needle == '' or (record.label or ''):lower():find(needle, 1, true) then
            local folderId = normalId(record.folderId)

            nodes[#nodes + 1] = {
                id = id,
                label = record.label,
                nodeType = record.nodeType,
                folderId = record.folderId or 'root',
                version = record.version or 1,
                disabled = record.disabled == true or nil,
                inactive = record.disabled == true or nil,
                hasChildren = hasChildNodes(record) or nil,
                path = table.concat(Folders.Path(folderId), ' / '),
                ancestors = Folders.PathIds(folderId),
            }
        end
    end

    sortedByName(folders)

    table.sort(nodes, function(a, b)
        return (a.label or ''):lower() < (b.label or ''):lower()
    end)

    local from = math.max(0, math.tointeger(offset or 0) or 0)
    local limit = 50
    local pageFolders, pageNodes = {}, {}
    local index = 0

    for i = 1, #folders do
        index = index + 1

        if index > from and index <= from + limit then
            pageFolders[#pageFolders + 1] = folders[i]
        end
    end

    for i = 1, #nodes do
        index = index + 1

        if index > from and index <= from + limit then
            pageNodes[#pageNodes + 1] = nodes[i]
        end
    end

    return { folders = pageFolders, nodes = pageNodes, hasMore = index > from + limit }
end
