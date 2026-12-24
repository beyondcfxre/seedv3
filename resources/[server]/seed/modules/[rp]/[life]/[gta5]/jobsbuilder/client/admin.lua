--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local adminMod = Modules.Get('admin')

local fineMenu, addFineMenu, editFinesMenu, editFineMenu

local isInit = false

local function populateFineMenu(menu, fine)
    menu:Reset()

    local nameInput = menu:AddInput(i18n('jobsbuilder_fine_name'), fine.name, i18n('jobsbuilder_fine_name_placeholder')):SetIcon('pencil'):SetMinLength(4)
    nameInput:on('inputChange', function(value)
        fine.name = value
    end)

    local amountInput = menu:AddInput(i18n('jobsbuilder_fine_amount'), fine.amount and tostring(fine.amount) or nil, '500'):SetIcon('banknote')
    amountInput:on('inputChange', function(value)
        local amount = tonumber(value)
        if not amount or amount < 0 then
            GAME.Notification(i18n('jobsbuilder_fine_invalid_amount'))
            amountInput:SetValue(fine.amount and tostring(fine.amount) or nil)
            return
        end

        fine.amount = amount
    end)

    local descriptionInput = menu:AddInput(i18n("jobsbuilder_fine_description"), fine.description, i18n("details")):SetIcon("text-align-start")
    descriptionInput:on("inputChange", function(value)
        fine.description = value
    end)

    if not fine.id then
        local categoryIndex = 0
        local categories = {
            i18n('ticket'),
            i18n('minor_offense'),
            i18n('major_offense'),
            i18n('crime'),
            i18n('federal_crime'),
            i18n('judicial_fines'),
        }

        local categoryList = menu:AddList(i18n('jobsbuilder_fine_category'), categories, nil, categoryIndex):SetIcon('folder')
        categoryList:on('listChange', function(newIndex)
            categoryIndex = newIndex
            fine.category = categoryIndex - 1
        end)

        if not fine.category then
            fine.category = categoryIndex
        end
    end

    if fine.id then
        menu:AddButton(i18n('jobsbuilder_fine_delete')):SetRightText('➤'):SetIcon('trash'):on('buttonPress', function()
            m:EmitServerCb('deleteFine', function(success, errorCode)
                if not success then
                    GAME.Notification(i18n(m.Errors[errorCode] or 'jobsbuilder_fine_delete_error'), 'error')
                    return
                end

                menu:Show(false, true)
            end, fine.id)
        end)
    end

    menu:AddButton(fine.id and i18n('jobsbuilder_fine_save_changes') or i18n('jobsbuilder_fine_add_this')):SetIcon('save'):SetRightText('➤'):on('buttonPress', function()
        if fine.id then
            m:EmitServerCb('editFine', function(success, errorCode)
                if not success then
                    GAME.Notification(i18n(m.Errors[errorCode] or 'jobsbuilder_fine_update_error'), 'error')
                    return
                end

                menu:Show(false, true)
            end, fine.id, fine.name, fine.amount, fine.description)
        else
            m:EmitServerCb('addFine', function(success, errorCode)
                if not success then
                    GAME.Notification(i18n(m.Errors[errorCode] or 'jobsbuilder_fine_add_error'), 'error')
                    return
                end

                menu:Show(false, true)
            end, fine.name, fine.amount, fine.category, fine.description)
        end
    end)

    menu:Refresh()
end

local function initMenu()
    fineMenu = SEED.Classes.xMenu('fine_admin', i18n('jobsbuilder_fines_config'), i18n('jobsbuilder_fines_config_desc'), true, false)
    addFineMenu = SEED.Classes.xMenu('fine_admin_add', i18n('jobsbuilder_fine_add'), i18n('jobsbuilder_fine_add'), true, false)
    editFinesMenu = SEED.Classes.xMenu('fine_admin_edit', i18n('jobsbuilder_fine_edit_one'), i18n('jobsbuilder_fine_edit_one'), true, false)
    editFineMenu = SEED.Classes.xMenu('fine_admin_edithis', i18n('jobsbuilder_fine_edit_this'), i18n('jobsbuilder_fine_edit_this'), true, false)

    fineMenu:AddSubmenu(addFineMenu):SetIcon('plus')
    addFineMenu:on('beforeOpening', function()
        populateFineMenu(addFineMenu, {})
    end)

    fineMenu:AddSubmenu(editFinesMenu):SetIcon('square-pen')
    editFinesMenu:on('beforeOpening', function()
        local p = promise.new()

        m:EmitServerCb('getFines', function(serverFines)
            p:resolve(serverFines)
        end)

        local fines = Citizen.Await(p)
        editFinesMenu:Reset()

        for _, fine in ipairs(fines) do
            editFinesMenu:AddButton(('[%s] - %s'):format(fine.categoryId, fine.name)):SetIcon('receipt'):SetRightText('➤'):on('buttonPress', function()
                editFinesMenu:SwitchTo(editFineMenu)
                populateFineMenu(editFineMenu, fine)
            end)
        end

        editFinesMenu:Refresh()
    end)

    isInit = true
end

local policeAlertsMenu = nil

local function populatePoliceAlertsMenu()
    local menu = policeAlertsMenu
    if not menu then
        return
    end

    m:EmitServerCb('getPoliceAlertsHistory', function(alerts)
        menu:Reset()

        if #alerts == 0 then
            menu:AddButton(i18n('jobsbuilder_police_alerts_empty')):SetIcon('inbox')
        end

        for i = 1, #alerts do
            local alert = alerts[i]
            local description = ('%s (%s) — %s\n%s\n%s'):format(alert.author or '?', alert.identifier or '?', alert.society or '?', alert.firstText or '', alert.secondText or '')
            if alert.photo then
                description = ('%s\n%s'):format(description, alert.photo)
            end

            local icon = alert.type == m.EmergencyAlertType.GOVERNMENT and 'landmark' or 'shield'
            local button = menu:AddButton(('[%s] %s'):format(alert.date, alert.title)):SetIcon(icon):SetRightText(alert.author or '')
            button:SetDescription(description)
        end

        menu:Refresh()
    end)
end

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n('jobsbuilder_police_alerts_history')):SetRightText('➤'):SetIcon('megaphone'):on('buttonPress', function()
        if not CPlayer.HasPermission('view_police_alerts') then
            GAME.Notification(i18n('jobsbuilder_police_alerts_no_permission'))
            return
        end

        if not policeAlertsMenu then
            policeAlertsMenu = SEED.Classes.xMenu('police_alerts_admin', i18n('jobsbuilder_police_alerts_history'), i18n('jobsbuilder_police_alerts_history_desc'), true, false)
            policeAlertsMenu:on('beforeOpening', populatePoliceAlertsMenu)
        end

        adminMod.adminServerManagementMenu:SwitchTo(policeAlertsMenu)
    end)

	adminMod.adminServerManagementMenu:AddButton(i18n('jobsbuilder_fines_management')):SetRightText('➤'):SetIcon('file-text'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_fines') then
            GAME.Notification(i18n('jobsbuilder_fines_menu_no_permission'))
            return
        end

        if not isInit then
            initMenu()
        end

        adminMod.adminServerManagementMenu:SwitchTo(fineMenu)
	end)
end)
