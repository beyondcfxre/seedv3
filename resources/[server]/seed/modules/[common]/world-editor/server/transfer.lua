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

local Transfer = m.Transfer
local Errors = m.MANAGE_ERRORS

local function shareUrl()
    return GetConvar('seed_worldEditorShareUrl', '')
end

function Transfer.Summarize(kind, id)
    if kind == 'folder' then
        local folder = m.Store.GetFolder(id)
        local nodes, folders = 0, 0

        for _, record in pairs(m.Store.nodes) do
            if record.folderId == id then
                nodes = nodes + 1
            end
        end

        for _, record in pairs(m.Store.folders) do
            if record.parentId == id then
                folders = folders + 1
            end
        end

        return {
            kind = kind,
            id = id,
            label = folder and folder.name or id,
            nodes = nodes,
            folders = folders,
            size = nodes + folders,
        }
    end

    local record = m.Store.nodes[id]

    return {
        kind = kind,
        id = id,
        label = record and record.label or id,
        nodes = record and 1 or 0,
        folders = 0,
        size = record and 1 or 0,
    }
end

function Transfer.Share(kind, id, options)
    if shareUrl() == '' then
        return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE] or 'world_editor_error_share_service_unavailable')
    end

    return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
end

function Transfer.Preview(code, targetFolderId)
    if type(code) ~= 'string' or #code < 4 then
        return nil, m.Errors.Msg(m.ErrorKeys[Errors.INVALID_SHARE_CODE])
    end

    if shareUrl() == '' then
        return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
    end

    return { code = code, targetFolderId = targetFolderId, problems = {} }
end

function Transfer.Import(code, targetFolderId, options, actor)
    return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
end

function Transfer.ShareSettings(settingsId)
    return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
end

function Transfer.PreviewSettings(code)
    return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
end

function Transfer.ImportSettings(code, settingsId, actor)
    return nil, m.Errors.Msg(m.ErrorKeys[Errors.SHARE_SERVICE_UNAVAILABLE])
end
