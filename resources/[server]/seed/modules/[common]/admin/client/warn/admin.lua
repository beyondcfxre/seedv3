--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local adminMod = Modules.Get('admin')

local warnMenu = nil
local editWarnsMenu = nil
local editWarnMenu = nil
local editStagesMenu = nil
local editThisStageMenu = nil

local isInit = false
local isEdit = false

local stageTypes = {
    { id = 'ban', name = i18n("admin_warn_type_ban") },
    { id = 'kick', name = i18n("admin_warn_type_kick") },
    { id = 'alert', name = i18n("warning") }
}

local stageTypesNames = {}
for i = 1, #stageTypes do
    stageTypesNames[i] = stageTypes[i].name
end

local defaultWarn = {}
local stageIndex = 1

local function resetDefaultWarn()
    defaultWarn = {
        id = nil,
        label = '',
        expirationTime = 2,
        stages = {}
    }
end

local function loadEditThisStage()
    editThisStageMenu:Reset()

    local stage = defaultWarn.stages[stageIndex]

    local stageTypeIndex = Utils.Table.FindIndex(stageTypes, function(otherStageType)
        return otherStageType.id == stage.type
    end)

    editThisStageMenu:AddList(i18nU("type"), stageTypesNames, i18n("admin_choose_type"), stageTypeIndex):SetIcon('list'):on('listChange', function(listIndex)
        stage.type = stageTypes[listIndex].id
    end)

    local durationInput = editThisStageMenu:AddInput(i18n("duration"), tostring(stage.duration), i18n("in_hours"), i18n("admin_choose_duration_hours")):SetIcon('clock')
    durationInput:on('inputChange', function(value)
        local duration = tonumber(value)
        duration = duration and math.floor(duration) or nil

        if not duration or duration < 1 then
            GAME.Notification(m.Errors[0x2])
            durationInput:SetValue(tostring(stage.duration))
            return
        end

        stage.duration = duration
    end)

    editThisStageMenu:AddButton(i18nU("delete")):SetIcon('trash-2'):on('buttonPress', function()
        table.remove(defaultWarn.stages, stageIndex)
        editThisStageMenu:Show(false)
    end)

    editThisStageMenu:AddButton(i18n("validate")):SetIcon('check'):on('buttonPress', function()
        editThisStageMenu:Show(false)
    end)

    editThisStageMenu:Refresh()
end

local function loadEditStages()
    editStagesMenu:Reset()

    for i = 1, #defaultWarn.stages do
        local stage = defaultWarn.stages[i]

        local stageTypeIndex = Utils.Table.FindIndex(stageTypes, function(otherStageType)
            return otherStageType.id == stage.type
        end)

        local stageBtn = editStagesMenu:AddButton(('#%i %s'):format(i, stageTypes[stageTypeIndex].name)):SetIcon('layers')
        stageBtn:SetRightText(i18n("admin_hours_count_short", stage.duration))
        stageBtn:on('buttonPress', function()
            stageIndex = i
            editStagesMenu:SwitchTo(editThisStageMenu)
        end)
    end

    editStagesMenu:AddButton(i18n("add")):SetIcon('plus'):on('buttonPress', function()
        local stage = { type = 'ban', duration = 2 }
        stageIndex = #defaultWarn.stages + 1
        defaultWarn.stages[stageIndex] = stage
        editStagesMenu:SwitchTo(editThisStageMenu)
    end)

    editStagesMenu:SetActionButton({ label = i18n("validate") }):on('buttonPress', function()
        editStagesMenu:Show(false)
    end)

    editStagesMenu:Refresh()
end

local function loadEditWarnMenu()
    editWarnMenu:Reset()

    local labelInput = editWarnMenu:AddInput(i18n("layouts.words.name"), defaultWarn.label, i18n("admin_sanction_name")):SetIcon('type'):SetMaxLength(32):SetMinLength(1)
    labelInput:on('inputChange', function(value)
        defaultWarn.label = value
    end)

    local expirationInput = editWarnMenu:AddInput(i18nU("expiration"), tostring(defaultWarn.expirationTime), i18n("in_hours"), i18n("admin_choose_duration_hours")):SetIcon('hourglass')
    expirationInput:on('inputChange', function(value)
        local expirationTime = tonumber(value)
        expirationTime = expirationTime and math.floor(expirationTime) or nil

        if not expirationTime or expirationTime < 1 then
            GAME.Notification(m.Errors[0x2])
            expirationInput:SetValue(tostring(defaultWarn.expirationTime))
            return
        end

        defaultWarn.expirationTime = expirationTime
    end)

    local stagesBtn = editWarnMenu:AddButton(i18n("stages")):SetIcon('layers')
    stagesBtn:SetRightText(#defaultWarn.stages)
    stagesBtn:on('buttonPress', function()
        editWarnMenu:SwitchTo(editStagesMenu)
    end)

    if isEdit then
        editWarnMenu:SetActionButton(nil)

        editWarnMenu:AddButton(i18n("validate")):on('buttonPress', function()
            m:TriggerServerCallback('editWarn', function(err)
                if err then
                    GAME.Notification(i18n("admin_sanction_edit_error"))
                    return
                end

                GAME.Notification(i18n("admin_sanction_edited"))
                editWarnMenu:Show(false, true)
            end, defaultWarn)
        end):SetIcon('save')

        editWarnMenu:AddButton(i18nU("delete")):on('buttonPress', function()
            m:TriggerServerCallback('removeWarn', function(err)
                if err then
                    GAME.Notification(i18n("admin_sanction_delete_error"))
                    return
                end

                GAME.Notification(i18n("admin_sanction_deleted"))
                editWarnMenu:Show(false, true)
            end, defaultWarn.id)
        end):SetIcon('triangle-alert')
    else
        editWarnMenu:SetActionButton({ label = i18n("validate"), icon = 'save' }):on('buttonPress', function()
            if not m.IsValidWarn(defaultWarn) then
                GAME.Notification(i18n("not_valid_all_fields"))
                return
            end

            m:TriggerServerCallback('addWarn', function(err)
                if err then
                    GAME.Notification(i18n("admin_sanction_add_error"))
                    return
                end

                GAME.Notification(i18n("admin_sanction_added"))
                editWarnMenu:Show(false, true)
                resetDefaultWarn()
            end, defaultWarn)
        end)
    end

    editWarnMenu:Refresh()
end

local function loadEditWarnsMenu()
    editWarnsMenu:Reset()

    local warnsIdList = {}

    for warnId, warn in pairs(m.warns) do
        warnsIdList[#warnsIdList + 1] = warnId
    end

    table.sort(warnsIdList)

    for i = 1, #warnsIdList do
        local warnId = warnsIdList[i]
        local warn = m.warns[warnId]

        editWarnsMenu:AddButton(i18n("admin_sanction_number", i)):SetIcon('gavel'):SetRightText(warn.label):on('buttonPress', function()
            defaultWarn = warn
            editWarnsMenu:SwitchTo(editWarnMenu)
        end)
    end

    editWarnsMenu:Refresh()
end

local function initMenu()
    warnMenu = SEED.Classes.xMenu("warn_admin", i18n("admin_sanction_config"), i18n("admin_sanctions_configuration"), true, false)
    editWarnsMenu = SEED.Classes.xMenu("warn_admin_edit", i18n("admin_sanction_management"), i18n("admin_add_or_edit_sanction"), true, false)
    editWarnMenu = SEED.Classes.xMenu("warn_admin_edithis", i18n("admin_edit_sanction"), i18n("admin_edit_sanction"), true, false)
    editStagesMenu = SEED.Classes.xMenu("warn_admin_editstages", i18n("admin_edit_sanction"), i18n("admin_edit_sanction"), true, false)
    editThisStageMenu = SEED.Classes.xMenu("warn_admin_editthisstage", i18n("admin_edit_sanction"), i18n("admin_edit_sanction"), true, false)

    warnMenu:AddButton(i18n("admin_add_sanction")):SetIcon('plus'):on('buttonPress', function()
        resetDefaultWarn()
        isEdit = false
        warnMenu:SwitchTo(editWarnMenu)
    end)

    warnMenu:AddButton(i18n("admin_edit_a_sanction")):SetIcon('square-pen'):on('buttonPress', function()
        isEdit = true
        warnMenu:SwitchTo(editWarnsMenu)
    end)

    editWarnsMenu:on('beforeOpening', function()
        loadEditWarnsMenu()
    end)

    editWarnMenu:on('beforeOpening', function()
        loadEditWarnMenu()
    end)

    editStagesMenu:on('beforeOpening', function()
        loadEditStages()
    end)

    editThisStageMenu:on('beforeOpening', function()
        loadEditThisStage()
    end)

    resetDefaultWarn()
    isInit = true
end

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n("admin_sanction_management")):SetRightText("➤"):SetIcon('triangle-alert'):on('buttonPress', function()
        if not isInit then
            initMenu()
        end

        adminMod.adminServerManagementMenu:SwitchTo(warnMenu)
    end)
end)