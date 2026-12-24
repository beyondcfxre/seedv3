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
local UiReceivers = Editor.UiReceivers

local ui = Modules.Get('ui')

local function rowsToUi(rows)
    local out = {}

    for i = 1, #rows do
        local row = rows[i]

        out[i] = {
            seq = row[1],
            at = row[2],
            action = row[3],
            label = row[4],
            actor = row[5] or nil,
            missing = row[6] or nil,
            lost = row[7] or nil,
            assisted = row[8] or nil,
            count = row[9] or nil,
        }
    end

    return out
end

UiReceivers['worldEditor_getTimeline'] = Editor.ServerCbReceiver('getWorldEditorTimeline', {
    args = { 'query' },
    notifyError = true,
    onError = function()
        return { rows = {} }
    end,
    onSuccess = function(_, page)
        return { rows = rowsToUi(page.rows), cursor = page.cursor }
    end,
})

UiReceivers['worldEditor_getTimelineEntry'] = Editor.ServerCbReceiver('getWorldEditorTimelineEntry', {
    args = { 'seq', 'offset' },
    onError = Editor.UiError,
    onSuccess = function(_, detail)
        local why = detail.restore and Errors.Text(detail.restore.why)

        detail = Editor.ToUiValue(detail)

        if detail.restore then
            detail.restore.why = why
        end

        return { result = detail }
    end,
})

UiReceivers['worldEditor_getTimelineLine'] = Editor.ServerCbReceiver('getWorldEditorTimelineLine', {
    args = { 'seq' },
    onError = Editor.UiError,
    onSuccess = function(_, line)
        return { result = Editor.ToUiValue(line) }
    end,
})

UiReceivers['worldEditor_rewritePatchnote'] = Editor.ServerCbReceiver('rewriteWorldEditorPatchnote', {
    args = { 'lines' },
    latent = true,
    onError = Editor.UiError,
    onSuccess = function(_, result)
        return { result = result }
    end,
})

UiReceivers['worldEditor_restoreTimeline'] = Editor.ServerCbReceiver('restoreWorldEditorTimeline', {
    args = { 'seq', 'options' },
    onError = Editor.UiError,
    onSuccess = function(_, result)
        Editor.NotifyErrors(result.warnings)
        result.warnings = nil

        GAME.Notification(i18n('world_editor_timeline_restored', Fields.Text(result.label) or ''))

        return { result = result }
    end,
})

UiReceivers['worldEditor_closeTimeline'] = function(_, cb)
    m:EmitServer('closeWorldEditorTimeline')
    cb({})
end

m:OnNet('timelineAdded', function(rows, reload)
    if not Editor.IsOpen() or not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'worldEditor_timelineAdded',
        rows = rowsToUi(rows),
        reload = reload or nil,
    })
end)