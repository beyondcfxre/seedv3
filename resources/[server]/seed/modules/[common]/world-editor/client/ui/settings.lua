--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local Settings = m.Settings
local UiReceivers = Editor.UiReceivers

UiReceivers['worldEditor_getSettingsCatalog'] = Editor.ServerCbReceiver('getWorldEditorSettingsCatalog', {
    onError = function()
        return { entries = {}, folders = {} }
    end,
})

UiReceivers['worldEditor_requestSettings'] = Editor.ServerCbReceiver('getWorldEditorSettings', {
    args = { 'moduleId' },
    notifyError = true,
    onSuccess = function(_, result)
        return {
            fields = result and result.fields or {},
            values = Editor.ToUiValue(result and result.values or {}),
            labels = result and result.labels,
        }
    end,
})

UiReceivers['worldEditor_getSettingsPermissions'] = Editor.ServerCbReceiver('getWorldEditorSettingsPermissions', {
    args = { 'moduleId' },
    notifyError = true,
})

UiReceivers['worldEditor_setSettingsPermissions'] = Editor.ServerCbReceiver('setWorldEditorSettingsPermissions', {
    args = { 'moduleId', 'permissions' },
    notifyError = true,
})

UiReceivers['worldEditor_getSettingsFolderPermissions'] = Editor.ServerCbReceiver('getWorldEditorSettingsFolderPermissions', {
    args = { 'folderId' },
    notifyError = true,
})

UiReceivers['worldEditor_setSettingsFolderPermissions'] = Editor.ServerCbReceiver('setWorldEditorSettingsFolderPermissions', {
    args = { 'folderId', 'permissions' },
    notifyError = true,
})

UiReceivers['worldEditor_syncSettingsChildrenPermissions'] = Editor.ServerCbReceiver('syncWorldEditorSettingsChildrenPermissions', {
    args = { 'folderId' },
    notifyError = true,
})

UiReceivers['worldEditor_setSettingsPreview'] = function(data, cb)
    if not Editor.IsOpen() then
        cb(nil)
        return
    end

    cb({ success = Settings.SetPreview(data.moduleId, data.fields) })
end

UiReceivers['worldEditor_clearSettingsPreview'] = Editor.WithoutPermission(function(data, cb)
    Settings.ClearPreview(data.moduleId)
    cb({ success = true })
end)