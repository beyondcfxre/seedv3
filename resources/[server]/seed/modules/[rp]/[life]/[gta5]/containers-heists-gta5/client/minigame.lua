--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local pauseMenu = Modules.Get('pausemenu')

local HOLD_CONTROL <const> = 24
local CANCEL_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE

local activeMinigameResult = nil

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "containersHeist_success" then
            if activeMinigameResult then
                activeMinigameResult.status = 'success'
            end
            cb("ok")
            return
        end

        if data.action == "containersHeist_failed" then
            if activeMinigameResult then
                activeMinigameResult.status = 'fail'
                activeMinigameResult.reason = data.reason == 'overheat' and 'overheat' or 'cancel'
            end
            cb("ok")
            return
        end
    end)
end)

function stopGrinderMinigame()
    if activeMinigameResult then
        activeMinigameResult.status = 'stopped'
    end
end

function runGrinderMinigame(onSuccess, onFail)
    local minigameCfg = CFG.Minigame

    ui.vueUi:Focus(false, true)

    ui.vueUi:SendMessage({
        action = 'containersHeist_setInterfaceData',
        interfaceId = 'containersHeist',
        data = {
            visible = true,
            temp = 0.25,
            safeProgress = 0.0,
            greenMin = minigameCfg.greenMin,
            greenMax = minigameCfg.greenMax,
            heatRate = minigameCfg.heatRate,
            coolRate = minigameCfg.coolRate,
            safeRequiredMs = minigameCfg.safeRequiredMs,
            safeDrainRate = minigameCfg.safeDrainRate,
            perturbIntervalMin = minigameCfg.perturbIntervalMin,
            perturbIntervalMax = minigameCfg.perturbIntervalMax,
            perturbMin = minigameCfg.perturbMin,
            perturbMax = minigameCfg.perturbMax,
            perturbLerp = minigameCfg.perturbLerp,
        },
    })

    local minigameResult = {
        status = nil,
        reason = 'cancel',
    }
    activeMinigameResult = minigameResult
    local wasHolding = false

    local instructionalBtn = rageMenu.InstructionalButton.New()
    instructionalBtn:Add(i18n("containers_heists_cool_down"), HOLD_CONTROL)
    instructionalBtn:Add(i18nU("cancel"), CANCEL_CONTROL)
    instructionalBtn:Refresh()
    instructionalBtn:Visible(true)

    local function cleanupUi()
        activeMinigameResult = nil
        instructionalBtn:Destroy()
        ui.vueUi:SendMessage({
            action = 'containersHeist_setInterfaceData',
            interfaceId = 'containersHeist',
            data = { visible = false },
        })
        ui.vueUi:Unfocus()
    end

    local function failMinigame(reason)
        cleanupUi()
        onFail(reason or 'cancel')
    end

    local function successMinigame()
        cleanupUi()
        onSuccess()
    end

    while true do
        pauseMenu.CaptureMenuKeys()

        DisableControlAction(0, HOLD_CONTROL, true)
        local isHolding = IsDisabledControlPressed(0, HOLD_CONTROL)
        if isHolding ~= wasHolding then
            wasHolding = isHolding
            ui.vueUi:SendMessage({
                action = 'containersHeist_input',
                event = isHolding and 'hold_start' or 'hold_stop',
            })
        end

        if IsDisabledControlJustReleased(0, CANCEL_CONTROL) then
            ui.vueUi:SendMessage({
                action = 'containersHeist_input',
                event = 'cancel',
            })
        end

        if minigameResult.status == 'stopped' then
            cleanupUi()
            return
        end

        if minigameResult.status == 'success' then
            successMinigame()
            return
        end

        if minigameResult.status == 'fail' then
            failMinigame(minigameResult.reason)
            return
        end

        instructionalBtn:Draw()
        Wait(0)
    end
end
