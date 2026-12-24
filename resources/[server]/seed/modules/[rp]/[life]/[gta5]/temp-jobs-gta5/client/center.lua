--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local npcs = Modules.Get('npcs')

local worldEditorMod = Modules.Get('world-editor')

local phone = Modules.Get('phone-gta5')

local ui = Modules.Get('ui')

local isJobCenterOpen = false

local function buildTempJobsPayload()
    local tempJobs = {}

    for key, job in pairs(m.GetTempJobs()) do
        tempJobs[#tempJobs + 1] = {
            key = key,
            label = job.label,
            description = job.description
        }
    end

    return tempJobs
end

local function mapSocietiesForVueUi(rawSocieties)
    local societies = {}

    for i = 1, #rawSocieties do
        local society = rawSocieties[i]
        societies[#societies + 1] = {
            id = society.id,
            name = society.name,
            settings = society.settings,
            sended = society.awaitingRecruitment == true,
            interim = society.interim == true,
            member = society.member == true
        }
    end

    return societies
end

local function sendJobCenterInterfaceData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'jobCenter_setInterfaceData',
        interfaceId = 'jobCenter',
        data = data
    })
end

local function setJobCenterDisplay(visible)
    if not ui.vueUi then
        return
    end

    if visible then
        m:EmitServerCb('getJobsAndPhoneNumber', function(societies, phoneNumber, firstName, lastName)
            if not ui.vueUi then
                return
            end

            local formattedPhone = phoneNumber and phone and phone.FormatNumber(phoneNumber) or nil

            ui.vueUi:Focus(true, false)

            DisplayRadar(false)
            ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

            sendJobCenterInterfaceData({
                visible = true,
                tempJobs = buildTempJobsPayload(),
                jobs = mapSocietiesForVueUi(societies),
                phoneNumber = formattedPhone,
                firstName = firstName,
                lastName = lastName
            })

            isJobCenterOpen = true

            m:Thread(function()
                while isJobCenterOpen do
                    DisableAllControlActions(0)
                    DisableAllControlActions(1)
                    DisableAllControlActions(2)
                    GAME.DisableAllAddonControlActions()
                    EnableControlAction(0, 249 , true)
                    Wait(0)
                end
            end)
        end)

        return
    end

    isJobCenterOpen = false

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    ui.vueUi:Unfocus()

    sendJobCenterInterfaceData({
        visible = false
    })
end

local function openUI()
    setJobCenterDisplay(true)
end

local function closeUI()
    setJobCenterDisplay(false)
end

m.UiReceivers = m.UiReceivers or {}

m.UiReceivers['jobCenter_hideUI'] = function(_, cb)
    closeUI()
    cb({ success = true })
end

m.UiReceivers['jobCenter_selectTempJob'] = function(data, cb)
    local tempJob = m.GetTempJob(data.key)
    if not tempJob then
        cb({ success = false, error = i18nU('generic_error') })
        return
    end

    SetNewWaypoint(tempJob.dutyPed.coords.x, tempJob.dutyPed.coords.y)
    GAME.Notification(i18n('go_to_gps_to_work'))
    cb({ success = true })
end

local CV_FIELD_ERRORS <const> = {
    firstName = 'Prénom invalide (2 à 32 caractères)',
    lastName = 'Nom invalide (2 à 32 caractères)',
    phoneNumber = 'Numéro de téléphone invalide (32 caractères maximum)',
    subject = 'Objet invalide (3 à 32 caractères)',
    motivationLetter = 'Lettre de motivation invalide (50 à 1048 caractères)',
}

local function getCvErrorResponse(err, invalidFields)
    local errors = m.CV_ERRORS

    if err == errors.INVALID_FIELDS then
        local fieldErrors = {}
        for i = 1, #(invalidFields or {}) do
            local field = invalidFields[i]
            fieldErrors[field] = CV_FIELD_ERRORS[field]
        end

        return { success = false, fieldErrors = fieldErrors }
    elseif err == errors.PHONE_MISMATCH then
        return { success = false, fieldErrors = { phoneNumber = "Ce n'est pas le numéro de votre téléphone équipé" } }
    elseif err == errors.NO_PHONE then
        return { success = false, error = 'Équipez un téléphone pour postuler' }
    elseif err == errors.ALREADY_APPLIED then
        return { success = false, error = 'Vous avez déjà postulé dans cette entreprise' }
    elseif err == errors.NOT_RECRUITING then
        return { success = false, error = 'Cette entreprise ne recrute plus' }
    end

    return { success = false, error = ('%s, réessayez'):format(i18nU('generic_error')) }
end

local INTERIM_ERRORS <const> = {
    [m.CV_ERRORS.NOT_INTERIM] = "Cette entreprise n'accepte plus l'intérim",
    [m.CV_ERRORS.ALREADY_MEMBER] = 'Vous faites déjà partie de cette entreprise',
    [m.CV_ERRORS.ALREADY_IN_JOB] = 'Vous avez déjà un emploi : quittez-le avant de rejoindre une autre entreprise',
    [m.CV_ERRORS.SOCIETY_FULL] = 'Cette entreprise est complète'
}

m.UiReceivers['jobCenter_joinInterim'] = function(data, cb)
    m:EmitServerCb('joinInterim', function(err)
        if err then
            cb({ success = false, error = INTERIM_ERRORS[err] or ('%s, réessayez'):format(i18nU('generic_error')) })
            return
        end

        cb({ success = true })
    end, data.jobId)
end

m.UiReceivers['jobCenter_postCv'] = function(data, cb)
    m:EmitServerCb('postCv', function(err, invalidFields)
        if err then
            cb(getCvErrorResponse(err, invalidFields))
            return
        end

        GAME.Notification('Votre candidature a bien été envoyée')
        cb({ success = true })
    end, data.jobId, data.firstName, data.lastName, data.phoneNumber, data.motivationLetter, data.subject)
end

m.UiReceivers['jobCenter_cancelCv'] = function(data, cb)
    m:EmitServer('cancelCv', data.jobId)
    cb({ success = true })
end

ui:On('ready', function()
    if not ui.vueUi then
        return
    end

    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

local centerBlip = nil
local centerNpc = nil

local function spawnCenter()
    if centerBlip then
        centerBlip:Remove()
        centerBlip = nil
    end

    if centerNpc then
        centerNpc:Destroy()
        centerNpc = nil
    end

    local centerCFG = CFG.Center
    if not centerCFG then
        return
    end

    if not centerCFG then
        return
    end

    local blip = GAME.RegisterBlip(centerCFG.ped.coords.xyz)

    blip:SetSprite(centerCFG.blip.sprite)
    blip:SetScale(GlobalCFG.DefaultBlip.Scale * 1.2)
    blip:SetName(centerCFG.blip.name)
    if centerCFG.blip.colour ~= nil then blip:SetColour(centerCFG.blip.colour) end
    blip:Init()

    centerBlip = blip

    local npc = npcs.CreateLocalNpc(centerCFG.ped.model, centerCFG.ped.coords.xyz, centerCFG.ped.coords.w, centerCFG.ped.name, function()
        openUI()
    end)

    npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, centerCFG.ped.scenario)
    end)

    centerNpc = npc
end

m:On('settingsInit', spawnCenter)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Center') then
        spawnCenter()
    end
end)
