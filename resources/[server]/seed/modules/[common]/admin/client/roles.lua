--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')
local rolesUiVisible = false

local ui = Modules.Get('ui')

local Player = SEED.Classes.CPlayer

function Player.GetRoles()
    return Player.GM.roles
end

function Player.GetRole(roleId)
    local playerRoles = Player.GM.roles

    for i = 1, #playerRoles do
        if playerRoles[i].id == roleId then
            return playerRoles[i]
        end
    end

    return nil
end

function Player.HasRole(roleId)
    return Player.GetRole(roleId) ~= nil
end

local function closeFrame()
    rolesUiVisible = false

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    ui.vueUi:SendMessage({ action = "adminRoles_setInterfaceData", data = { visible = false } })
    ui.vueUi:Unfocus("adminRoles")
end

local function replyRoleAction(cb, errorCode, successLabel, reply)
    if errorCode then
        GAME.Notification("~r~" .. m.Errors[errorCode])
        cb({})
        return
    end

    GAME.Notification(i18n(successLabel))
    cb(reply)
end

local UiReceivers = {
    ["adminRoles_hideUI"] = function(data, cb)
        closeFrame()
        cb({})
    end,

    ["adminRoles_create"] = function(data, cb)
        m:TriggerServerCallback("createRole", function(errorCode, roleId, position)
            replyRoleAction(cb, errorCode, "admin_role_added", { id = roleId, position = position })
        end, data.name, data.permissions)
    end,

    ["adminRoles_edit"] = function(data, cb)
        m:TriggerServerCallback("editRole", function(errorCode)
            replyRoleAction(cb, errorCode, "admin_role_edited", { ok = true })
        end, data.roleId, data.name, data.permissions)
    end,

    ["adminRoles_move"] = function(data, cb)
        m:TriggerServerCallback("updateRolePosition", function(errorCode, rolesPositions)
            replyRoleAction(cb, errorCode, "admin_role_position_edited", { positions = rolesPositions })
        end, data.roleId, data.position)
    end,

    ["adminRoles_delete"] = function(data, cb)
        m:TriggerServerCallback("deleteRole", function(errorCode)
            replyRoleAction(cb, errorCode, "admin_role_removed", { ok = true })
        end, data.roleId)
    end,

    ["adminRoles_showMembers"] = function(data, cb)
        closeFrame()

        m:TriggerServerCallback("getPlayersWithRole", function(errorCode, players)
            if errorCode then
                GAME.Notification("~r~" .. m.Errors[errorCode])
                return
            end

            m.OpenPlayersMenu(players)
            m.ignorePlayersListRefresh = true
        end, data.roleId)

        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)

local function showFrame()
    m:TriggerServerCallback('getManageRolesUiData', function(errorCode, roles, permissions)
        if errorCode then
            return
        end

        local uiPermissions = {}

        for id, permission in pairs(permissions) do
            uiPermissions[#uiPermissions + 1] = {
                id = id,
                label = i18n(permission.nameLabel),
                description = getLocaleKey(permission.descLabel)
            }
        end

        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        rolesUiVisible = true

        ui.vueUi:SendMessage({
            action = "adminRoles_setInterfaceData",
            data = { visible = true, roles = roles, permissions = uiPermissions }
        })
        ui.vueUi:Focus(true, false, "adminRoles")

        m:Thread(function()
            while rolesUiVisible do
                EnableControlAction(0, 249 , true)
                Wait(0)
            end
        end)
    end)
end

m:OnNet('role:init', function(clRole)
    local role = m.CRole(clRole.id, clRole.position, clRole.name, clRole.permissions)
    m.RegisterRole(role)
end)

m:OnNet('role:removed', function(roleId)
    local role = m.Roles[roleId]
    if not role then return end
    role:Destroy()
end)

m:OnNet('role:sync', function(clRole)
    local role = m.Roles[clRole.id]
    if not role then return end

    role:Rename(clRole.name)
    role:SetPosition(clRole.position)
    role:SetPermissions(clRole.permissions)
end)

m:OnNet('updateRolesPositions', function(rolesPositions)
    local roles = m.GetRoles()
    SEED.PositionManager.UpdateAllPositions(roles, rolesPositions, false)
end)

m:On('adminMenuCreated', function()
    m.adminServerManagementMenu:AddButton(i18n("admin_roles_management")):SetRightText("➤"):SetIcon('users'):on("buttonPress", function()
        if not CPlayer.HasPermission('manage_roles') then
            GAME.Notification(i18n("admin_roles_not_allowed"))
            return
        end

        m.adminServerManagementMenu:Show(false, true)
        showFrame()
    end)
end)
