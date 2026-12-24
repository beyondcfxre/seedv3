--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("environment")

local adminMod = Modules.Get('admin')

local environmentConfigMenu, environmentConfigWeatherMenu, environmentMessageMenu

local function formatClockTime(clockTime)
    return ('%02d:%02d'):format(clockTime[1], clockTime[2])
end

adminMod:OnStarted(function()
    environmentConfigMenu = SEED.Classes.xMenu('admin_environment_menu', i18n("environment_management"), i18n("environment_set_weather_time"))
    environmentConfigWeatherMenu = SEED.Classes.xMenu('admin_environment_weather_menu', i18n("environment_management"), i18n("environment_choose_weather"))
    environmentMessageMenu = SEED.Classes.xMenu('admin_environment_message_menu', i18n("environment_zone_message"), i18n("environment_zone_message_desc"))

    local hoverWeatherName = nil
    local lastHoverWeatherName = nil
    local isPreviewingWeather = false

    environmentConfigWeatherMenu:SetSearchable(true, i18n("environment_search_weather"))

    environmentConfigWeatherMenu:on('open', function()
        hoverWeatherName = lastHoverWeatherName
        lastHoverWeatherName = nil
        isPreviewingWeather = true

        m:Thread(function()
            while environmentConfigWeatherMenu:IsVisible() do
                if isPreviewingWeather and hoverWeatherName then
                    m.SetWeather(hoverWeatherName, 0.0)
                end

                Wait(0)
            end
        end)
    end)

    environmentConfigWeatherMenu:on('close', function(triggeredByPlayer, goingToMenu)
        lastHoverWeatherName = hoverWeatherName
        hoverWeatherName = nil

        if isPreviewingWeather then
            isPreviewingWeather = false
            m.SyncWeather()
        end
    end)

    for weatherHash, weatherLabel in pairs(m.WeathersLabels) do
        local weatherName = m.GetWeatherNameByHash(weatherHash)
        local btnPickWeather = environmentConfigWeatherMenu:AddButton(('%s (%s)'):format(weatherLabel, weatherName))

        btnPickWeather:SetIcon('cloud-sun')

        if not lastHoverWeatherName then
            lastHoverWeatherName = weatherName
        end

        btnPickWeather:on('hovered', function()
            hoverWeatherName = weatherName
        end)

        btnPickWeather:on('buttonPress', function()
            isPreviewingWeather = false
            m.SyncWeather()

            m:TriggerServerCallback('setWeather', function(err)
                if err then
                    isPreviewingWeather = true
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                GAME.Notification(i18n("environment_weather_updated"))

                Wait(500)
                environmentConfigWeatherMenu:Show(false)
            end, weatherHash)
        end)
    end

    local messageRadius, messageContent = nil, nil

    local radiusInput = environmentMessageMenu:AddInput(i18n("radius"), nil, ('1 - %d'):format(m.GetMaxMessageRadius()))
    radiusInput:SetIcon('ruler')
    radiusInput:on('inputChange', function(value)
        messageRadius = tonumber(value)
    end)

    local messageInput = environmentMessageMenu:AddInput(i18nU("message"), nil, i18n("environment_broadcast_text"))
    messageInput:SetIcon('message-square')
    messageInput:on('inputChange', function(value)
        messageContent = value
    end)

    environmentMessageMenu:on('beforeOpening', function()
        messageRadius, messageContent = nil, nil

        radiusInput:SetValue(nil)
        messageInput:SetValue(nil)
    end)

    environmentMessageMenu:SetActionButton({ label = i18n("broadcast"), icon = 'send' }):on('buttonPress', function()
        if not messageRadius or messageRadius < 1 or messageRadius > m.GetMaxMessageRadius() then
            GAME.Notification(i18n("environment_invalid_radius", m.GetMaxMessageRadius()))
            return
        end

        if not messageContent or messageContent == '' then
            GAME.Notification(i18n("invalid_message"))
            return
        end

        m:TriggerServerCallback('sendRadiusMessage', function(err)
            if err then
                GAME.Notification(i18n("generic_error"))
                return
            end

            environmentMessageMenu:Show(false)
        end, messageContent, messageRadius)
    end)

    adminMod.adminMenu:AddButton(i18n("environment"), ''):SetRightText("➤"):SetIcon('cloud-sun'):on("buttonPress", function()
        if not CPlayer.HasPermission('manage_weather') and not CPlayer.HasPermission('send_message_to_players') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        adminMod.OpenToNextMenu(environmentConfigMenu, true)
    end)

    environmentConfigMenu:on('beforeOpening', function()
        local environmentConfigState = GlobalState.EnvironmentConfig or {}
        local canManageWeather = CPlayer.HasPermission('manage_weather')

        environmentConfigMenu:Reset()

        environmentConfigMenu:AddSeparator(i18n("weather"))

        local btnSetWeather = environmentConfigMenu:AddButton(i18n("environment_choose_weather"))
        btnSetWeather:SetIcon('cloud-sun'):SetLocked(not canManageWeather)
        btnSetWeather:SetRightText(m.WeathersLabels[environmentConfigState.weather or `EXTRASUNNY`] or '')
        btnSetWeather:on("buttonPress", function()
            environmentConfigMenu:SwitchTo(environmentConfigWeatherMenu)
        end)

        local btnStopWeather = environmentConfigMenu:AddCheckbox(i18n("environment_stop_weather"))
        btnStopWeather:SetIcon('pause'):SetLocked(not canManageWeather)
        btnStopWeather:SetChecked(not not environmentConfigState.autoWeatherPaused)
        btnStopWeather:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setAutoWeatherPaused', function(err)
                if err then
                    btnStopWeather:SetChecked(not checked)
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                GAME.Notification(i18n("environment_weather_updated"))
            end, checked)
        end)

        local btnBlackout = environmentConfigMenu:AddCheckbox(i18n("environment_enable_blackout"))
        btnBlackout:SetIcon('zap-off'):SetLocked(not canManageWeather)
        btnBlackout:SetChecked(not not environmentConfigState.blackout)
        btnBlackout:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setBlackout', function(err)
                if err then
                    btnBlackout:SetChecked(not checked)
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                GAME.Notification(i18n("environment_blackout_updated"))
            end, checked)
        end)

        environmentConfigMenu:AddSeparator(i18n("time"))

        local clockTime = environmentConfigState.clockTime
        local clockTimeInput = environmentConfigMenu:AddInput(i18n("environment_hour"), nil, clockTime and formatClockTime(clockTime) or 'HH:MM')
        clockTimeInput:SetIcon('clock'):SetLocked(not canManageWeather)
        clockTimeInput:on('inputChange', function(value)
            local hours, minutes = value:match("^(%d%d):(%d%d)$")

            hours, minutes = tonumber(hours), tonumber(minutes)

            clockTimeInput:SetValue(nil)

            if not hours or hours > 23 or minutes > 59 then
                GAME.Notification(i18n("environment_invalid_time_format"))
                return
            end

            m:TriggerServerCallback('setClockTime', function(err)
                if err then
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                clockTime = { hours, minutes }

                clockTimeInput:SetPlaceholder(formatClockTime(clockTime))

                GAME.Notification(i18n("environment_time_updated"))
            end, { hours, minutes })
        end)

        local btnStopTime = environmentConfigMenu:AddCheckbox(i18n("environment_stop_time"))
        btnStopTime:SetIcon('pause'):SetLocked(not canManageWeather)
        btnStopTime:SetChecked(not not environmentConfigState.autoClockTimePaused)
        btnStopTime:on("checkboxChange", function(checked)
            m:TriggerServerCallback('setAutoClockTimePaused', function(err)
                if err then
                    btnStopTime:SetChecked(not checked)
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                GAME.Notification(i18n("environment_time_updated"))
            end, checked)
        end)

        local dayDuration = environmentConfigState.customDayDuration or m.GetDayDuration()
        local dayDurationInput = environmentConfigMenu:AddInput(i18n("environment_day_duration"), nil, tostring(dayDuration))
        dayDurationInput:SetIcon('timer'):SetLocked(not canManageWeather)
        dayDurationInput:on('inputChange', function(value)
            local duration = tonumber(value)

            dayDurationInput:SetValue(nil)

            if not duration or duration <= 0 then
                GAME.Notification(i18n("invalid_duration"))
                return
            end

            m:TriggerServerCallback('setCustomDayDuration', function(err)
                if err then
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                dayDuration = duration

                dayDurationInput:SetPlaceholder(tostring(dayDuration))

                GAME.Notification(i18n("environment_day_duration_updated"))
            end, duration)
        end)

        environmentConfigMenu:AddSeparator(i18n("communication"))

        local btnRadiusMessage = environmentConfigMenu:AddButton(i18n("environment_zone_message"))
        btnRadiusMessage:SetIcon('megaphone'):SetRightText("➤"):SetLocked(not CPlayer.HasPermission('send_message_to_players'))
        btnRadiusMessage:on("buttonPress", function()
            environmentConfigMenu:SwitchTo(environmentMessageMenu)
        end)

        environmentConfigMenu:AddSeparator(i18n("media"))

        adminMod.CreateMediaManagementMenu(environmentConfigMenu)
    end)
end)
