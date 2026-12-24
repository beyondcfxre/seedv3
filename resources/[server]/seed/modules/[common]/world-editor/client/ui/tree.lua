--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local Errors = m.Errors
local Fields = m.Fields
local Markers = m.Markers
local UiReceivers = Editor.UiReceivers

local ui = Modules.Get('ui')

local function reportItemErrors(_, result)
    Editor.NotifyErrors(result.errors)

    result.errors = Editor.ErrorsToUi(result.errors)
    result.peek = Editor.PeekToUi(result.peek)

    return { result = result }
end

local function asResult(_, result)
    return { result = result }
end

local function failWithError(message)
    GAME.Notification(message)

    return Editor.UiError(message)
end

UiReceivers['worldEditor_reloadFolderTree'] = Editor.LatentCbReceiver('getWorldEditorFolderTree', 'worldEditorFolderTree', {
    args = function(data)
        return data.keepSession == true
    end,
    onSuccess = function(_, roots, markers)
        if markers then
            Markers.Set(markers)
        end

        return { roots = roots or {} }
    end,
})

UiReceivers['worldEditor_refreshExplorer'] = Editor.LatentCbReceiver('refreshWorldEditorExplorer', 'worldEditorExplorerRefreshed', {
    args = function(data)
        return data.nodeId, data.expandedFolders
    end,
    onSuccess = function(_, roots, markers, reveal, listings, load)
        if markers then
            Markers.Set(markers)
        end

        if load then
            load.fieldValues = Editor.ToUiValue(load.fieldValues)
        end

        return { roots = roots or {}, reveal = reveal, listings = listings, load = load }
    end,
})

UiReceivers['worldEditor_resumeSession'] = function(data, cb)
    if rawtype(data.nodeIds) ~= 'table' then
        m:EmitServerCb('replayWorldEditorSession', function(err, resumed, feed)
            if err or not resumed then
                cb({ expired = true })
                return
            end

            if feed then
                Markers.ApplyStudioFeed(feed)
            end

            cb({ expired = false })
        end)
        return
    end

    m:EmitServerCb('resumeWorldEditorSession', function(err, markers, versions)
        if err then
            cb(nil)
            return
        end

        Markers.Set(markers)
        cb({ versions = versions or {} })
    end, data.nodeIds)
end

UiReceivers['worldEditor_expandFolder'] = Editor.ServerCbReceiver('getWorldEditorFolderChildren', {
    args = { 'folderId' },
    notifyError = true,
    onError = function()
        return { children = {}, nodes = {} }
    end,
    onSuccess = function(_, children, nodes)
        return { children = children or {}, nodes = nodes or {} }
    end,
})

UiReceivers['worldEditor_refreshFolders'] = Editor.ServerCbReceiver('getWorldEditorFoldersChildren', {
    args = { 'folderIds' },
    onSuccess = function(_, folders)
        return { folders = folders or {} }
    end,
})

UiReceivers['worldEditor_searchTree'] = Editor.LatentCbReceiver('searchWorldEditorTree', 'worldEditorTreeSearch', {
    args = { 'query', 'offset' },
})

UiReceivers['worldEditor_newFolder'] = Editor.ServerCbReceiver('createWorldEditorFolder', {
    args = { 'parentId', 'name' },
    notifyError = true,
    onSuccess = function(data, folder)
        return { folder = folder, parentId = data.parentId }
    end,
})

UiReceivers['worldEditor_renameFolder'] = Editor.ServerCbReceiver('renameWorldEditorFolder', {
    args = { 'id', 'name' },
    notifyError = true,
    onSuccess = function(data, name)
        return { id = data.id, name = name }
    end,
})

UiReceivers['worldEditor_deleteFolder'] = Editor.ServerCbReceiver('deleteWorldEditorFolder', {
    args = { 'id' },
    notifyError = true,
    onSuccess = function(data, peek)
        return { id = data.id, parentId = data.parentId, peek = Editor.PeekToUi(peek) }
    end,
})

UiReceivers['worldEditor_getRoles'] = Editor.ServerCbReceiver('getWorldEditorRoles', {
    onError = function()
        return {}
    end,
    onSuccess = function(_, roles)
        return roles or {}
    end,
})

UiReceivers['worldEditor_getFolderPermissions'] = Editor.ServerCbReceiver('getWorldEditorFolderPermissions', {
    args = { 'folderId' },
})

UiReceivers['worldEditor_setFolderPermissions'] = Editor.ServerCbReceiver('setWorldEditorFolderPermissions', {
    args = { 'folderId', 'permissions' },
    notifyError = true,
    onSuccess = function(data, playerPerm)
        return { folderId = data.folderId, permissions = data.permissions, playerPerm = playerPerm }
    end,
})

UiReceivers['worldEditor_syncChildrenPermissions'] = Editor.ServerCbReceiver('syncWorldEditorChildrenPermissions', {
    args = { 'folderId' },
    notifyError = true,
})

UiReceivers['worldEditor_pasteItems'] = Editor.ServerCbReceiver('pasteWorldEditorItems', {
    args = { 'mode', 'items', 'targetFolderId', 'overrides' },
    onError = failWithError,
    onSuccess = reportItemErrors,
})

UiReceivers['worldEditor_deleteItems'] = Editor.ServerCbReceiver('deleteWorldEditorItems', {
    args = { 'items' },
    onError = failWithError,
    onSuccess = reportItemErrors,
})

UiReceivers['worldEditor_setItemsDisabled'] = Editor.ServerCbReceiver('setWorldEditorItemsDisabled', {
    args = function(data)
        return data.items, data.disabled == true
    end,
    onError = failWithError,
    onSuccess = reportItemErrors,
})

UiReceivers['worldEditor_summarizeTransfer'] = Editor.ServerCbReceiver('summarizeWorldEditorTransfer', {
    args = { 'kind', 'id' },
    onError = Editor.UiError,
    onSuccess = asResult,
})

UiReceivers['worldEditor_shareTransfer'] = Editor.ServerCbReceiver('shareWorldEditorTransfer', {
    args = { 'kind', 'id', 'options' },
    onError = Editor.UiError,
    onSuccess = asResult,
})

UiReceivers['worldEditor_previewShare'] = Editor.ServerCbReceiver('previewWorldEditorShare', {
    args = { 'code', 'targetFolderId' },
    onError = Editor.UiError,
    onSuccess = function(_, preview)
        preview.problems = Editor.ErrorsToUi(preview.problems)

        return { result = preview }
    end,
})

UiReceivers['worldEditor_importShare'] = Editor.ServerCbReceiver('importWorldEditorShare', {
    args = { 'targetFolderId', 'code' },
    onError = Editor.UiError,
    onSuccess = asResult,
})

local function textsOf(labels)
    local out = {}

    for i, label in ipairs(Editor.RecordsOf(labels)) do
        out[i] = Fields.Text(label)
    end

    return out
end

UiReceivers['worldEditor_previewSettingsShare'] = Editor.ServerCbReceiver('previewWorldEditorSettingsShare', {
    args = { 'code', 'ignoreRefused' },
    onError = Editor.UiError,
    onSuccess = function(_, preview)
        preview.problems = Editor.ErrorsToUi(preview.problems)

        local settings = preview.settings
        settings.denied = textsOf(settings.denied)

        for _, page in ipairs(Editor.RecordsOf(settings.pages)) do
            page.label = Fields.Text(page.label)
            page.fields = textsOf(page.fields)
        end

        return { result = preview }
    end,
})

UiReceivers['worldEditor_importSettingsShare'] = Editor.ServerCbReceiver('importWorldEditorSettingsShare', {
    args = { 'code', 'ignoreRefused' },
    onError = Editor.UiError,
    onSuccess = asResult,
})

UiReceivers['worldEditor_undo'] = Editor.ServerCbReceiver('undoWorldEditor', {
    notifyError = true,
    onSuccess = function(_, result)
        result.label = Errors.Text(result.label)
        result.peek = Editor.PeekToUi(result.peek)

        GAME.Notification(i18n('world_editor_undone', result.label))

        return result
    end,
})

UiReceivers['worldEditor_peekHistory'] = Editor.ServerCbReceiver('peekWorldEditorHistory', {
    onSuccess = function(_, peek)
        return Editor.PeekToUi(peek)
    end,
})

local function actorOf(actors, actorId, me)
    return { mine = actorId == me, by = rawtype(actors) == 'table' and actors[actorId] or nil }
end

function Editor.PushStudioChanges(feed)
    if not Editor.IsOpen() or not ui.vueUi then
        return
    end

    local me = GetPlayerServerId(PlayerId())
    local changed, deleted = feed.nodes or {}, feed.deleted or {}
    local nodes, removed = {}, {}

    for i = 1, #changed - 2, 3 do
        local entry = actorOf(feed.actors, changed[i + 2], me)
        entry.id, entry.version = changed[i], changed[i + 1]
        nodes[#nodes + 1] = entry
    end

    for i = 1, #deleted - 1, 2 do
        local entry = actorOf(feed.actors, deleted[i + 1], me)
        entry.id = deleted[i]
        removed[#removed + 1] = entry
    end

    local folders = feed.folders or {}
    local settings = feed.settings or {}

    if #nodes == 0 and #removed == 0 and #folders == 0 and #settings == 0 then
        return
    end

    ui.vueUi:SendMessage({
        action = 'worldEditor_studioSync',
        nodes = nodes,
        deleted = removed,
        folders = folders,
        settings = settings,
    })
end

m:OnNet('historyPeek', function(peek)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'worldEditor_historyPeek',
        peek = Editor.PeekToUi(peek),
    })
end)