--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('journalist')
local CFG = s:Get('cfg')

local ui = Modules.Get('ui')
local pauseMenu = Modules.Get('pausemenu')
local societyMod = Modules.Get('society')

local awaitingNews <const> = {}
local announcementMenu

local function isValidTime(value)
    return value:match('^%d%d?:%d%d$') ~= nil
end

local function clearPreview()
    ui.SetAnnouncementPreview(nil)
end

local function OpenAnnouncementMenu(job, parentMenu)
    if not announcementMenu then
        announcementMenu = SEED.Classes.xMenu('job_journalist_announcement', i18n('journalist_news'), i18n('available_actions'))

        announcementMenu:on('close', clearPreview)
    end

    local title, description
    local bigNews

    local function refreshPreview()
        if not bigNews then
            clearPreview()
            return
        end

        local society = bigNews.society
        local coords = bigNews.showLocation and bigNews.coords

        ui.SetAnnouncementPreview({
            title = title or i18n("journalist_preview_title"),
            description = description or i18n("journalist_preview_description"),
            image = bigNews.image,
            imageCrop = bigNews.imageCrop,
            brand = { name = society and society.name or i18n("journalist_preview_society"), logo = society and society.logo },
            location = coords and GAME.GetStreetLabelAtCoord(coords) or nil,
            time = bigNews.time or "22:00",
            gps = coords or nil
        })
    end

    local function build(keepIndex)
        announcementMenu:Reset(keepIndex)

        local titleInput = announcementMenu:AddInput(i18nU('title'), title):SetIcon('heading'):SetMaxLength(CFG.AnnounceTitleMaxChars):SetMinLength(1)
        titleInput:on('inputChange', function(value)
            title = value

            refreshPreview()
        end)

        local descriptionInput = announcementMenu:AddInput(i18n('description'), description):SetIcon('text-align-start'):SetMaxLength(CFG.AnnounceMaxChars):SetMinLength(1)
        descriptionInput:on('inputChange', function(value)
            description = value

            refreshPreview()
        end)

        announcementMenu:AddCheckbox(i18n('journalist_big_news'), bigNews ~= nil):SetIcon('megaphone'):on('checkboxChange', function(checked)
            bigNews = checked and {} or nil

            build(true)
        end)

        if bigNews then
            local imageInput = announcementMenu:AddInput(i18n('image'), bigNews.image, "https://i.ibb.co/gPknNXJ/exemple.png", i18n('announce_img_hint')):SetIcon('image')
            imageInput:on('inputChange', function(value)
                bigNews.image = value
                bigNews.imageCrop = nil

                build(true)
            end)

            if bigNews.image and bigNews.image ~= '' then
                announcementMenu:AddButton(i18n("crop_the_image")):SetIcon('crop'):SetRightText('➤'):on('buttonPress', function()
                    ui.StartAnnouncementCrop(function(crop)
                        bigNews.imageCrop = crop
                    end)
                end)
            end

            local timeInput = announcementMenu:AddInput(i18nU('hour'), bigNews.time, "22:00", i18n('hour_hint')):SetIcon('clock'):SetMaxLength(5)
            timeInput:on('inputChange', function(value)
                if value ~= '' and not isValidTime(value) then
                    timeInput:SetValue(bigNews.time)
                    GAME.Notification(i18n('invalid_hour_format'))
                    return
                end

                bigNews.time = value

                refreshPreview()
            end)

            announcementMenu:AddCheckbox(i18n('show_the_location'), bigNews.showLocation == true):SetIcon('map-pin'):on('checkboxChange', function(checked)
                bigNews.showLocation = checked

                build(true)
            end)

            if bigNews.showLocation then
                announcementMenu:AddButton(i18n('journalist_pick_on_map')):SetIcon('map'):SetRightText(bigNews.coords and GAME.GetStreetLabelAtCoord(bigNews.coords) or i18nU('none_f')):on('buttonPress', function()
                    announcementMenu:Show(false, true)

                    pauseMenu.PickMapPosition({
                        title = i18n("journalist_map_title"),
                        description = i18n("journalist_map_description"),
                        coords = bigNews.coords
                    }, function(coords)
                        if coords then
                            bigNews.coords = coords
                        end

                        build(true)

                        announcementMenu:Show(true)
                    end)
                end)
            end

            announcementMenu:AddButton(i18n('company')):SetIcon('building-2'):SetRightText(bigNews.society and bigNews.society.name or i18nU('none_f')):on('buttonPress', function()
                local societies = {}

                societyMod.OpenSocietyPickerMenu(false, bigNews.society and bigNews.society.id, 'job', announcementMenu, function(societyId, cancelled)
                    if not cancelled and societyId then
                        for i = 1, #societies do
                            if societies[i].id == societyId then
                                bigNews.society = societies[i]
                                break
                            end
                        end
                    end

                    build(true)
                end, nil, nil, function(cb)
                    m:EmitServerCb('journalist:getSocieties', function(list)
                        societies = list

                        cb(list)
                    end, job.id)
                end)
            end)
        end

        announcementMenu:Refresh()
        refreshPreview()
    end

    announcementMenu:SetActionButton({ label = i18nU('send'), holdMs = 0 }):on('buttonPress', function()
        if not title or title == '' then
            GAME.Notification(i18n('generic_error'))
            return
        end

        if not description or description == '' then
            GAME.Notification(i18n('journalist_description_required'))
            return
        end

        if bigNews and bigNews.showLocation and not bigNews.coords then
            GAME.Notification(i18n('journalist_location_required'))
            return
        end

        if bigNews and not bigNews.society then
            GAME.Notification(i18n('journalist_society_required'))
            return
        end

        m:EmitServerCb('journalist:sendBreakingNews', function(err, data)
            if err then
                GAME.Notification(i18n(s.Errors[err], err == 0x2 and math.ceil(data / 1000) or nil))
                return
            end

            announcementMenu:Show(false, true)
        end, job.id, title, description, bigNews and {
            image = bigNews.image,
            imageCrop = bigNews.imageCrop,
            time = bigNews.time,
            coords = bigNews.showLocation and bigNews.coords or nil,
            societyId = bigNews.society?.id
        })
    end)

    build()

    parentMenu:SwitchTo(announcementMenu)
end

local function OpenJobActionsMenu(job, menu)
    m.journalistMenu = menu or SEED.Classes.xMenu('job_journalist_actions', i18nU('actions_menu'), i18n('available_actions'))

    m.journalistMenu:AddButton(i18n('journalist_news')):SetIcon('newspaper'):SetRightText('➤'):on('buttonPress', function()
        OpenAnnouncementMenu(job, m.journalistMenu)
    end)

    m.journalistMenu:AddButton(i18n('journalist_scheduled_announcements')):SetIcon('calendar-clock'):SetRightText('➤'):on('buttonPress', function()
        m.OpenJournalistSchedules(job, m.journalistMenu)
    end)

    m.journalistMenu:AddButton(i18n('deploy_camera')):SetIcon('video'):on('buttonPress', function()
        m.JournalistDeployCam(job)
    end)

    m.journalistMenu:AddButton(i18n('control_cameras')):SetIcon('cctv'):on('buttonPress', function()
        if not m.journalistIsControllingCam then
            m.EnterInCamMode(job)
        else
            m.journalistIsControllingCam = false
            GAME.Notification(i18n('stopped_controlling_cameras'))
        end
    end)

    if not menu then
        m.journalistMenu:Show(not m.journalistMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', OpenJobActionsMenu)


SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    local newsThreadActive = false

    local function ensureNewsThread()
        if newsThreadActive then
            return
        end

        newsThreadActive = true

        m:Thread(function()
            while #awaitingNews > 0 do
                local news = table.remove(awaitingNews, 1)
                GAME.AdvancedNotification(('~h~~r~%s~s~'):format(news.title), '~h~Breaking News~s~', news.message, news.imageUrl or 'DIA_CAMCREW', 7, nil, nil, nil, false, CFG.NewsDuration)
                Wait(CFG.UiNewsDelay)
            end

            newsThreadActive = false
        end)
    end

    m:OnNet('journalist:receiveBreakingNews', function(title, message, imageUrl, bigNews)
        if bigNews then
            local coords <const> = bigNews.coords

            ui.PushAnnouncement({
                title = title,
                description = message,
                image = bigNews.image,
                imageCrop = bigNews.imageCrop,
                brand = { name = bigNews.brandName, logo = bigNews.logo },
                location = coords and GAME.GetStreetLabelAtCoord(coords) or nil,
                time = bigNews.time,
                gps = coords,
                duration = CFG.NewsDuration
            })

            return
        end

        awaitingNews[#awaitingNews + 1] = {
            title = SEED.SanitizeUiString(title),
            message = SEED.SanitizeUiString(message),
            imageUrl = imageUrl
        }

        ensureNewsThread()
    end)
end)

if DEV then
    RegisterCommand('addnews', function()
        awaitingNews[#awaitingNews + 1] = { title = 'Test', message = 'Test' }
    end, false)
end
