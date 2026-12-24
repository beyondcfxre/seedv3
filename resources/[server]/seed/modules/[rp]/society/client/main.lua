--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('society')

local ui = Modules.Get("ui")

local MANAGEMENT_UI_ANIM <const> = { dict = 'amb@code_human_in_bus_passenger_idles@female@tablet@base', anim = 'base' }

m:OnNet('askForRecruitment', function(societyName)
    if IS_RDR3 then
        GAME.Notification(('Voulez-vous rejoindre la société %s ?'):format(societyName))

        local acceptPrompt = SEED.Classes.Prompt('standard', 'Rejoindre ' .. societyName, `INPUT_FRONTEND_RS`)
        local denyPrompt = SEED.Classes.Prompt('standard', 'Refuser', `INPUT_AIM_IN_AIR`)

        local function deletePrompts()
            acceptPrompt:Delete()
            denyPrompt:Delete()
        end

        acceptPrompt:on('completed', function()
            deletePrompts()
            m:EmitServer('acceptRecruitment')
        end)

        denyPrompt:on('completed', function()
            deletePrompts()
            m:EmitServer('denyRecruitment')
        end)
    elseif IS_GTA5 then
        GAME.ChoiceNotification(i18nU('societies'), i18n('recruitment_invitation'), i18n('do_you_want_to_join_society', societyName), nil, nil, function()
            m:EmitServer('acceptRecruitment')
        end, function(timedOut)
            m:EmitServer('denyRecruitment')
        end)
    end
end)

m:OnNet('cacheSocietyMember', function(societyId, characterId, firstname, lastname, gradeId)
    m.CacheSocietyMember(societyId, characterId, firstname, lastname, gradeId)
end)

m:OnNet('memberRemoved', function(societyId, characterId)
    m.OnMemberRemoved(societyId, characterId)
end)

m:OnNet('servicesTimesUpdated', function(societyId)
    m.OnServicesTimesUpdated(societyId)
end)

SEED.On('gm:data:updated', function(target, data)
    if target == 'society:added' or target == 'society:member:gradeUpdated' or target == 'society:removed' then
        m.RefreshSocietiesMenu()
    end

    if target == "society:removed" then
        m.OnSocietyRemoved(data)
    end
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end
    m.RefreshSocietiesMenu()
    m.StartServiceZone()
end)

SEED.On('gm:data:updated', function(target, data)
    if not m.IsManagementUiOpen() then return end

    if target == "society:grade:positionUpdated" or target == "society:gradesPositionUpdated"
        or target == "society:grade:inserted" or target == "society:grade:deleted"
        or target == "society:grade:renamed" or target == "society:grade:salaryUpdated"
        or target == "society:grade:permissionsUpdated" or target == "society:grade:serviceZoneUpdated" then
        ui.vueUi:SendMessage({ action = "enterprise_setGrades", grades = m.GetSocietyGrades() })
    elseif target == "society:member:gradeUpdated" then
        ui.vueUi:SendMessage({ action = "enterprise_setEmployee", characterId = data.characterId, patch = { gradeId = data.gradeId } })
    elseif target == "society:member:prefixUpdated" then
        ui.vueUi:SendMessage({ action = "enterprise_setEmployee", characterId = data.characterId, patch = { prefix = data.prefix } })
    elseif target == "society:turnoverDeclared" then
        m.OnTurnoverDeclared(data.societyId, data.declaration)
    elseif target == 'society:isOpened' then
        m.OnSocietyOpenStateUpdated(data.societyId, data.isOpened)
    elseif target == "society:member:inServiceUpdated" then
        m.OnMemberInServiceUpdated(data.societyId, data.characterId, data.inService)
    elseif target == "society:settings" then
        m.OnSocietySettingsUpdated(data.societyId, data.settings)
    end
end)

m:On('societyManagementUiOpened', function()
    local freeAnimDict = GAME.RequestAnimDict(MANAGEMENT_UI_ANIM.dict)
    TaskPlayAnim(CPlayer().Ped, MANAGEMENT_UI_ANIM.dict, MANAGEMENT_UI_ANIM.anim, 8.0, -8.0, -1, 51)
    freeAnimDict()

    m:EmitServer('createAndAttachTablet')
end)

m:On('societyManagementUiClosed', function()
    StopAnimTask(CPlayer().Ped, MANAGEMENT_UI_ANIM.dict, MANAGEMENT_UI_ANIM.anim, 1.0)
    m:EmitServer('destroyTablet')
end)

m:OnStart(function()
    m.CreateSocietiesMenu()

    if IS_RDR3 then
        GAME.RegisterControlHandler(0, `INPUT_OPEN_JOURNAL`, false, m.OpenSocietiesMenu)
    elseif IS_GTA5 then
    end
end)
