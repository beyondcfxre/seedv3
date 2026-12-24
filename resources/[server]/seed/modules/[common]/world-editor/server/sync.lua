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

local Sync = m.Sync

local function editorPlayerIds()
    local ids = {}

    for playerId in pairs(m.Sessions and m.Sessions.active or {}) do
        ids[#ids + 1] = playerId
    end

    return ids
end

local function studioNodeEntry(record)
    return record.id, record.version or 1, record.lastActor or ''
end

function Sync.Nodes(updated, removed, actor)
    if (not updated or #updated == 0) and (not removed or #removed == 0) then
        return
    end

    local batch = {}
    local actors = {}
    local studioNodes = {}
    local studioDeleted = {}
    local markerGroups = {}
    local folderIds = {}

    local actorId = actor and tostring(actor.source) or ''
    local actorName = actor and (actor:GetFullName() or actor:GetName()) or ''

    if actorId ~= '' then
        actors[actorId] = actorName
    end

    for i = 1, #(updated or {}) do
        local record = updated[i]
        local typeBatch = batch[record.nodeType]

        if not typeBatch then
            typeBatch = { updated = {}, removed = {}, patched = {} }
            batch[record.nodeType] = typeBatch
        end

        folderIds[record.folderId or 'root'] = true

        local data = m.Store.BuildClientData(record)
        typeBatch.updated[#typeBatch.updated + 1] = data
        studioNodes[#studioNodes + 1] = record.id
        studioNodes[#studioNodes + 1] = record.version or 1
        studioNodes[#studioNodes + 1] = actorId

        local coords = m.Store.ResolveCoords(record)

        if coords then
            local group = markerGroups[record.nodeType]

            if not group then
                group = {}
                markerGroups[record.nodeType] = group
            end

            group[#group + 1] = record.id
            group[#group + 1] = record.label or record.id
            group[#group + 1] = math.floor(coords.x * 10.0 + 0.5)
            group[#group + 1] = math.floor(coords.y * 10.0 + 0.5)
            group[#group + 1] = math.floor(coords.z * 10.0 + 0.5)
            group[#group + 1] = record.disabled and 1 or 0
        end

        m.Init.Invalidate(record.nodeType)
    end

    for i = 1, #(removed or {}) do
        local entry = removed[i]
        local nodeType = type(entry) == 'table' and entry.nodeType or nil
        local nodeId = type(entry) == 'table' and entry.id or entry

        if type(entry) == 'table' and entry.folderId then
            folderIds[entry.folderId] = true
        end

        if nodeType then
            local typeBatch = batch[nodeType]

            if not typeBatch then
                typeBatch = { updated = {}, removed = {}, patched = {} }
                batch[nodeType] = typeBatch
            end

            typeBatch.removed[#typeBatch.removed + 1] = nodeId
            m.Init.Invalidate(nodeType)
        end

        studioDeleted[#studioDeleted + 1] = nodeId
        studioDeleted[#studioDeleted + 1] = actorId
    end

    local playerIds = editorPlayerIds()

    if next(batch) then
        local publicBatch = nil

        for nodeType, typeBatch in pairs(batch) do
            local manager = m.WorldRoot.nodeManagers[nodeType]

            if not (manager and manager.serverOnly) then
                publicBatch = publicBatch or {}
                publicBatch[nodeType] = typeBatch
            end
        end

        for _, player in pairs(SEED.GetPlayers()) do
            local source = player.source

            if m.HasEditorAccess(player) then
                m:EmitClient('syncNodes', source, batch)
            elseif publicBatch and player:GetSession('worldEditorInitSent') then
                m:EmitClient('syncNodes', source, publicBatch)
            end
        end
    end

    if #playerIds > 0 then
        m:EmitClients('studioSync', playerIds, {
            markers = next(markerGroups) and markerGroups or nil,
            removed = #studioDeleted > 0 and (function()
                local ids = {}

                for i = 1, #studioDeleted, 2 do
                    ids[#ids + 1] = studioDeleted[i]
                end

                return ids
            end)() or nil,
            nodes = #studioNodes > 0 and studioNodes or nil,
            deleted = #studioDeleted > 0 and studioDeleted or nil,
            actors = next(actors) and actors or nil,
            folders = next(folderIds) and (function()
                local list = {}

                for folderId in pairs(folderIds) do
                    list[#list + 1] = folderId
                end

                return list
            end)() or nil,
        })
    end
end

function Sync.Folders(record, previousParentId, moved)
    local playerIds = editorPlayerIds()

    if #playerIds == 0 then
        return
    end

    local folders = { record.parentId or 'root' }

    if moved and previousParentId ~= record.parentId then
        folders[#folders + 1] = previousParentId or 'root'
    end

    m:EmitClients('studioSync', playerIds, { folders = folders })
end

function Sync.FolderRemoved(parentId)
    local playerIds = editorPlayerIds()

    if #playerIds == 0 then
        return
    end

    m:EmitClients('studioSync', playerIds, { folders = { parentId or 'root' } })
end

function Sync.Settings(settingsId, values)
    m.Init.Invalidate(m.INIT_SETTINGS_SEGMENT)

    m:EmitClient('updateSettings', -1, settingsId, values)

    local playerIds = editorPlayerIds()

    if #playerIds > 0 then
        m:EmitClients('studioSync', playerIds, { settings = { settingsId } })
    end
end

function Sync.SettingsPatch(settingsId, patch)
    m.Init.Invalidate(m.INIT_SETTINGS_SEGMENT)

    m:EmitClient('patchSettings', -1, settingsId, patch)
end

function Sync.ToPlayer(playerId)
    m.Init.Send(playerId)
end
