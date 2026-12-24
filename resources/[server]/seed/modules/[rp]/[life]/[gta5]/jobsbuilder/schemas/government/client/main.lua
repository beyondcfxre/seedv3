--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('government')
local CFG = s:Get('cfg')

local targetSelection = Modules.Get("target-selection")

local warden = Modules.Get("warden")

local eco = Modules.Get('economy')

local target = Modules.Get('target')

local phone = Modules.Get('phone-gta5')

local lastJob
local docsCraftingMenu

local newPlayerNameData = {}

local documentData = {}
local documentTypeIndex = 1

local PHOTO_SIZE_X, PHOTO_SIZE_Y <const> = 450, 600
local duiPhotoObj

local fineMenu

local fineCategories = {
    { labelKey = 'judicial_fines', label = i18n('judicial_fines'), id = 5 }
}

function s.OpenCraftingTable(job)
    lastJob = job
    docsCraftingMenu:Show(true)
end

local function displayMenuAct(menuAct)
    local oldPlayerName = { firstname = newPlayerNameData.firstname, lastname = newPlayerNameData.lastname }

    menuAct:Reset()
    local firstnameInput = menuAct:AddInput(i18nU('firstname'), newPlayerNameData.firstname):SetIcon('user'):SetMaxLength(20):SetMinLength(1)
    firstnameInput:on('inputChange', function(value)
        newPlayerNameData.firstname = value
    end)

    local lastnameInput = menuAct:AddInput(i18nU('lastname'), newPlayerNameData.lastname):SetIcon('user'):SetMaxLength(20):SetMinLength(1)
    lastnameInput:on('inputChange', function(value)
        newPlayerNameData.lastname = value
    end)

    menuAct:SetActionButton({ label = i18nU('confirm') }):on('buttonPress', function()
        if newPlayerNameData.firstname == oldPlayerName.firstname and newPlayerNameData.lastname == oldPlayerName.lastname then
            return
        elseif newPlayerNameData.firstname == nil then
            GAME.Notification(i18n('character_invalid_firstname'))
            return
        elseif newPlayerNameData.lastname == nil then
            GAME.Notification(i18n('character_invalid_lastname'))
            return
        elseif newPlayerNameData.targetServerId == nil then
            GAME.Notification(i18n('invalid_user'))
            return
        end

        m:TriggerServerCallback('government:playerEditAct', function(result)
            if not result then
                GAME.Notification(i18n('generic_error'))
                return
            end

            GAME.Notification(i18n('edit_successful'))
            menuAct:Show(false)
        end, lastJob.id, newPlayerNameData)
    end)

    menuAct:Refresh()
end

local function initMenuCreate(menuCreate)
    local documentsCfg = GlobalCFG.Documents
    local list = {}
    for i = 1, #documentsCfg do
        local documentCfg = documentsCfg[i]
        if documentCfg.disableCreation then
            goto skip
        end

        list[#list + 1] = documentCfg.label
        :: skip ::
    end

    local function getDocumentPriceDescription(documentCfg)
        local documentPriceStr = nil

        if documentCfg.price then
            documentPriceStr = eco.SLA(documentCfg.price, eco.AT.MIXED, 'cash', true)
        end

        return ('%s : %s'):format(i18nU('price'), documentPriceStr or i18nU('free'))
    end

    local typeList = menuCreate:AddList(i18nU('type'), list, getDocumentPriceDescription(documentsCfg[1])):SetIcon('file-text')
    typeList:on('listChange', function(listIndex)
        typeList:SetDescription(getDocumentPriceDescription(documentsCfg[listIndex]))
        documentTypeIndex = listIndex
    end)

    local CACHED_PHOTOS_TTL = 10 * 1000
    local cachedPhotos = {}
    local cachedPhotosLastLoad = 0
    local cachedPhotosLoading = false
    local activePhotoIdx = nil

    local photoMenu = SEED.Classes.xMenu('government_docs_crafting_photo_menu', i18nU('photo'), i18n('photos_list'), true, true)
    menuCreate:AddSubmenu(photoMenu):SetIcon('camera')
    photoMenu:on('open', function()
        local timeNow = GetGameTimer()
        if not cachedPhotosLoading and cachedPhotosLastLoad + CACHED_PHOTOS_TTL < timeNow then
            cachedPhotosLoading = true
            table.wipe(cachedPhotos)
            documentData.photoMail = nil
            activePhotoIdx = nil

            m:TriggerServerCallback('government:getPhotos', function(photos)
                if photos then
                    local photosLen = #photos
                    for i = 1, photosLen do
                        cachedPhotos[i] = photos[i]
                        cachedPhotos[i].action = 1
                    end

                    if photosLen > 0 then
                        activePhotoIdx = 1
                        local photo = photos[1]
                        SetDuiUrl(duiPhotoObj, photo.url)
                    end
                end

                cachedPhotosLastLoad = timeNow
                cachedPhotosLoading = false

                photoMenu:Reset()

                if #cachedPhotos == 0 then
                    photoMenu:AddButton(i18n('no_photo_available')):SetIcon('image-off')
                    photoMenu:Refresh()
                    return
                end

                for i = 1, #cachedPhotos do
                    local photo = cachedPhotos[i]
                    local photoList = photoMenu:AddList(('%s %u - %s'):format(i18nU('photo'), i, photo.dateAt), { i18nU('select'), i18nU('delete') }, ('%s: %s'):format(i18nU('mail'), photo.mail)):SetIcon('image')

                    photoList:on('hovered', function()
                        if activePhotoIdx ~= i then
                            activePhotoIdx = i

                            local cachedPhoto = cachedPhotos[activePhotoIdx]
                            SetDuiUrl(duiPhotoObj, cachedPhoto.url)
                        end
                    end)

                    local actionIndex = 1
                    photoList:on('listChange', function(listIndex)
                        actionIndex = listIndex
                    end)

                    photoList:on('buttonPress', function()
                        if actionIndex == 1 then
                            documentData.photoMail = photo.mail
                            GAME.Notification(i18n('photo_selected'))
                        else
                            local photoIndexToDelete = i
                            m:TriggerServerCallback('government:deletePhoto', function(success)
                                if not success then
                                    return
                                end

                                GAME.Notification(i18n('photo_deleted'))
                                table.remove(cachedPhotos, photoIndexToDelete)
                            end, lastJob.id, photo.mail)
                        end
                    end)
                end

                photoMenu:Refresh()

                while photoMenu:IsVisible() do
                    Wait(0)

                    local screenResX, screenResY = GetActiveScreenResolution()
                    local sizeX, sizeY = PHOTO_SIZE_X / screenResX, PHOTO_SIZE_Y / screenResY
                    DrawSprite('id_photo', 'id_photo', 0.5, 0.5, sizeX, sizeY, 0.0, 255, 255, 255, 255)
                end
            end, lastJob.id)
        end
    end)

    local firstnameInput = menuCreate:AddInput(i18nU('firstname'), documentData.firstname):SetIcon('user'):SetMaxLength(20):SetMinLength(1)
    firstnameInput:on('inputChange', function(value)
        documentData.firstname = value
    end)

    local lastnameInput = menuCreate:AddInput(i18nU('lastname'), documentData.lastname):SetIcon('user'):SetMaxLength(20):SetMinLength(1)
    lastnameInput:on('inputChange', function(value)
        documentData.lastname = value
    end)

    local sexList = menuCreate:AddList(i18nU('sex'), { 'M', 'F' }):SetIcon('venus-and-mars')
    sexList:on('listChange', function(listIndex)
        documentData.sex = listIndex - 1
    end)

    local dobInput = menuCreate:AddInput(i18nU('dob'), documentData.dob, 'JJ/MM/AAAA'):SetIcon('calendar')
    dobInput:on('inputChange', function(value)
        local day, month, year = value:match('(%d+)[/](%d+)[/](%d+)')

        if not day or not month or not year then
            GAME.Notification(i18n('character_invalid_dob'))
            dobInput:SetValue(documentData.dob)
            return
        end

        documentData.dob = value
    end)

    local heightInput = menuCreate:AddInput(i18nU('height'), documentData.height and tostring(documentData.height) or nil, '1 - 250'):SetIcon('ruler')
    heightInput:on('inputChange', function(value)
        local height = tonumber(value)

        if not height or height <= 0 or height > 250 then
            GAME.Notification(i18n('character_invalid_height'))
            heightInput:SetValue(documentData.height and tostring(documentData.height) or nil)
            return
        end

        documentData.height = height
    end)

    local documentPobs = nil
    if MAP == 'london' then
        documentPobs = {
            { 'Londres', E.POB.London },
            { i18n('pob_other'), E.POB.Other }
        }
    else
        documentPobs = {
            { 'Los Santos', E.POB.LosSantos },
            { 'Sandy Shores', E.POB.SandyShores },
            { 'Paleto Bay', E.POB.PaletoBay },
            { 'Cayo Perico', E.POB.CayoPerico },
            { 'Roxwood', E.POB.Roxwood },
            { i18n('pob_other'), E.POB.Other }
        }
    end

    local documentPobsList = {}
    for i = 1, #documentPobs do
        documentPobsList[i] = documentPobs[i][1]
    end
    menuCreate:AddList(i18nU('pob'), documentPobsList):SetIcon('map-pin'):on('listChange', function(listIndex)
        documentData.pob = documentPobs[listIndex][2]
    end)

    menuCreate:SetActionButton({ label = i18nU('confirm') }):on('buttonPress', function()
        if documentData.pob == nil then
            documentData.pob = E.POB_DEFAULT
        end

        if documentData.sex == nil then
            documentData.sex = 0
        end

        if documentData.firstname == nil then
            GAME.Notification(i18n('character_invalid_firstname'))
            return
        elseif documentData.lastname == nil then
            GAME.Notification(i18n('character_invalid_lastname'))
            return
        elseif documentData.dob == nil then
            GAME.Notification(i18n('character_invalid_dob'))
            return
        elseif documentData.height == nil then
            GAME.Notification(i18n('character_invalid_height'))
            return
        elseif documentData.photoMail == nil then
            GAME.Notification(i18n('invalid_photo'))
            return
        end

        m:EmitServer('government:craftDocument', lastJob.id, documentsCfg[documentTypeIndex].name, documentData)
        menuCreate:Show(false)
    end)
end

local function OpenFineMenu(targetPlayer)
    m.PickJob(function(job)
        if not job then
            return
        end

        m.OpenFineEditor(targetPlayer, job)
    end, s)
end

local function initMenu()
    local menu = SEED.Classes.xMenu('government_docs_crafting_menu', i18n('docs'), i18n('craft_doc'), true, true)
    local menuCreate = SEED.Classes.xMenu('government_docs_crafting_menu_create', i18n('craft_doc'), i18n('document_crafting'), true, true)
    local menuAct = SEED.Classes.xMenu('government_docs_crafting_menu_act', i18n('edit_act'), i18n('act_editing'), true, true)

    menu:AddSubmenu(menuCreate):SetIcon('file-plus')
    menu:AddButton(i18n('edit_act')):SetIcon('square-pen'):on('buttonPress', function()
        menu:Show(false)
        targetSelection.StartSelection(DEV, true, function(selectedPlayer, selectedPlayerServerId)
            m:TriggerServerCallback("government:getPlayerAct", function(data)
                if data.err then
                    return GAME.Notification(i18n(s.Errors[data.err]))
                end

                newPlayerNameData.targetServerId = data.targetServerId
                newPlayerNameData.firstname = data.firstname
                newPlayerNameData.lastname = data.lastname
                menu:SwitchTo(menuAct)
            end, selectedPlayerServerId)
        end)
    end)

    menuAct:on('beforeOpening', function()
        displayMenuAct(menuAct)
    end)

    initMenuCreate(menuCreate)
    docsCraftingMenu = menu
end

if phone then
    local function getGovTerritoryFromMail(address)
        for _, territory in ipairs(CFG.GovTerritoriesMails or {}) do
            if territory.mail == address then
                return territory.id
            end
        end

        return nil
    end

    local govIdMails = {}
    local govIdMailsTracker = 0

    local function onCallbackSending(name, args, deferrals)
        if name == 'mail:getMail' then
            local mailId = args[1]

            if not string.find(mailId, 'gov_id:') then
                return
            end

            deferrals.defer()

            local mailIdx = tonumber(mailId:sub(('gov_id:'):len() + 1))
            local mail = govIdMails[mailIdx]
            deferrals.done({ mail })
        elseif name == 'mail:sendMail' then
            local mail <const> = args[1]
            local territory <const> = getGovTerritoryFromMail(mail.to)

            if not territory then
                return
            end

            deferrals.defer()

            if #mail.attachments == 0 then
                deferrals.done({ false })

                phone.SendNotification({
                    app = 'Mail',
                    title = ('noreply.%s'):format(mail.to),
                    content = i18n('mail_attachments_needed'),
                })

                return
            end

            m:TriggerServerCallback('government:addIdPhoto', function(success, mailExtra)
                if not success then
                    deferrals.done({ false })

                    phone.SendNotification({
                        app = 'Mail',
                        title = ('noreply.%s'):format(mail.to),
                        content = i18n('photo_already_pending')
                    })

                    return
                end

                govIdMailsTracker = govIdMailsTracker + 1
                local mailIdx = govIdMailsTracker
                local mailId = ('gov_id:%u'):format(mailIdx)
                mail.id = mailId
                mail.sender = mailExtra.sender
                mail.read = false
                mail.timestamp = mailExtra.timestamp * 1000
                govIdMails[mailIdx] = mail

                deferrals.done({ mailId })

                phone.SendNotification({
                    app = 'Mail',
                    title = ('noreply.%s'):format(mail.to),
                    content = i18n('photo_sent_success')
                })
            end, territory, mail.attachments[1])
        end
    end

    m:Thread(function()
        phone.OnCallbackSending(onCallbackSending)
    end)
end

local emergencyAlertMenu = nil

local function initEmergencyAlertMenu(job)
    emergencyAlertMenu:Reset()

    local title, firstText, secondText, photo = nil, nil, nil, nil

    emergencyAlertMenu:AddInput(i18nU('title'), nil, i18nU('layouts.words.text')):SetIcon('heading'):SetMaxLength(CFG.EmergencyAlertTitleMaxChars or 50):SetMinLength(1)
        :on('inputChange', function(value)
            title = value
        end)

    emergencyAlertMenu:AddInput(i18nU('first_text'), nil, i18nU('layouts.words.text')):SetIcon('file-text'):SetMaxLength(CFG.EmergencyAlertTextMaxChars or 50):SetMinLength(1)
        :on('inputChange', function(value)
            firstText = value
        end)

    emergencyAlertMenu:AddInput(i18nU('second_text'), nil, i18nU('layouts.words.text')):SetIcon('file-text'):SetMaxLength(CFG.EmergencyAlertTextMaxChars or 50):SetMinLength(1)
        :on('inputChange', function(value)
            secondText = value
        end)

    emergencyAlertMenu:AddInput(i18n('image'), nil, 'https://i.ibb.co/gPknNXJ/exemple.png', i18n('img_link')):SetIcon('image')
        :on('inputChange', function(value)
            photo = value ~= '' and value or nil
        end)

    emergencyAlertMenu:SetActionButton({ label = i18nU('send') }):on('buttonPress', function()
        if not title or not firstText or not secondText then
            GAME.Notification(i18n('not_valid_all_fields'))
            return
        end

        m:TriggerServerCallback('government:sendEmergencyAlert', function(errorCode, remainingSecs)
            if errorCode == 0x14 then
                GAME.Notification(i18n('police_alert_cooldown', math.ceil((remainingSecs or 0) / 60)))
                return
            end

            if errorCode then
                GAME.Notification(i18nU(s.Errors[errorCode] or 'generic_error'))
            end
        end, job.id, title, firstText, secondText, photo)
    end)

    emergencyAlertMenu:Refresh()
end

local turnoversDeclarationsMenu = nil
local function openJobActionsMenu(job, menu)
    lastJob = job

    if m.HasPermission(job, E.SGPG.GOVERNMENT.SEND_ALERT, 'GOVERNMENT') then
        if not emergencyAlertMenu then
            emergencyAlertMenu = SEED.Classes.xMenu('government_emergency_alert', i18nU('send_alert'), i18nU('send_alert'))
            emergencyAlertMenu:on('beforeOpening', function()
                initEmergencyAlertMenu(lastJob)
            end)
        end

        menu:AddButton(i18nU('send_alert')):SetIcon('megaphone'):SetRightText('➤'):on('buttonPress', function()
            menu:SwitchTo(emergencyAlertMenu)
        end)
    end

    if m.HasJobManageTreasuryPermission(job) then
        menu:AddButton(i18n('turnovers_declarations_short'), i18n('turnovers_declarations_long')):SetIcon('receipt'):on('buttonPress', function()
            menu:SwitchTo(turnoversDeclarationsMenu)
        end)
    end

    menu:AddButton(i18nU('warden')):SetIcon('shirt'):on('buttonPress', function()
        warden.OpenWarden()
        menu:Show(false)
    end)

    if not menu then
        menu:Show(not menu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', openJobActionsMenu)

m:Thread(function()
    local playerTarget = nil

    while true do
        Wait(1000)

        if s:IsActive() then
            if not playerTarget then
                playerTarget = target.Player({ distance = 2.5 })

                local menu = playerTarget:AddOption(i18nU('interact_menu_governement'), 'users')

                menu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                local fine = menu:AddOption(i18nU('send_fine'), 'banknote')
                fine:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
                    OpenFineMenu(targetPlayer)
                end)
            end
        else
            if playerTarget then
                playerTarget:Destroy()
                playerTarget = nil
            end
        end
    end
end)

m:OnStart(function()
    SEED.Thread(function()
        duiPhotoObj = CreateDui('https://i.ibb.co/vZyT1FC/1k72lpw.png', PHOTO_SIZE_X, PHOTO_SIZE_Y)

        while not IsDuiAvailable(duiPhotoObj) do
            Wait(0)
        end
        local dui = GetDuiHandle(duiPhotoObj)

        local txd = CreateRuntimeTxd('id_photo')
        CreateRuntimeTextureFromDuiHandle(txd, 'id_photo', dui)
    end)

    initMenu()

    turnoversDeclarationsMenu = SEED.Classes.xMenu('turnovers_declarations_menu', i18n('turnovers'), i18n('turnovers_declarations'))

    turnoversDeclarationsMenu:on('open', function()
        turnoversDeclarationsMenu:Reset()

        m:TriggerServerCallback('getAllTurnoverDeclarations', function(declarations)
            for i = 1, #declarations do
                local declaration = declarations[i]
                turnoversDeclarationsMenu:AddButton(('(%s) %s : %s'):format(declaration.readableDate, declaration.societyName, SEED.LocalizeCurrency(declaration.amount, 'cash', true))):SetIcon('receipt')
            end

            turnoversDeclarationsMenu:Refresh()
        end, lastJob.id)
    end)
end)
