--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('usermisconfigs')

local ui = Modules.Get('ui')

local WARNING_DURATION <const> = 4000
local IGNORE_DURATION <const> = 3 * 24 * 60 * 60

local fixsNeeded = {}
local isExpanded = false

local warningKeys = nil

local searchForMisconfigs = nil

local sharedKeyControls = {}
local sharedKeyThreadRunning = false

local function isWarningOnScreen()
    return ui.hudVisible and ui.IsHudComponentVisible(ui.HudComponent.WARNINGS)
end

local function keepSharedKeyForOneControl()
    if sharedKeyThreadRunning then
        return
    end

    sharedKeyThreadRunning = true

    m:Thread(function()
        while #fixsNeeded > 0 and sharedKeyControls[1] do
            if not isExpanded then
                if isWarningOnScreen() then
                    for i = 1, #sharedKeyControls do
                        GAME.DisableAddonControlAction(sharedKeyControls[i])
                    end
                else
                    GAME.DisableAddonControlAction('open_misconfigs')
                end
            end

            Wait(0)
        end

        sharedKeyThreadRunning = false
    end)
end

local function setExpanded(state)
    isExpanded = state
    ui.SetHudHiddenBy('usermisconfigs', state)

    if state then
        ui.vueUi:Focus(true)
    else
        ui.vueUi:Unfocus()
    end

    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'misconfigs', data = { visible = state, fixs = fixsNeeded } })
end

GAME.RegisterControl("open_misconfigs", i18n("misconfigs_open_control"), 'f11'):on('pressed', function()
    if isExpanded or #fixsNeeded == 0 then
        return
    end

    setExpanded(true)
end)

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == 'misconfigs_hideUI' then
            setExpanded(false)
            cb({})
        elseif data.action == 'misconfigs_openSettings' then
            ActivateFrontendMenu(`FE_MENU_VERSION_LANDING_MENU`, false, -1)
            cb({})

            m:ThreadNow(function()
                local limit <const> = GetGameTimer() + 2000
                while not IsPauseMenuActive() and GetGameTimer() < limit do
                    Wait(0)
                end

                while IsPauseMenuActive() do
                    Wait(100)
                end

                searchForMisconfigs(true)
            end)
        elseif data.action == 'misconfigs_ignore' then
            SetResourceKvpInt(('usermisconfigs:ignore_%s'):format(data.name), GetCloudTimeAsInt() + IGNORE_DURATION)
            searchForMisconfigs(true)
            cb({})
        end
    end)
end)

searchForMisconfigs = function(forceRefresh)
    if not isExpanded or forceRefresh then
        fixsNeeded = {}

        for i = 1, #m.Problems do
            local problem = m.Problems[i]
            local shouldIgnore = GetResourceKvpInt(('usermisconfigs:ignore_%s'):format(problem.name)) > GetCloudTimeAsInt()
            if not shouldIgnore and problem.isWrongValue() then
                fixsNeeded[#fixsNeeded + 1] = {
                    name = problem.name,
                    title = problem.title,
                    description = problem.description,
                    steps = problem.steps,
                    image = problem.image
                }
            end
        end

        if #fixsNeeded > 0 then
            IO.Debug(("%d misconfigs found, sending to HUD"):format(#fixsNeeded))

            local atom = ui.GetControlAtoms({ hash = GAME.GetControlHashBinding("open_misconfigs") })[1]

            if atom and (not warningKeys or not warningKeys[1] or warningKeys[1].key ~= atom.key or warningKeys[1].mouse ~= atom.mouse or warningKeys[1].pad ~= atom.pad) then
                warningKeys = { atom }
            end

            sharedKeyControls = GAME.GetAddonControlIdsSharingKey("open_misconfigs")

            if sharedKeyControls[1] then
                keepSharedKeyForOneControl()
            end

            ui.DrawHudWarning('usermisconfigs', {
                title = i18n("misconfigs_warning_title", #fixsNeeded),
                subtitle = i18n("misconfigs_warning_subtitle"),
                keys = warningKeys or {}
            }, WARNING_DURATION)

            if isExpanded then
                setExpanded(true)
            end
        else
            ui.DrawHudWarning('usermisconfigs')

            if isExpanded then
                setExpanded(false)
            end
        end
    end

    if forceRefresh then
        return
    end

    Wait(3000)
    searchForMisconfigs()
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    searchForMisconfigs()
end)
