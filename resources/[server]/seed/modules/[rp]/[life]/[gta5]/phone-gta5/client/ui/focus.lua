--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local ui <const> = Modules.Get('ui')

local OWNER <const> = 'phone'
local INPUT_PUSH_TO_TALK <const> = 249

m.UI = m.UI or {}

function m.UI.Focus(keepInput)
    if not ui.vueUi then
        IO.Warn('phone focus requested before vue-ui is ready')
        return
    end

    ui.vueUi:Focus(true, keepInput == true, OWNER)
end

function m.UI.Unfocus()
    if ui.vueUi then
        ui.vueUi:Unfocus(OWNER)
    end
end

local function hasTopFocus()
    return ui.vueUi ~= nil and ui.vueUi.focusOwner == OWNER
end

function m.UI.PadDrives()
    return hasTopFocus() and not IsUsingKeyboard(0)
end

local function isPushToTalkPressed()
    return (m:CFG().DisableFocusTalking and IsDisabledControlPressed(0, INPUT_PUSH_TO_TALK))
        or IsDisabledControlJustReleased(0, INPUT_PUSH_TO_TALK)
end

local typing = false

local function onToggleInput(data, cb)
    cb('ok')

    typing = data == true
    local typingNow <const> = typing

    if not m:CFG().KeepInput then
        return
    end

    if isPushToTalkPressed() then
        if typingNow then
            IO.Debug('phone toggleInput: push-to-talk is pressed, keeping input')
            return
        end

        while isPushToTalkPressed() do
            Wait(100)
        end
    end

    if typingNow then
        Wait(200)

        if not typing then
            return
        end
    end

    if hasTopFocus() then
        ui.vueUi:Focus(true, not typingNow, OWNER)
    end
end

CreateThread(function()
    m.UI.On('toggleInput', onToggleInput)
end)
