--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local CFG = m:CFG()

local societyMod = Modules.Get('society')
local targetMod = Modules.Get('target')
local billing = Modules.Get('billing-gta5')

local eco = Modules.Get('economy')

local clothesShops = Modules.Get('clothes-shops-gta5')

local billboardsModule = Modules.Get('billboards-gta5')

local worldEditorMod = Modules.Get('world-editor')

local SchemaManager = m.SchemaManager

local playerJobs = {}
local basicSchema = nil

local defaultZoneInfos = {
    ['Stock'] = { helpPrompt = { textLabel = 'open_stock' } }
}

if clothesShops then
    defaultZoneInfos['Cloakroom'] = { helpPrompt = { textLabel = 'open_cloakroom' } }
end

local clipboardObject = nil

function m.PlayClipboardAnim()
    if clipboardObject then
        return false
    end

    local dict = "missheistdockssetup1clipboard@base"

    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(CPlayer().Ped, dict, "base", 2.0, 2.0, -1, 51, 0.0, false, false, false)
    freeAnimDict()

    local object = GAME.SpawnObject(`prop_notepad_01`, CPlayer().Coords, false, true, true)
    AttachEntityToEntity(object, CPlayer().Ped, GetPedBoneIndex(CPlayer().Ped, 0x49D9), 0.1, 0.02, 0.05, 10.0, 0.0, 0.0, false, false, false, false, rageE.EulerRotOrder.XZY, true)

    clipboardObject = object
    return true
end

function m.StopClipboardAnim()
    if clipboardObject then
        GAME.DeleteEntity(clipboardObject)
        clipboardObject = nil
    end

    ClearPedTasks(CPlayer().Ped)
end

function m.CreateBuilderZone(coords, opts)
    local marker = nil
    if opts.markerType and opts.markerType ~= -1 then
        marker = {
            type = opts.markerType,
            scale = opts.markerScale or CFG.MarkerInfo.scale,
            colour = CFG.MarkerInfo.colour
        }
    end

    local scale = marker and marker.scale.x or (opts.zoneScale or CFG.MarkerInfo.scale.x)

    local zoneOptions = {
        marker = marker,
        helpText = not opts.helpPrompt and opts.helpText and i18n(opts.helpText) or nil
    }

    local helpPrompt = opts.helpPrompt

    if helpPrompt then
        zoneOptions.mode = 'prompt'
        zoneOptions.promptControl = helpPrompt.control
        zoneOptions.hintDistance = helpPrompt.hintMinDistance
        zoneOptions.promptOffset = helpPrompt.coords and helpPrompt.coords - coords or nil
    end

    local zone = targetMod.Circle({ coords = coords, radius = scale }, zoneOptions)

    if opts.markerOnlyInVehicle then
        zone:ShowWhen(function()
            return CPlayer().InVehicle
        end)
    end

    if opts.onUse then
        zone:OnControl('context_primary', 'released', opts.onUse)
    end

    if not helpPrompt then
        return zone
    end

    local prompt = zone:AddOption(helpPrompt.textLabel and i18n(helpPrompt.textLabel) or helpPrompt.text)

    return zone, prompt
end

function m.InitJob(job)
    local schema = nil

    job.extra = job.extra or {}

    if job.extra.SchemaName then
        schema = SchemaManager:Get(job.extra.SchemaName)
        job.schema = schema
    end

    if schema then
        schema:ActivateJob(job)
    end
end

function m.DestroyJob(job)
    if job.extra and job.extra.SchemaName then
        local schema = SchemaManager:Get(job.extra.SchemaName)
        if schema then
            schema:DeactivateJob(job)
        end
    end
end

worldEditorMod.OnWorldNet(m, 'updateJobBlip', function(societyId, values)
    local node = m.GetWorldJobBySocietyId(societyId)
    if node then
        node:UpdateBlipValues(values)
    end
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    local GM_DATA = CPlayer.Get('GM')
    local societies = GM_DATA.character.societies

    for i = 1, #societies do
        local charSociety = societies[i]

        if string.find(charSociety.type, 'job') then
            playerJobs[#playerJobs + 1] = charSociety
            m.InitJob(charSociety)
        end
    end

    basicSchema = SchemaManager:Get('basic')
    SchemaManager:emit('init')

    if CFG.Announcements then
        local announcementsThreadActive = false
        local awaitingAnnouncements <const> = {}

        local function ensureAnnouncementsThread()
            if announcementsThreadActive then
                return
            end

            announcementsThreadActive = true

            m:Thread(function()
                while #awaitingAnnouncements > 0 do
                    local announcement = table.remove(awaitingAnnouncements, 1)
                    GAME.AdvancedNotification(('~h~~r~%s~s~'):format(announcement.title), ('~h~%s~s~'):format(i18n('jobsbuilder_society_announcement')), announcement.message, announcement.imageUrl or 'CHAR_BLANK_ENTRY', 7, nil, nil, nil, false, 15000)
                    Wait(2000)
                end

                announcementsThreadActive = false
            end)
        end

        m:OnNet('receiveAnnouncement', function(title, message, imageUrl)
            awaitingAnnouncements[#awaitingAnnouncements + 1] = {
                title = SEED.SanitizeUiString(title),
                message = SEED.SanitizeUiString(message),
                imageUrl = imageUrl
            }

            ensureAnnouncementsThread()
        end)
    end
end)

local function rebuildWorldJob(societyId)
    local node = m.GetWorldJobBySocietyId(societyId)
    if not node then
        return
    end

    worldEditorMod.RebuildNodes(node.nodeType, function(data)
        return data.societyId == societyId
    end)
end

local function rebuildWorldJobs()
    for nodeType in pairs(m.SchemaManager:GetAll()) do
        worldEditorMod.RebuildNodes(nodeType)
    end
end

SEED.On('playerSpawned', function(_, firstSpawn)
    if firstSpawn then
        rebuildWorldJobs()
    end
end)

SEED.On('gm:data:updated', function(target, data)
    if target == 'character' then
        rebuildWorldJobs()
    elseif target == 'society:added' then
        rebuildWorldJob(data.id)

        if not string.find(data.type, 'job') then
            return
        end

        playerJobs[#playerJobs + 1] = data
        m.InitJob(data)
    elseif target == 'society:removed' then
        rebuildWorldJob(data)

        for i = 1, #playerJobs do
            local playerJob = playerJobs[i]
            if playerJob.id == data then
                table.remove(playerJobs, i)
                m.DestroyJob(playerJob)
                break
            end
        end
    end
end)

local function getCurrentJobs()
    return playerJobs
end

local function getCurrentJob(jobId)
    for i = 1, #playerJobs do
        local playerJob = playerJobs[i]
        if playerJob.id == jobId then
            return playerJob
        end
    end

    return nil
end

m:OnNet('jobSchemaChanged', function(societyId, schemaName)
    local job = getCurrentJob(societyId)
    if not job then
        return
    end

    m.DestroyJob(job)
    job.extra.SchemaName = schemaName
    m.InitJob(job)
end)

function m.GetJobClosestTypedGradeUnder(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return 'default'
    end

    if grade.type then
        return grade.type
    end

    local closestGrade, closestDistance = nil, -1
    local grades = job.grades

    for i = 1, #grades do
        local otherGrade = grades[i]

        if otherGrade.type and otherGrade.position < grade.position then
            local distance = grade.position - otherGrade.position

            if closestDistance == -1 or closestDistance > distance then
                closestGrade, closestDistance = otherGrade, distance
            end
        end
    end

    return closestGrade and closestGrade.type or 'default'
end

function m.HasPermission(job, permission, permissionGroupId)
    if not job or not job.gradeId or not permission then
        return false
    end

    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    if grade.type == 'boss' then
        return true
    end

    local currentPermission = grade.permissions
    if permissionGroupId then
        local group = grade.permissionsGroups and grade.permissionsGroups[permissionGroupId]
        if not group then
            return false
        end

        currentPermission = group
    end

    return (currentPermission & permission) ~= 0
end

function m.MakeJobWardrobeCloakroomMenu(brand)
    return function(job, zone, zoneId)
        zone:PauseHelp()

        local mode = job.guest and 'outfits' or 'full'

        clothesShops.OpenJobWardrobe({ id = job.id, name = job.name }, mode, function()
            zone:ResumeHelp()
        end, brand)
    end
end

local function hasJobManagePermission(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    local perm = E.SGPermissions.MANAGE_GRADES | E.SGPermissions.MANAGE_MEMBERS | E.SGPermissions.MANAGE_TREASURY
    return (grade.permissions & perm) ~= 0
end

local function hasJobManageBillboardsPermission(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    local perm = E.SGPermissions.MANAGE_BILLBOARDS
    return (grade.permissions & perm) ~= 0
end

local function hasJobManageTreasuryPermission(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    local perm = E.SGPermissions.MANAGE_TREASURY
    return (grade.permissions & perm) ~= 0
end

local function isJobBoss(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    return grade.type == 'boss'
end


function m.CallSchemaDefinition(id, job, ...)
    if job.schema and job.schema:IsDef(id) then
        job.schema:CallDef(id, job, ...)
    else
        basicSchema:CallDef(id, job, ...)
    end
end

local jobSelected = nil
local jobsMenu = nil

function m.OpenJobsMenu()
    local jobs = getCurrentJobs()
    if #jobs < 1 then
        GAME.Notification(i18n('no_job'))
        return
    end

    if not jobsMenu then
        jobsMenu = jobsMenu or SEED.Classes.xMenu('job_actions_menu', i18nU('actions_menu'), i18n('available_actions'))
    end

    jobsMenu:Reset()

    local jobIdx = nil
    if not jobSelected then
        jobSelected = jobs[1]
        jobIdx = 1
    else
        local foundIdx = -1
        for i = 1, #jobs do
            if jobs[i].id == jobSelected.id then
                foundIdx = i
                break
            end
        end

        if foundIdx ~= -1 then
            jobIdx = foundIdx
            jobSelected = jobs[foundIdx]
        else
            jobSelected = jobs[1]
            jobIdx = 1
        end
    end

    local jobList = {}

    for i = 1, #jobs do
        jobList[i] = jobs[i].name
    end

    local function menuGeneration()
        local _, grade = CPlayer.GetCharacterSocietyGrade(jobSelected, jobSelected.gradeId)
        local jobSelectionList = jobsMenu:AddList('', jobList, ('%s: %s'):format(i18nU('grade'), grade.label), jobIdx):SetIcon('briefcase')

        jobSelectionList:on('listChange', function(listIndex)
            jobSelected = jobs[listIndex]

            jobIdx = listIndex

            jobsMenu:Reset(true)
            menuGeneration()
            jobsMenu:Refresh()
        end)

        if hasJobManagePermission(jobSelected) then
            jobsMenu:AddButton(i18n('management_actions')):SetRightText('➤'):SetIcon('crown'):on('buttonPress', function()
                societyMod.OpenSocietyManagementUi(jobSelected, jobsMenu)
            end)
        end

        local openSocietyBtn = jobsMenu:AddCheckbox(i18n('open_society'), not not jobSelected.isOpened):SetIcon('store')
        openSocietyBtn:on('checkboxChange', function(checked)
            m:TriggerServerCallback('toggleOpenSociety', function(err, isOpened, data)
                openSocietyBtn:SetChecked(isOpened)

                if err then
                    if err == 0x1 then
                        local remainingTimeSecs = math.ceil(data / 1000)
                        GAME.Notification(i18n('wait_before_opening_society', remainingTimeSecs))
                    end

                    return
                end

                GAME.Notification(i18n('society_is_now', isOpened and ('~g~' .. i18nU('layouts.words.open')) or ('~r~' .. i18nU('closed_f'))))
            end, jobSelected.id)
        end)

        local inServiceBtn = jobsMenu:AddCheckbox(i18n('in_duty'), not not jobSelected.inService):SetIcon('badge-check')
        inServiceBtn:on('checkboxChange', function(checked)
            m:EmitServerCb('toggleInService', function(err)
                if err then
                    inServiceBtn:SetChecked(not checked)
                end
            end, jobSelected.id)
        end)

        if CFG.Announcements then
            if CFG.AnnouncementsNoPermissionNeeded or hasJobManagePermission(jobSelected) then
                local newsInput = jobsMenu:AddInput(i18n('news')):SetIcon('newspaper'):SetMaxLength(CFG.AnnouncementsMaxChars):SetMinLength(1)
                newsInput:on('inputChange', function(value)
                    m:TriggerServerCallback('sendAnnouncement', function(err, data)
                        if err then
                            if err == 0x1 then
                                GAME.Notification(i18n('generic_error'))
                            elseif err == 0x2 then
                                local remainingTimeSecs = math.ceil(data / 1000)
                                GAME.Notification(i18n('wait_before_sending_announcement', remainingTimeSecs))
                            end
                        end
                    end, jobSelected.id, value)
                end)
            end
        end

        if not MATCH_PROJECT('rp:ninja') and hasJobManageBillboardsPermission(jobSelected) then
            jobsMenu:AddButton(i18n('jobsbuilder_manage_billboards')):SetIcon('megaphone'):on('buttonPress', function()
                jobsMenu:Show(false)
                billboardsModule:Emit("openReservations", jobSelected)
            end)
        end

        m.CallSchemaDefinition('OpenJobActionsMenu', jobSelected, jobsMenu)
    end

    menuGeneration()
    jobsMenu:Show(not jobsMenu:IsVisible(true), false)
end

GAME.RegisterControl('job_menu', i18n('societies_menu'), 'f6'):on('pressed', m.OpenJobsMenu)

local FINE_CATEGORY_LABEL_KEYS <const> = {
    [0] = "ticket",
    [1] = "minor_offense",
    [2] = "major_offense",
    [3] = "crime",
    [4] = "federal_crime",
    [5] = "judicial_fines",
}

function m.OpenFineEditor(targetPlayer, job)
    if not CPlayer().OnFoot then
        GAME.Notification(i18n("needs_to_be_on_foot"))
        return
    end

    local targetPlayerServerId = GetPlayerServerId(targetPlayer)
    if targetPlayerServerId <= 0 then
        return
    end

    m:EmitServerCb("getPenalCodeFines", function(presets)
        if not presets then
            return
        end

        for i = 1, #presets do
            local preset = presets[i]
            preset.categoryLabel = i18n(FINE_CATEGORY_LABEL_KEYS[preset.categoryId])
            preset.amount = eco.SA(preset.amount, eco.AT.MIXED)
        end

        m:EmitServerCb("getFineTargetName", function(recipientName)
            if not recipientName then
                GAME.Notification(i18n("generic_error"))
                return
            end

            billing.OpenFineEditor(job.id, presets, recipientName, function(entries)
                m:EmitServer("sendFine", job.id, targetPlayerServerId, entries)
            end)
        end, job.id, targetPlayerServerId)
    end, job.id)
end

m:OnNet('jobVehicleSpawned', function(vehicleNet)
    GAME.Notification(i18n('vehicle_now_out'))
end)

m:OnNet('societyOpenStateChanged', function(authorFullName, isOpened)
    local notifText = i18n(isOpened and "jobsbuilder_society_opened_by" or "jobsbuilder_society_closed_by", authorFullName)
    GAME.Notification(notifText)
end)

local pickJobMenu = nil
function m.PickJob(cb, schema)
    local jobs = nil

    if schema then
        local jobsActive = schema:GetJobsActive()
        jobs = {}

        for job in pairs(jobsActive) do
            jobs[#jobs + 1] = job
        end
    else
        jobs = getCurrentJobs()
    end

    local firstJob = jobs[1]
    if not firstJob then
        cb(nil)
        return
    end

    if #jobs <= 1 then
        cb(firstJob)
        return
    end

    if not pickJobMenu then
        pickJobMenu = SEED.Classes.xMenu('choose_society_menu', i18nU('societies'), i18n('select_society'), false, true)
    end

    pickJobMenu:Reset()

    for i = 1, #jobs do
        local job = jobs[i]

        pickJobMenu:AddButton(job.name):SetIcon('briefcase'):on('buttonPress', function()
            pickJobMenu:Show(false)
            cb(job)
        end)
    end

    pickJobMenu:Show(true)
end

function m.IsBossInJob(job)
    local isBoss = false
    local playerGradeId = job.gradeId
    local jobGrades = job.grades

    for i = 1, #jobGrades do
        local grade = jobGrades[i]
        if grade.id == playerGradeId then
            if grade.type == 'boss' then
                isBoss = true
            end

            break
        end
    end

    return isBoss
end

m.GetCurrentJobs = getCurrentJobs
m.GetCurrentJob = getCurrentJob
m.HasJobManageTreasuryPermission = hasJobManageTreasuryPermission
m.IsJobBoss = isJobBoss
