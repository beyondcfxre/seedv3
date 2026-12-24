--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local WARNING_TIMEOUT <const> = 250

local warnings = {}

local function pushWarnings()
    m.SendHud({ action = "hud_setWarnings", warnings = warnings[1] and warnings or nil })
end

local function findWarning(id)
    for i = 1, #warnings do
        if warnings[i].id == id then
            return warnings[i], i
        end
    end
end

function m.DrawHudWarning(id, warning, duration)
    local current, index = findWarning(id)

    if not warning then
        if current then
            table.remove(warnings, index)
            pushWarnings()
        end

        return
    end

    local expiresAt <const> = GetGameTimer() + (duration or WARNING_TIMEOUT)

    if
        current and
        current.title == warning.title and
        current.subtitle == warning.subtitle and
        current.icon == warning.icon and
        current.keys == warning.keys
    then
        current.expiresAt = expiresAt

        return
    end

    if not current then
        current = { id = id }
        warnings[#warnings + 1] = current
    end

    current.title = warning.title
    current.subtitle = warning.subtitle
    current.icon = warning.icon
    current.keys = warning.keys
    current.expiresAt = expiresAt

    pushWarnings()
end

function m.UpdateHudWarnings()
    if not warnings[1] then
        return
    end

    local now <const> = GetGameTimer()
    local expired = false

    for i = #warnings, 1, -1 do
        if now >= warnings[i].expiresAt then
            table.remove(warnings, i)

            expired = true
        end
    end

    if expired then
        pushWarnings()
    end
end

local POPUP_WARNING_ALERT_ID <const> = 1
local POPUP_WARNING_HOLD_DURATION <const> = 10000

local popupWarningOpen = false

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        if data.action ~= "alert_closed" or data.id ~= POPUP_WARNING_ALERT_ID then
            return
        end

        popupWarningOpen = false

        cb({})
    end)
end)

function m.ShowPopupWarning(message, reason)
    m:Thread(function()
        PlaySoundFrontend(-1, "Event_Start_Text", "GTAO_FM_Events_Soundset", false)

        m.vueUi:SendMessage({
            action = "alert_setInterfaceData",
            data = {
                visible = true,
                id = POPUP_WARNING_ALERT_ID,
                title = i18n("warning"),
                description = message,
                info = reason,
                holdDuration = POPUP_WARNING_HOLD_DURATION,
            },
        })

        if popupWarningOpen then
            return
        end

        popupWarningOpen = true

        local holding = false

        while popupWarningOpen do
            local pressed = IsDisabledControlPressed(0, 22) or IsControlPressed(0, 22)

            if pressed ~= holding then
                holding = pressed

                m.vueUi:SendMessage({ action = holding and "alert_holdStart" or "alert_holdEnd" })
            end

            Wait(0)
        end
    end)
end
