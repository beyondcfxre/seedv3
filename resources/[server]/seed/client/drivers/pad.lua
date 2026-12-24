--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local specialKeyCodes <const> = {
    ['b_112'] = 'MouseMove.LeftRight',
    ['b_116'] = 'WheelMouseMove.Up',
    ['b_115'] = 'WheelMouseMove.Up',
    ['b_100'] = 'MouseClick.LeftClick',
    ['b_101'] = 'MouseClick.RightClick',
    ['b_102'] = 'MouseClick.MiddleClick',
    ['b_103'] = 'MouseClick.ExtraBtn1',
    ['b_104'] = 'MouseClick.ExtraBtn2',
    ['b_105'] = 'MouseClick.ExtraBtn3',
    ['b_106'] = 'MouseClick.ExtraBtn4',
    ['b_107'] = 'MouseClick.ExtraBtn5',
    ['b_108'] = 'MouseClick.ExtraBtn6',
    ['b_109'] = 'MouseClick.ExtraBtn7',
    ['b_110'] = 'MouseClick.ExtraBtn8',
    ['b_1015'] = 'AltLeft',
    ['b_1000'] = 'ShiftLeft',
    ['b_2000'] = 'Space',
    ['b_1013'] = 'Left Ctrl',
    ['b_1027'] = 'Left Ctrl',
    ['b_1002'] = 'Tab',
    ['b_1014'] = 'Right Ctrl',
    ['b_137'] = 'Numpad1',
    ['b_138'] = 'Numpad2',
    ['b_139'] = 'Numpad3',
    ['b_140'] = 'Numpad4',
    ['b_142'] = 'Numpad6',
    ['b_144'] = 'Numpad8',
    ['b_141'] = 'Numpad5',
    ['b_143'] = 'Numpad7',
    ['b_145'] = 'Numpad9',
    ['b_200'] = 'Insert',
    ['b_1012'] = 'CapsLock',
    ['b_170'] = 'F1',
    ['b_171'] = 'F2',
    ['b_172'] = 'F3',
    ['b_173'] = 'F4',
    ['b_174'] = 'F5',
    ['b_175'] = 'F6',
    ['b_176'] = 'F7',
    ['b_177'] = 'F8',
    ['b_178'] = 'F9',
    ['b_179'] = 'F10',
    ['b_180'] = 'F11',
    ['b_181'] = 'F12',
    ['b_194'] = 'ArrowUp',
    ['b_195'] = 'ArrowDown',
    ['b_196'] = 'ArrowLeft',
    ['b_197'] = 'ArrowRight',
    ['b_1003'] = 'Enter',
    ['b_1004'] = 'Backspace',
    ['b_198'] = 'Delete',
    ['b_199'] = 'Escape',
    ['b_203'] = 'Escape',
    ['b_1009'] = 'PageUp',
    ['b_1010'] = 'PageDown',
    ['b_1008'] = 'Home',
    ['b_132'] = 'NumpadDot',
    ['b_131'] = 'NumpadAdd',
    ['b_130'] = 'NumpadSubstract',
    ['b_211'] = 'Insert',
    ['b_210'] = 'Delete',
    ['b_212'] = 'End',
    ['b_1055'] = 'Home',
    ['b_1056'] = 'PageUp',
    ['b_133'] = 'NumpadDivide',
    ['b_134'] = 'NumpadMultiply',
    ['b_135'] = 'NumpadEnter',
    ['b_136'] = 'Numpad0',
    ['b_146'] = 'NumpadEqual',
    ['b_182'] = 'F13',
    ['b_183'] = 'F14',
    ['b_184'] = 'F15',
    ['b_185'] = 'F16',
    ['b_186'] = 'F17',
    ['b_187'] = 'F18',
    ['b_188'] = 'F19',
    ['b_189'] = 'F20',
    ['b_190'] = 'F21',
    ['b_191'] = 'F22',
    ['b_192'] = 'F23',
    ['b_193'] = 'F24',
    ['b_201'] = 'End',
    ['b_202'] = 'Delete',
    ['b_204'] = 'End',
    ['b_1001'] = 'ShiftRight',
    ['b_1005'] = 'PrintScreen',
    ['b_1006'] = 'ScrollLock',
    ['b_1007'] = 'Pause',
    ['b_1011'] = 'NumLock',
    ['b_1016'] = 'AltRight',
    ['b_1017'] = 'ContextMenu',
    ['b_1018'] = 'MetaLeft',
    ['b_1019'] = 'MetaRight',
    ['b_1020'] = 'PrintScreen',
    ['b_1021'] = 'ScrollLock',
    ['b_1022'] = 'Home',
    ['b_1023'] = 'PageUp',
    ['b_1024'] = 'PageDown',
    ['b_1025'] = 'NumLock',
    ['b_1026'] = 'CapsLock',
    ['b_1028'] = 'Right Ctrl',
    ['b_1072'] = 'ShiftLeft',
    ['b_1073'] = 'ShiftRight',
    ['b_1074'] = 'AltLeft',
    ['b_1075'] = 'AltRight'
}

function SEED.TranslateControlInstructionalButton(bind)
    if string.sub(bind, 1, 2) == "t_" then
        return string.sub(bind, 3)
    end

    local translatedKey = specialKeyCodes[bind]
    if not translatedKey then
        return bind
    end

    return translatedKey
end

local padButtons <const> = {
    [24] = 'rt', [25] = 'lt',
    [187] = 'dpad_down', [188] = 'dpad_up', [189] = 'dpad_left', [190] = 'dpad_right',
    [199] = 'start',
    [201] = 'a', [202] = 'b', [203] = 'x', [204] = 'y',
    [205] = 'lb', [206] = 'rb', [207] = 'lt', [208] = 'rt',
    [209] = 'ls', [210] = 'rs',
    [217] = 'select'
}

local padGlyphButtons <const> = {
    ['b_4'] = 'dpad_up', ['b_5'] = 'dpad_down', ['b_6'] = 'dpad_left', ['b_7'] = 'dpad_right',
    ['b_12'] = 'stick_l_up', ['b_13'] = 'stick_l_down', ['b_14'] = 'stick_l_left', ['b_15'] = 'stick_l_right',
    ['b_16'] = 'ls', ['b_18'] = 'stick_l_vertical', ['b_19'] = 'stick_l_horizontal',
    ['b_21'] = 'stick_r_up', ['b_22'] = 'stick_r_down', ['b_23'] = 'stick_r_left', ['b_24'] = 'stick_r_right',
    ['b_25'] = 'rs', ['b_27'] = 'stick_r_vertical', ['b_28'] = 'stick_r_horizontal',
    ['b_30'] = 'a', ['b_31'] = 'b', ['b_32'] = 'x', ['b_33'] = 'y',
    ['b_34'] = 'lb', ['b_35'] = 'lt', ['b_36'] = 'rb', ['b_37'] = 'rt',
    ['b_38'] = 'start', ['b_39'] = 'select'
}

function SEED.GetControlPadButton(control, padIndex)
    return padButtons[control] or (IS_GTA5 and padGlyphButtons[GetControlInstructionalButton(padIndex or 0, control, true)]) or nil
end

local controlsHandlers = {}
local lastHandlerId = 0

function SEED.RegisterControlHandler(control, controlId, ignoreDisabled, pressedCb, releasedCb)
    assert(type(control) == 'number', 'SEED.RegisterControlHandler expects control to be a number')
    assert(type(controlId) == 'number', 'SEED.RegisterControlHandler expects controlHash to be a number')
    assert(type(ignoreDisabled) == 'boolean', 'SEED.RegisterControlHandler expects ignoreDisabled to be a boolean')
    assert(pressedCb == nil or type(pressedCb) == 'function', 'SEED.RegisterControlHandler expects pressedCb to be a function if defined')
    assert(releasedCb == nil or type(releasedCb) == 'function', 'SEED.RegisterControlHandler expects releasedCb to be a function if defined')

    local handlerId = lastHandlerId + 1
    controlsHandlers[handlerId] = {
        control = control,
        controlId = controlId,
        ignoreDisabled = ignoreDisabled,
        pressedCb = pressedCb,
        releasedCb = releasedCb
    }

    lastHandlerId = handlerId
    return handlerId
end

function SEED.UnregisterControlHandler(handlerId)
    assert(type(handlerId) == 'number', 'SEED.UnregisterControlHandler expects handlerId to be a number')

    if not controlsHandlers[handlerId] then return end
    controlsHandlers[handlerId] = nil
end

SEED.Thread(function()
    while true do
        Wait(0)

        for _, handler in pairs(controlsHandlers) do
            if handler.pressedCb then
                local controlPressed = handler.ignoreDisabled and IsDisabledControlJustPressed(handler.control, handler.controlId) or IsControlJustPressed(handler.control, handler.controlId)

                if controlPressed then
                    Citizen.CreateThreadNow(handler.pressedCb)
                end
            end

            if handler.releasedCb then
                local controlReleased = handler.ignoreDisabled and IsDisabledControlJustReleased(handler.control, handler.controlId) or IsControlJustReleased(handler.control, handler.controlId)

                if controlReleased then
                    Citizen.CreateThreadNow(handler.releasedCb)
                end
            end
        end
    end
end)
