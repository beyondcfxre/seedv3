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

local function editor(playerId)
    local player = m.GetEditorPlayer(playerId)

    if player then
        m.Sessions.Open(player)
    end

    return player
end

m:OnNetCb('getWorldEditorSettingsCatalog', function(playerId, reply)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Settings.Catalog())
end)

m:OnNetCb('getWorldEditorSettings', function(playerId, reply, settingsId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local result, err = m.Settings.Get(settingsId)

    if not result then
        return reply(err or { key = 'world_editor_error_settings_not_found' })
    end

    reply(nil, result)
end)

m:OnNetCb('getWorldEditorSettingsPermissions', function(playerId, reply, settingsId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Settings.PermissionsView(settingsId))
end)

m:OnNetCb('setWorldEditorSettingsPermissions', function(playerId, reply, settingsId, permissions)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    m.Settings.SetPermissions(settingsId, permissions, player)
    reply(nil, { moduleId = settingsId, playerPerm = m.EditorPermissions.MANAGE })
end)

m:OnNetCb('getWorldEditorSettingsFolderPermissions', function(playerId, reply, folderId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Settings.FolderPermissionsView(folderId))
end)

m:OnNetCb('setWorldEditorSettingsFolderPermissions', function(playerId, reply, folderId, permissions)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    m.Settings.SetFolderPermissions(folderId, permissions)
    reply(nil, true)
end)

m:OnNetCb('syncWorldEditorSettingsChildrenPermissions', function(playerId, reply, folderId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, true)
end)

m:OnNetCb('getWorldEditorTimeline', function(playerId, reply, query)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Timeline.Get(query))
end)

m:OnNetCb('getWorldEditorTimelineEntry', function(playerId, reply, seq, offset)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local detail, err = m.Timeline.GetEntry(seq, offset)

    if not detail then
        return reply(err or { key = 'world_editor_error_timeline_entry_not_found' })
    end

    reply(nil, detail)
end)

m:OnNetCb('getWorldEditorTimelineLine', function(playerId, reply, seq)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local line, err = m.Timeline.GetLine(seq)

    if not line then
        return reply(err or { key = 'world_editor_error_timeline_entry_not_found' })
    end

    reply(nil, line)
end)

m:OnNetCb('restoreWorldEditorTimeline', function(playerId, reply, seq, options)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.Timeline.Restore(seq, options, player)

    if not result then
        return reply(err or { key = 'world_editor_error_timeline_not_restorable' })
    end

    reply(nil, result)
end)

m:OnNetCb('rewriteWorldEditorPatchnote', function(playerId, reply, lines)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    m.Ai.Patchnote(player, lines, function(rewritten, err)
        if not rewritten then
            return reply(err or { key = 'world_editor_error_ai_failed' })
        end

        reply(nil, { lines = rewritten })
    end)
end)

m:OnNet('closeWorldEditorTimeline', function(playerId)
end)

m:OnNetCb('peekWorldEditorHistory', function(playerId, reply)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.History.Peek(playerId))
end)

m:OnNetCb('undoWorldEditor', function(playerId, reply)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.History.Undo(player)

    if not result then
        return reply(err or { key = 'world_editor_error_node_not_found' })
    end

    reply(nil, result)
end)

m:OnNet('closeWorldEditorSession', function(playerId)
    m.Sessions.Close(playerId)
end)

m:OnNetCb('resumeWorldEditorSession', function(playerId, reply, nodeIds)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local versions = {}

    for _, nodeId in ipairs(type(nodeIds) == 'table' and nodeIds or {}) do
        local record = m.Store.nodes[nodeId]
        versions[nodeId] = record and (record.version or 1) or false
    end

    reply(nil, m.Store.GetMarkers(), versions)
end)

m:OnNetCb('replayWorldEditorSession', function(playerId, reply)
    local player = m.GetEditorPlayer(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local resumed = m.Sessions.Get(playerId) ~= nil

    m.Sessions.Open(player)

    reply(nil, resumed, { markers = m.Store.GetMarkers() })
end)

m:OnNetCb('summarizeWorldEditorTransfer', function(playerId, reply, kind, id)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    reply(nil, m.Transfer.Summarize(kind, id))
end)

m:OnNetCb('shareWorldEditorTransfer', function(playerId, reply, kind, id, options)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local result, err = m.Transfer.Share(kind, id, options)

    if not result then
        return reply(err)
    end

    reply(nil, result)
end)

m:OnNetCb('previewWorldEditorShare', function(playerId, reply, code, targetFolderId)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local preview, err = m.Transfer.Preview(code, targetFolderId)

    if not preview then
        return reply(err)
    end

    reply(nil, preview)
end)

m:OnNetCb('importWorldEditorShare', function(playerId, reply, targetFolderId, code, options)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.Transfer.Import(code, targetFolderId, options, player)

    if not result then
        return reply(err)
    end

    reply(nil, result)
end)

m:OnNetCb('previewWorldEditorSettingsShare', function(playerId, reply, code, ignoreRefused)
    if not editor(playerId) then
        return reply(NO_ACCESS)
    end

    local preview, err = m.Transfer.PreviewSettings(code, ignoreRefused)

    if not preview then
        return reply(err)
    end

    reply(nil, preview)
end)

m:OnNetCb('importWorldEditorSettingsShare', function(playerId, reply, code, ignoreRefused)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local result, err = m.Transfer.ImportSettings(code, ignoreRefused, player)

    if not result then
        return reply(err)
    end

    reply(nil, result)
end)

m:OnNet('worldEditorAiChat', function(playerId, text, context)
    local player = editor(playerId)

    if player then
        m.Ai.Chat(player, text, context)
    end
end)

m:OnNet('worldEditorAiVoice', function(playerId, audio, format, context)
    local player = editor(playerId)

    if player then
        m.Ai.Voice(player, audio, format, context)
    end
end)

m:OnNet('worldEditorAiQuickAction', function(playerId, action, nodeId)
    local player = editor(playerId)

    if player then
        m.Ai.QuickAction(player, action, nodeId)
    end
end)

m:OnNet('worldEditorAiReset', function(playerId)
    local player = editor(playerId)

    if player then
        m.Ai.Reset(player)
    end
end)

m:OnNet('worldEditorAiConfirm', function(playerId, decision)
    local player = editor(playerId)

    if player then
        m.Ai.Confirm(player, decision)
    end
end)

m:OnNet('worldEditorAiUndo', function(playerId)
    local player = editor(playerId)

    if player then
        m.Ai.Undo(player)
    end
end)

m:OnNet('worldEditorAiProbeResult', function(playerId, id, result)
    local player = editor(playerId)

    if player then
        m.Ai.ProbeResult(player, id, result)
    end
end)

m:OnNetCb('writeWorldEditorBugReport', function(playerId, reply, description)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    local text = type(description) == 'string' and description:sub(1, 4000) or ''

    if text == '' then
        return reply({ key = 'world_editor_error_ai_invalid_input' })
    end

    local report = {
        id = DB.GenerateId(),
        description = text,
        accountId = player:GetAccountId(),
        characterName = player:GetFullName(),
        nodeId = player:GetSession('editorNodeId'),
        at = os.time(),
        status = 'open',
    }

    DB.Set('we_bug_reports', report.id, report)

    reply(nil, report)
end)

m:OnNetCb('transcribeWorldEditorBugReport', function(playerId, reply, audio, format)
    local player = editor(playerId)

    if not player then
        return reply(NO_ACCESS)
    end

    m.Ai.Transcribe(audio, format, function(text, err)
        if not text then
            return reply(m.ErrorKeys[err] and { key = m.ErrorKeys[err] } or { key = 'world_editor_error_ai_unavailable' })
        end

        reply(nil, text)
    end)
end)

m:OnNet('requestInitSegments', function(playerId, needs)
    if not SEED.GetPlayer(playerId) then
        return
    end

    if needs == true then
        local all = {}

        for key in pairs(m.Init.Manifest(playerId)) do
            all[key] = true
        end

        m.Init.SendSegments(playerId, all)
        return
    end

    if type(needs) == 'table' then
        m.Init.SendSegments(playerId, needs)
    end
end)
