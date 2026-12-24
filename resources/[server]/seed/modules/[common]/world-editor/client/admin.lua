--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor

local adminMod = Modules.Get('admin')

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton('Studio'):SetRightText('➤'):SetIcon('globe'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_world_editor') then
            GAME.Notification(m.Errors.Text(m.MANAGE_ERRORS.INSUFFICIENT_PERMISSION))
            return
        end

        adminMod.adminServerManagementMenu:Show(false, true)
        m.SetWorldEditorDisplay(true)
    end)

    if adminMod.masksSubmenu then
        adminMod.masksSubmenu:on('close', function(_, goingToMenu)
            if goingToMenu then return end
            m.SetWorldEditorDisplay(true)
        end)

        m.RegisterCategoryAction('Masques', function()
            m.SetWorldEditorDisplay(false)
            adminMod.masksSubmenu:Show(true)
        end)
    end
end)

adminMod:On('noclipToggling', function(active)
    if active and Editor.IsOpen() then
        Editor.Close()
    end
end)

SEED.AddCommand('studio', function()
    if Editor.IsOpen() then
        Editor.Close()
        return
    end

    m.SetWorldEditorDisplay(true)
end, { help = i18n('world_editor_studio_command_help') }, { permission = 'manage_world_editor' })