--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local rageMenu = Modules.Get("rage-menu")

m.Keys = {
    CAPTURE = rageE.Controls.INPUT_ATTACK,
    AIM = rageE.Controls.INPUT_AIM,
    ZOOM_IN = rageE.Controls.INPUT_CELLPHONE_SCROLL_BACKWARD,
    ZOOM_OUT = rageE.Controls.INPUT_CELLPHONE_SCROLL_FORWARD,
    CLOSE = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE,
    PREVIOUS_PHOTO = rageE.Controls.INPUT_CELLPHONE_LEFT,
    NEXT_PHOTO = rageE.Controls.INPUT_CELLPHONE_RIGHT,
    PORTRAIT = rageE.Controls.INPUT_CELLPHONE_UP
}

local phone = Modules.Get("phone-gta5")

m.PhoneKeys = {
    FLASH = "ToggleFlash",
    TILT_LEFT = "RollLeft",
    TILT_RIGHT = "RollRight",
    LEVEL = "LevelCamera"
}

local function getPhoneControl(key)
    local id <const> = phone.GetKeyControlId(key)

    return id and SEED.FindControl(id)
end

function m.IsPhoneKeyPressed(key)
    local control <const> = getPhoneControl(key)

    return control ~= nil and control:IsPressed()
end

function m.IsPhoneKeyJustPressed(key)
    local control <const> = getPhoneControl(key)

    return control ~= nil and control:JustPressed()
end


local BROWSE_KEYS <const> = {
    m.Keys.NEXT_PHOTO,
    m.Keys.PREVIOUS_PHOTO
}

local LEAVE_KEYS <const> = {
    m.Keys.CLOSE,
    m.Keys.AIM
}

local ZOOM_KEYS <const> = {
    m.Keys.ZOOM_OUT,
    m.Keys.ZOOM_IN
}

function m.CreateHints(aimed, selfTimerRunning)
    local hints <const> = rageMenu.InstructionalButton.New()
    local cursorKey <const> = 'focus_cursor'

    if selfTimerRunning then
        hints:Add(i18n("camera_device_hint_cancel"), m.Keys.CLOSE, { onClick = m.PressClose })
        hints:Refresh()
        hints:Visible(true)

        return hints
    end

    if m.page ~= m.Pages.VIEWFINDER then
        if m.page == m.Pages.PHOTO or m.page == m.Pages.VIEWER then
            hints:Add(i18n("camera_device_hint_browse"), BROWSE_KEYS)
        end

        hints:Add(i18n("camera_device_hint_cursor"), cursorKey)
        hints:Add(i18n("camera_device_hint_back"), m.Keys.CLOSE, { onClick = m.PressClose })
        hints:Refresh()
        hints:Visible(true)

        return hints
    end

    if aimed then
        hints:Add(i18n("camera_device_hint_capture"), m.Keys.CAPTURE)
        hints:Add(i18n("camera_device_hint_zoom"), ZOOM_KEYS)

        local tiltLeft <const>, tiltRight <const> = phone.GetKeyControlId(m.PhoneKeys.TILT_LEFT), phone.GetKeyControlId(m.PhoneKeys.TILT_RIGHT)

        if tiltLeft and tiltRight then
            hints:Add(i18n("camera_device_hint_tilt"), { tiltRight, tiltLeft })
        end

        hints:Add(i18n("camera_device_hint_portrait"), m.Keys.PORTRAIT)

        local levelId <const> = phone.GetKeyControlId(m.PhoneKeys.LEVEL)

        if levelId then
            hints:Add(i18n("camera_device_hint_level"), levelId)
        end

        local flashId <const> = phone.GetKeyControlId(m.PhoneKeys.FLASH)

        if flashId then
            hints:Add(i18n("camera_device_hint_flash"), flashId)
        end

        hints:Add(i18n("camera_device_hint_cursor"), cursorKey)
        hints:Add(i18n("camera_device_hint_leave"), LEAVE_KEYS, { onClick = m.PressClose })
    else
        hints:Add(i18n("camera_device_hint_aim"), m.Keys.AIM, { onClick = m.ToggleRaised })
        hints:Add(i18n("camera_device_hint_cursor"), cursorKey)
        hints:Add(i18n("camera_device_hint_close"), m.Keys.CLOSE, { onClick = m.PressClose })
    end

    hints:Refresh()
    hints:Visible(true)

    return hints
end

local ALLOWED_CONTROLS <const> = {
    rageE.Controls.INPUT_MOVE_LR,
    rageE.Controls.INPUT_MOVE_UD,
    rageE.Controls.INPUT_MOVE_UP_ONLY,
    rageE.Controls.INPUT_MOVE_DOWN_ONLY,
    rageE.Controls.INPUT_MOVE_LEFT_ONLY,
    rageE.Controls.INPUT_MOVE_RIGHT_ONLY,
    rageE.Controls.INPUT_LOOK_LR,
    rageE.Controls.INPUT_LOOK_UD,
    rageE.Controls.INPUT_SPRINT,
    rageE.Controls.INPUT_JUMP,
    rageE.Controls.INPUT_DUCK,
    rageE.Controls.INPUT_NEXT_CAMERA,
    rageE.Controls.INPUT_PUSH_TO_TALK
}

function m.DisableControls()
    DisableAllControlActions(0)
    GAME.DisableAllAddonControlActions()

    for i = 1, #ALLOWED_CONTROLS do
        EnableControlAction(0, ALLOWED_CONTROLS[i], true)
    end

    GAME.EnableAddonControlAction('focus_cursor')

    for _, key in pairs(m.PhoneKeys) do
        local id <const> = phone.GetKeyControlId(key)

        if id then
            GAME.EnableAddonControlAction(id)
        end
    end
end

GAME.GetControl('focus_cursor'):on('pressed', function()
    if m.isOpen then
        m.SetCursor(not m.hasCursor)
    end
end)
