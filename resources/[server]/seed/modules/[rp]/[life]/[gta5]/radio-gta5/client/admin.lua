--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')

local adminMod = Modules.Get('admin')

local societyMod = Modules.Get('society')

local radioMenu = nil
local addFrequencyMenu = nil
local editFrequenciesMenu = nil
local editFrequencyMenu = nil
local radioPlayersListMenu = nil

local isInit = false

local selectedSocietiesId = {}
local selectedLabel = nil
local selectedFrequency = nil

local function openSocietyPickerMenu(selectedSocietiesId, fromMenu)
    local chosenSocieties = {}

    for societyId in pairs(selectedSocietiesId) do
        chosenSocieties[#chosenSocieties + 1] = societyId
    end

    societyMod.OpenSocietyPickerMenu(true, chosenSocieties, nil, fromMenu, function(newChosenSocieties, cancelled)
        if cancelled then
            return
        end

        table.wipe(selectedSocietiesId)
        Utils.Table.ToSet(newChosenSocieties, selectedSocietiesId)
    end)
end

local function loadAddFrequencyMenu()
    addFrequencyMenu:Reset()

    local labelInput = addFrequencyMenu:AddInput(i18n("label"), selectedLabel, i18n("radio_admin_label_placeholder")):SetIcon('tag'):SetMaxLength(50):SetMinLength(4)

    labelInput:on('inputChange', function(value)
        selectedLabel = value
    end)

    local frequencyInput = addFrequencyMenu:AddInput(i18n("frequency"), selectedFrequency, '10.05'):SetIcon('radio')

    frequencyInput:on('inputChange', function(value)
        if string.match(value, "^%d%d%.%d%d$") == nil then
            GAME.Notification(i18n("radio_admin_invalid_frequency"))
            frequencyInput:SetValue(selectedFrequency)
            return
        end

        selectedFrequency = value
    end)

    addFrequencyMenu:AddButton(i18n("allowed_companies")):SetIcon('building-2'):on('buttonPress', function()
        openSocietyPickerMenu(selectedSocietiesId, addFrequencyMenu)
    end)

    addFrequencyMenu:SetActionButton({ label = i18n("validate"), icon = 'save' }):on('buttonPress', function()
        if not selectedLabel or not selectedFrequency or not next(selectedSocietiesId) then
            GAME.Notification(i18n("not_valid_all_fields"))
            return
        end

        m:TriggerServerCallback('addReservedFrequency', function(err)
            if err then
                GAME.Notification(i18n("radio_admin_add_error"))
                return
            end

            GAME.Notification(i18n("radio_admin_added"))
            addFrequencyMenu:Show(false, true)

            selectedLabel = nil
            selectedFrequency = nil
            table.wipe(selectedSocietiesId)
        end, selectedLabel, selectedFrequency, selectedSocietiesId)
    end)

    addFrequencyMenu:Refresh()
end

local function loadEditFrequencyMenu(frequency, data)
    editFrequencyMenu:Reset()

    local labelInput = editFrequencyMenu:AddInput(i18n("label"), data.label, i18n("radio_admin_label_placeholder")):SetIcon('tag'):SetMaxLength(50):SetMinLength(4)
    labelInput:on('inputChange', function(value)
        data.label = value
    end)

    local frequencyInput = editFrequencyMenu:AddInput(i18n("frequency"), frequency, '10.05'):SetIcon('radio')
    frequencyInput:on('inputChange', function(value)
        if string.match(value, "^%d%d%.%d%d$") == nil then
            GAME.Notification(i18n("radio_admin_invalid_frequency"))
            frequencyInput:SetValue(frequency)
            return
        end

        frequency = value
    end)

    editFrequencyMenu:AddButton(i18n("allowed_companies")):SetIcon('building-2'):on('buttonPress', function()
        openSocietyPickerMenu(data.restrictList, editFrequencyMenu)
    end)

    editFrequencyMenu:AddButton(i18n("validate")):on('buttonPress', function()
        if not next(data.restrictList) then
            GAME.Notification(i18n("not_valid_all_fields"))
            return
        end

        m:TriggerServerCallback('addReservedFrequency', function(err)
            if err then
                GAME.Notification(i18n("radio_admin_edit_error"))
                return
            end

            GAME.Notification(i18n("radio_admin_edited"))
            editFrequencyMenu:Show(false, true)
        end, data.label, frequency, data.restrictList, true, data.id)
    end):SetIcon('save')

    editFrequencyMenu:AddButton(i18nU("delete")):on('buttonPress', function()
        m:TriggerServerCallback('removeReservedFrequency', function(err)
            if err then
                GAME.Notification(i18n("radio_admin_delete_error"))
                return
            end

            GAME.Notification(i18n("radio_admin_deleted"))
            editFrequencyMenu:Show(false, true)
        end, frequency, data.id)
    end):SetIcon('triangle-alert')
end

local function loadEditFrequenciesMenu()
    editFrequenciesMenu:Reset()

    for frequency, data in pairs(m.allRadioPrivateFrequencies) do
        local frequencyBtn = editFrequenciesMenu:AddButton(frequency):SetIcon('radio')
        frequencyBtn:SetRightText(data.label)
        frequencyBtn:on('buttonPress', function()
            loadEditFrequencyMenu(frequency, data)
            editFrequenciesMenu:SwitchTo(editFrequencyMenu)
        end)
    end

    editFrequenciesMenu:Refresh()
end

local function initMenu()
    radioMenu = SEED.Classes.xMenu("radio_admin", i18n("radio_admin_menu_title"), i18n("radio_admin_menu_subtitle"), true, true)
    addFrequencyMenu = SEED.Classes.xMenu("radio_admin_add", i18n("radio_admin_add_frequency"), i18n("radio_admin_add_frequency"), true, true)
    editFrequenciesMenu = SEED.Classes.xMenu("radio_admin_edit", i18n("radio_admin_edit_frequencies"), i18n("radio_admin_edit_frequencies"), true, true)
    editFrequencyMenu = SEED.Classes.xMenu("radio_admin_edithis", i18n("radio_admin_edit_frequency"), i18n("radio_admin_edit_frequency"), true, true)

    radioMenu:AddSubmenu(addFrequencyMenu):SetIcon('plus')
    addFrequencyMenu:on('beforeOpening', function()
        loadAddFrequencyMenu()
    end)

    radioMenu:AddSubmenu(editFrequenciesMenu):SetIcon('square-pen')
    editFrequenciesMenu:on('beforeOpening', function()
        loadEditFrequenciesMenu()
    end)

    isInit = true
end

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n("radio_admin_management")):SetRightText("➤"):SetIcon('radio'):on("buttonPress", function()
        if not isInit then
            initMenu()
        end

        adminMod.adminServerManagementMenu:SwitchTo(radioMenu)
    end)
end)

m:OnNet('openRadioList', function(playersList)
    radioPlayersListMenu = radioPlayersListMenu or SEED.Classes.xMenu("radio_list", i18n("radio_admin_players"), i18n("radio_admin_players"), true, false)

    radioPlayersListMenu:Reset()

    if DEV and false then
        playersList = {
            { id = 1, name = 'john', playTime = -100 },
            { id = 1, name = 'john', playTime = 100 },
            { id = 1, name = 'john', playTime = 1000 },
            { id = 1, name = 'kohn', playTime = 100 },
            { id = 1, name = 'kohn', playTime = 100 },
            { id = 2, name = 'kohn', playTime = 100 },
            { id = -1, name = 'kohn', playTime = 100 },
        }
    end

    table.sort(playersList, function(a, b)
        if a.playTime == b.playTime then
            if a.name == nil then
                return false
            end

            if b.name == nil then
                return true
            end

            return a.name < b.name
        end

        if a.playTime == nil then
            return false
        end

        if b.playTime == nil then
            return true
        end

        return a.playTime < b.playTime
    end)

    for i = 1, #playersList do
        local player = playersList[i]

        local buttonText = ('%s (ID: %d)'):format(player.name, player.id)
        local button = radioPlayersListMenu:AddButton(buttonText):SetIcon('user')

        button:on('buttonPress', function()
            if adminMod.IsMe(player.id) then
                GAME.Notification(i18n("radio_admin_cannot_tp_self"))
                return
            end

            adminMod.TpToPlayer(player.id)
        end)
    end

    radioPlayersListMenu:Show(true)
end)
