--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local PLAYER_CONTROL <const> = 0

local DANCING_KEYBOARD <const> = {
    [rageE.Controls.INPUT_SCRIPT_RUP] = "INPUT_ENTER",
    [rageE.Controls.INPUT_SCRIPT_RDOWN] = "INPUT_CURSOR_ACCEPT",
    [rageE.Controls.INPUT_SCRIPT_RLEFT] = "INPUT_JUMP",
    [rageE.Controls.INPUT_SCRIPT_RRIGHT] = "INPUT_AIM",
    [rageE.Controls.INPUT_SCRIPT_LB] = "INPUT_FRONTEND_LB",
    [rageE.Controls.INPUT_SCRIPT_RB] = "INPUT_FRONTEND_RB",
    [rageE.Controls.INPUT_SCRIPT_LT] = "INPUT_CURSOR_CANCEL",
    [rageE.Controls.INPUT_SCRIPT_RT] = "INPUT_VEH_HEADLIGHT",
    [rageE.Controls.INPUT_SCRIPT_PAD_UP] = "INPUT_CURSOR_SCROLL_UP",
    [rageE.Controls.INPUT_SCRIPT_PAD_DOWN] = "INPUT_CURSOR_SCROLL_DOWN",
    [rageE.Controls.INPUT_SCRIPT_PAD_LEFT] = "INPUT_SELECT_WEAPON",
}

local WEAPON_WHEEL_CONTROLS <const> = { rageE.Controls.INPUT_WEAPON_WHEEL_NEXT, rageE.Controls.INPUT_WEAPON_WHEEL_PREV, rageE.Controls.INPUT_SELECT_NEXT_WEAPON, rageE.Controls.INPUT_SELECT_PREV_WEAPON }

local function keyboardName(control)
    return IsUsingKeyboard(PLAYER_CONTROL) and DANCING_KEYBOARD[control] or nil
end

local function resolve(control)
    local name = keyboardName(control)

    return name and rageE.Controls[name] or control
end

function m.ScriptControlName(name)
    return keyboardName(rageE.Controls[name]) or name
end

function m.ScriptPressed(control)
    if DEV and state.test then
        return state.test.held[control] == true
    end

    return IsDisabledControlPressed(PLAYER_CONTROL, resolve(control))
end

function m.ScriptJustPressed(control)
    if DEV and state.test then
        return state.test.pressed[control] == true
    end

    return IsDisabledControlJustPressed(PLAYER_CONTROL, resolve(control))
end

function m.ScriptJustReleased(control)
    if DEV and state.test then
        return state.test.released[control] == true
    end

    return IsDisabledControlJustReleased(PLAYER_CONTROL, resolve(control))
end

function m.MoveNormal(control)
    if DEV and state.test then
        return state.test.axis[control] or 0.0
    end

    return GetDisabledControlNormal(PLAYER_CONTROL, control)
end

function m.DisableManualDancingKeys()
    DisableControlAction(PLAYER_CONTROL, rageE.Controls.INPUT_PHONE, true)

    if not IsUsingKeyboard(PLAYER_CONTROL) then
        return
    end

    for _, name in pairs(DANCING_KEYBOARD) do
        DisableControlAction(PLAYER_CONTROL, rageE.Controls[name], true)
    end

    for _, control in ipairs(WEAPON_WHEEL_CONTROLS) do
        DisableControlAction(PLAYER_CONTROL, control, true)
    end
end
