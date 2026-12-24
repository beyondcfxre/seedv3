--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function GTA5.IsPressingAimControl()
    return IsControlPressed(0, 24) or
        IsControlPressed(0, 25) or
        IsControlPressed(0, 68) or
        IsControlPressed(0, 69) or
        IsControlPressed(0, 70) or
        IsControlPressed(0, 91) or
        IsControlPressed(0, 92)
end

local CONTROLS <const> = rageE.Controls

local KEPT_FOR_MOVING <const> = {
    CONTROLS.INPUT_MOVE_LR,
    CONTROLS.INPUT_MOVE_UD,
    CONTROLS.INPUT_VEH_MOVE_LR,
    CONTROLS.INPUT_VEH_MOVE_UD,
    CONTROLS.INPUT_VEH_ACCELERATE,
    CONTROLS.INPUT_VEH_BRAKE,
    CONTROLS.INPUT_VEH_HANDBRAKE,
    CONTROLS.INPUT_VEH_FLY_ROLL_LR,
    CONTROLS.INPUT_VEH_FLY_PITCH_UD,
    CONTROLS.INPUT_VEH_FLY_THROTTLE_UP,
    CONTROLS.INPUT_VEH_FLY_THROTTLE_DOWN,
    CONTROLS.INPUT_VEH_FLY_YAW_LEFT,
    CONTROLS.INPUT_VEH_FLY_YAW_RIGHT,
    CONTROLS.INPUT_PUSH_TO_TALK,
}

function GTA5.KeepPadForMovingOnly()
    DisableAllControlActions(0)

    for i = 1, #KEPT_FOR_MOVING do
        EnableControlAction(0, KEPT_FOR_MOVING[i], true)
    end
end

local UI_PAD_BUTTONS <const> = {
    CONTROLS.INPUT_FRONTEND_ACCEPT, CONTROLS.INPUT_FRONTEND_CANCEL, CONTROLS.INPUT_FRONTEND_X, CONTROLS.INPUT_FRONTEND_Y,
    CONTROLS.INPUT_FRONTEND_LB, CONTROLS.INPUT_FRONTEND_RB, CONTROLS.INPUT_FRONTEND_LT, CONTROLS.INPUT_FRONTEND_RT,
    CONTROLS.INPUT_FRONTEND_SELECT, CONTROLS.INPUT_FRONTEND_PAUSE, CONTROLS.INPUT_FRONTEND_LS, CONTROLS.INPUT_FRONTEND_RS,
    CONTROLS.INPUT_FRONTEND_UP, CONTROLS.INPUT_FRONTEND_DOWN, CONTROLS.INPUT_FRONTEND_LEFT, CONTROLS.INPUT_FRONTEND_RIGHT,
}

local UI_PAD_AXES <const> = {
    CONTROLS.INPUT_FRONTEND_AXIS_X, CONTROLS.INPUT_FRONTEND_AXIS_Y,
    CONTROLS.INPUT_FRONTEND_RIGHT_AXIS_X, CONTROLS.INPUT_FRONTEND_RIGHT_AXIS_Y,
}

local UI_PAD_TRIGGERS <const> = { CONTROLS.INPUT_FRONTEND_LT, CONTROLS.INPUT_FRONTEND_RT }

local UI_PAD_AXES_AT_REST <const> = { 0, 0, 0, 0 }
local UI_PAD_TRIGGERS_AT_REST <const> = { 0, 0 }

local function toHundredths(value)
    return math.floor(value * 100 + 0.5) / 100
end

function GTA5.ReadPadForUi()
    if IsUsingKeyboard(0) then
        return false, 0, UI_PAD_AXES_AT_REST, UI_PAD_TRIGGERS_AT_REST
    end

    local buttons = 0

    for i = 1, #UI_PAD_BUTTONS do
        if IsDisabledControlPressed(2, UI_PAD_BUTTONS[i]) then
            buttons = buttons | (1 << (i - 1))
        end
    end

    local axes = {}

    for i = 1, #UI_PAD_AXES do
        axes[i] = toHundredths(GetDisabledControlNormal(2, UI_PAD_AXES[i]))
    end

    local triggers = {}

    for i = 1, #UI_PAD_TRIGGERS do
        triggers[i] = toHundredths(GetDisabledControlNormal(2, UI_PAD_TRIGGERS[i]))
    end

    return true, buttons, axes, triggers
end

local SHORTCUTS_CONTROL <const> = CONTROLS.INPUT_FRONTEND_RIGHT

local FACE_CONTROLS <const> = {
    a = CONTROLS.INPUT_FRONTEND_ACCEPT,
    b = CONTROLS.INPUT_FRONTEND_CANCEL,
    x = CONTROLS.INPUT_FRONTEND_X,
    y = CONTROLS.INPUT_FRONTEND_Y,
}

local KEPT_WITH_SHORTCUTS <const> = { CONTROLS.INPUT_LOOK_LR, CONTROLS.INPUT_LOOK_UD }

local KEPT_FOR_TAP <const> = { CONTROLS.INPUT_CONTEXT, CONTROLS.INPUT_VEH_HEADLIGHT }

local SHORTCUTS_HINTS_DELAY_MS <const> = 250

local padShortcuts = {}

function GTA5.RegisterPadShortcut(button, label, onPress, canUse)
    assert(FACE_CONTROLS[button], 'GTA5.RegisterPadShortcut expects a face button: a, b, x or y')

    padShortcuts[#padShortcuts + 1] = { button = button, label = label, onPress = onPress, canUse = canUse }
end

local function shortcutsMayOpen()
    return not IsUsingKeyboard(0)
        and not IsPauseMenuActive()
        and not SEED.IsAnyFrameFocused()
        and not SEED.Classes.xMenu.IsAnyMenuOpened()
        and not CPlayer().Dead
end

local function isUsable(shortcut)
    return shortcut.canUse == nil or shortcut.canUse()
end

local shortcutHints = nil
local shortcutHintsSignature = nil

local function showShortcutHints()
    local entries, signature = {}, {}

    for i = 1, #padShortcuts do
        local shortcut = padShortcuts[i]

        if isUsable(shortcut) then
            local label = type(shortcut.label) == 'function' and shortcut.label() or shortcut.label

            entries[#entries + 1] = { label, { pad = shortcut.button } }
            signature[#signature + 1] = shortcut.button .. label
        end
    end

    shortcutHints = shortcutHints or Modules.Get('ui').Hints.New()

    local joined <const> = table.concat(signature, '\n')

    if joined ~= shortcutHintsSignature then
        shortcutHintsSignature = joined
        shortcutHints:Set(entries)
    end

    shortcutHints:Show(#entries > 0)
end

SEED.RegisterControlHandler(0, SHORTCUTS_CONTROL, false, function()
    if #padShortcuts == 0 or not shortcutsMayOpen() then
        return
    end

    local pressedAt <const> = GetGameTimer()
    local tap = true

    Wait(0)

    while IsDisabledControlPressed(0, SHORTCUTS_CONTROL) and shortcutsMayOpen() do
        GTA5.KeepPadForMovingOnly()

        for i = 1, #KEPT_WITH_SHORTCUTS do
            EnableControlAction(0, KEPT_WITH_SHORTCUTS[i], true)
        end

        for i = 1, #padShortcuts do
            local shortcut = padShortcuts[i]

            if IsDisabledControlJustPressed(0, FACE_CONTROLS[shortcut.button]) and isUsable(shortcut) then
                tap = false
                shortcut.onPress()
            end
        end

        if GetGameTimer() - pressedAt >= SHORTCUTS_HINTS_DELAY_MS then
            tap = false
            showShortcutHints()
        end

        if tap then
            for i = 1, #KEPT_FOR_TAP do
                EnableControlAction(0, KEPT_FOR_TAP[i], true)
            end
        end

        Wait(0)
    end

    if shortcutHints then
        shortcutHints:Hide()
    end
end)

local function isCharacterSelectorActive()
    local characters = Modules.Get('characters')
    return characters and characters.characterSelectorActive
end

local addonControlActions = {}
local addonControlActionsList = {}

local flaggedAddonControls, flaggedAddonControlsLen = {}, 0

local function markAddonControlFlagged(addonControl)
    if not addonControl.flagged then
        addonControl.flagged = true
        flaggedAddonControlsLen = flaggedAddonControlsLen + 1
        flaggedAddonControls[flaggedAddonControlsLen] = addonControl
    end
end

function GTA5.DisableAllAddonControlActions(group)
    for i = 1, #addonControlActionsList do
        local addonControlActionList = addonControlActionsList[i]
        if group ~= nil and addonControlActionList.group ~= group then
            goto skip
        end

        addonControlActionList.disabled = Utils.FlagNextFrame(addonControlActionList.disabled, true)
        markAddonControlFlagged(addonControlActionList)
        ::skip::
    end
end

function GTA5.EnableAddonControlAction(id)
    local addonControl = addonControlActions[id]
    if not addonControl then
        return
    end

    addonControl.forceEnable = Utils.FlagNextFrame(addonControl.forceEnable, true)
    markAddonControlFlagged(addonControl)
end

function GTA5.DisableAddonControlAction(id)
    local addonControl = addonControlActions[id]
    if not addonControl then
        return
    end

    addonControl.disabled = Utils.FlagNextFrame(addonControl.disabled, true)
    markAddonControlFlagged(addonControl)
end

function GTA5.GetAddonControlIdsSharingKey(id)
    local ids <const> = {}
    local key <const> = GetControlInstructionalButton(2, GTA5.GetControlHashBinding(id), true)

    if key ~= '' then
        for otherId in pairs(addonControlActions) do
            if otherId ~= id and GetControlInstructionalButton(2, GTA5.GetControlHashBinding(otherId), true) == key then
                ids[#ids + 1] = otherId
            end
        end
    end

    return ids
end

SEED.Thread(function()
    while true do
        local i = 1

        while i <= flaggedAddonControlsLen do
            local addonControl = flaggedAddonControls[i]
            addonControl.disabled = Utils.FlagThisFrame(addonControl.disabled)
            addonControl.forceEnable = Utils.FlagThisFrame(addonControl.forceEnable)

            if addonControl.disabled == nil and addonControl.forceEnable == nil then
                addonControl.flagged = nil
                flaggedAddonControls[i] = flaggedAddonControls[flaggedAddonControlsLen]
                flaggedAddonControls[flaggedAddonControlsLen] = nil
                flaggedAddonControlsLen = flaggedAddonControlsLen - 1
            else
                i = i + 1
            end
        end

        Wait(0)
    end
end)

local function blockedReason(addonControl)
    if addonControl.forceEnable then
        return nil
    end

    if Utils.IsFlagThisFrame(addonControl.disabled) then
        return 'disabled'
    end

    if isCharacterSelectorActive() then
        return 'character selector'
    end

    return nil
end

function GTA5.CanUseAddonControl(id, opts)
    local addonControl = addonControlActions[id]

    return addonControl ~= nil and blockedReason(addonControl) == nil and (opts ~= nil and opts.dead == true or not CPlayer().Dead)
end

function GTA5.DescribeControls()
    local rows <const> = {}

    for i = 1, #addonControlActionsList do
        rows[i] = addonControlActionsList[i]:Describe()
    end

    return rows
end

local addonControlPresses = {}

local addonControlByHash = {}

local PAD_INPUT_BUTTONS <const> = {
    RDOWN_INDEX = 'a', RDOWN = 'a',
    RRIGHT_INDEX = 'b', RRIGHT = 'b',
    RLEFT_INDEX = 'x', RLEFT = 'x',
    RUP_INDEX = 'y', RUP = 'y',
    L1_INDEX = 'lb', L1 = 'lb',
    R1_INDEX = 'rb', R1 = 'rb',
    L2_INDEX = 'lt', L2 = 'lt',
    R2_INDEX = 'rt', R2 = 'rt',
    L3_INDEX = 'ls', L3 = 'ls',
    R3_INDEX = 'rs', R3 = 'rs',
    LUP_INDEX = 'dpad_up', LUP = 'dpad_up',
    LDOWN_INDEX = 'dpad_down', LDOWN = 'dpad_down',
    LLEFT_INDEX = 'dpad_left', LLEFT = 'dpad_left',
    LRIGHT_INDEX = 'dpad_right', LRIGHT = 'dpad_right',
    START_INDEX = 'start', START = 'start',
    SELECT_INDEX = 'select', SELECT = 'select',
    TOUCH_INDEX = 'select', TOUCH = 'select',
}

local FIVEM_KEY_LABELS <const> = {
    BACK = 'BACKSPACE',
    RETURN = 'ENTER',
    SPACE = 'SPACE',
    TAB = 'TAB',
    ESCAPE = 'ESC',
    DELETE = 'DEL',
    INSERT = 'INSERT',
    HOME = 'HOME',
    END = 'END',
    PRIOR = 'PAGE UP',
    PAGEUP = 'PAGE UP',
    NEXT = 'PAGE DOWN',
    PAGEDOWN = 'PAGE DOWN',
    UP = '↑',
    DOWN = '↓',
    LEFT = '←',
    RIGHT = '→',
    LSHIFT = 'SHIFT',
    RSHIFT = 'R SHIFT',
    LCONTROL = 'CTRL',
    RCONTROL = 'R CTRL',
    LMENU = 'ALT',
    RMENU = 'ALT GR',
    CAPITAL = 'CAPS LOCK',
    NUMLOCK = 'NUM LOCK',
    SCROLL = 'SCROLL LOCK',
    SNAPSHOT = 'PRINT SCREEN',
    SYSRQ = 'PRINT SCREEN',
    PAUSE = 'PAUSE',
    LWIN = 'WIN',
    RWIN = 'R WIN',
    APPS = 'MENU',
    NUMPAD0 = 'NUM 0',
    NUMPAD1 = 'NUM 1',
    NUMPAD2 = 'NUM 2',
    NUMPAD3 = 'NUM 3',
    NUMPAD4 = 'NUM 4',
    NUMPAD5 = 'NUM 5',
    NUMPAD6 = 'NUM 6',
    NUMPAD7 = 'NUM 7',
    NUMPAD8 = 'NUM 8',
    NUMPAD9 = 'NUM 9',
    ADD = 'NUM +',
    SUBTRACT = 'NUM -',
    MULTIPLY = 'NUM *',
    DIVIDE = 'NUM /',
    DECIMAL = 'NUM .',
    NUMPADEQUALS = 'NUM =',
    NUMPADENTER = 'NUM ENTER',
    MOUSE_LEFT = 'LMB',
    MOUSE_RIGHT = 'RMB',
    MOUSE_MIDDLE = 'MMB',
    MOUSE_EXTRABTN1 = 'MOUSE 4',
    MOUSE_EXTRABTN2 = 'MOUSE 5',
    MOUSE_EXTRABTN3 = 'MOUSE 6',
    MOUSE_EXTRABTN4 = 'MOUSE 7',
    MOUSE_EXTRABTN5 = 'MOUSE 8',
    IOM_WHEEL_UP = 'WHEEL ↑',
    IOM_WHEEL_DOWN = 'WHEEL ↓',
}

function SEED.RegisterControl(id, name, input, options)
    local control = addonControlActions[id]
    local key <const> = type(input) == 'string' and { 'keyboard', input } or input

    if control then
        if (name and name ~= control.name) or (key and (tostring(key[1]):lower() ~= control.key[1]:lower() or tostring(key[2]):lower() ~= control.key[2]:lower())) then
            IO.Warn(('RegisterControl(%s): already registered as "%s" on %s, the second registration (%s) is ignored'):format(id, control.name, control.key[2], tostring(name)))
        end

        return control
    end

    assert(name and key, ('SEED.RegisterControl(%s): a control needs its name and its key the first time'):format(id))

    options = options or {}

    local pad <const> = options.pad and (type(options.pad) == 'string' and { 'PAD_ANALOGBUTTON', options.pad } or options.pad) or nil

    control = SEED.Classes.CControl(id, name, key, pad, options.group == nil and E.AddonControlGroups.DEFAULT or options.group, options.game)
    addonControlActions[id] = control
    addonControlActionsList[#addonControlActionsList + 1] = control
    markAddonControlFlagged(control)

    local function press()
        local reason <const> = blockedReason(control)

        if reason then
            control.blocked, control.blockedAt = reason, GetGameTimer()

            return
        end

        control:_press()
    end

    local function release()
        control:_release(blockedReason(control) == nil)
    end

    RegisterCommand(('+seed_%s'):format(id), press, false)
    RegisterCommand(('-seed_%s'):format(id), release, false)
    TriggerEvent('chat:removeSuggestion', ('/+seed_%s'):format(id))
    TriggerEvent('chat:removeSuggestion', ('/-seed_%s'):format(id))

    RegisterKeyMapping(('+seed_%s'):format(id), name, key[1], key[2])

    if pad then
        RegisterKeyMapping(('~!+seed_%s'):format(id), name, pad[1], pad[2])
    end

    local controlHash <const> = GTA5.GetControlHashBinding(id)
    addonControlByHash[controlHash] = control
    addonControlPresses[controlHash] = function()
        press()
        release()
    end

    return control
end

function SEED.GetControl(id)
    local control <const> = addonControlActions[id]

    if not control then
        error(("no control '%s' (registered: a typo, or its module has not started)"):format(tostring(id)), 2)
    end

    return control
end

function SEED.FindControl(id)
    return addonControlActions[id]
end

function GTA5.GetAddonControlPress(hash)
    return addonControlPresses[hash]
end

function GTA5.GetAddonControlSecondary(hash)
    if type(hash) ~= 'number' then
        return nil
    end

    local control <const> = addonControlByHash[hash] or addonControlByHash[hash & 0xFFFFFFFF]
    local sec <const> = control and control.pad or nil

    if not sec or not sec[1] or not sec[2] then
        return nil
    end

    local mapper <const> = tostring(sec[1]):upper()
    local key <const> = tostring(sec[2]):upper()

    if mapper == 'PAD_ANALOGBUTTON' or mapper == 'PAD_DIGITALBUTTON' then
        local padButton <const> = PAD_INPUT_BUTTONS[key]
        return padButton and { padButton = padButton } or nil
    end

    return { text = FIVEM_KEY_LABELS[key] or key }
end

function GTA5.GetControlHashBinding(id)
    local hash = ujoaat(GetHashKey(('+seed_%s'):format(id)))
    return hash | 0x80000000
end

SEED.RegisterControl('context_primary', 'Action contextuelle / Utiliser', 'e', { pad = 'LRIGHT_INDEX', game = { rageE.Controls.INPUT_PICKUP, rageE.Controls.INPUT_TALK, rageE.Controls.INPUT_CONTEXT } })
SEED.RegisterControl('context_secondary', 'Action contextuelle secondaire', 'g', { pad = 'LLEFT_INDEX', game = { rageE.Controls.INPUT_DETONATE, rageE.Controls.INPUT_THROW_GRENADE } })

SEED.RegisterControl('focus_cursor', 'Curseur / Mode focus', 'LMENU')

local PROFILE_MOUSE_ON_FOOT_SCALE <const> = 754
local MOUSE_ON_FOOT_SCALE_MAX <const> = 200

local MOUSE_ON_FOOT_SCALE_DEFAULT <const> = 50
local MOUSE_ON_FOOT_SCALE_OFFSET <const> = 60

local MOUSE_CAMERA_DEGREES_AT_DEFAULT <const> = 7.6

function GTA5.GetMouseSensitivity()
    if not IsUsingKeyboard(0) then
        return 1.0
    end

    local slider = Utils.Math.LimitWithinRange(GetProfileSetting(PROFILE_MOUSE_ON_FOOT_SCALE), 0, MOUSE_ON_FOOT_SCALE_MAX)

    return (slider + MOUSE_ON_FOOT_SCALE_OFFSET) / (MOUSE_ON_FOOT_SCALE_DEFAULT + MOUSE_ON_FOOT_SCALE_OFFSET)
end

function GTA5.GetMouseCameraSpeed()
    if not IsUsingKeyboard(0) then
        return nil
    end

    return MOUSE_CAMERA_DEGREES_AT_DEFAULT * GTA5.GetMouseSensitivity()
end

local GIZMO_LOCK_EPSILON <const> = 0.0001
local GIZMO_MODE_COMMANDS <const> = { translation = 'gizmoTranslation', rotation = 'gizmoRotation', scale = 'gizmoScale' }
local GIZMO_MODE_GUARDS <const> = {
    { mode = 'translation', guard = 'seedGizmoTranslation', label = i18n('core_gizmo_lock_translation'), key = 'T' },
    { mode = 'rotation', guard = 'seedGizmoRotation', label = i18n('core_gizmo_lock_rotation'), key = 'R' },
    { mode = 'scale', guard = 'seedGizmoScale', label = i18n('core_gizmo_lock_scale'), key = 'G' },
}

local activeGizmoCount = 0

local gizmoLockGetter = nil

local gizmoModePressed = nil
local gizmoEngineMode = 'translation'
local gizmoEngineLocal = false
local gizmoWantLocal = false
local gizmoLocalPressed = false

function GTA5.SetGizmoLocal(enabled)
    gizmoWantLocal = enabled
end

local function syncGizmoLocal()
    if gizmoLocalPressed then
        ExecuteCommand('-gizmoLocal')
        gizmoLocalPressed = false
        return
    end

    if gizmoWantLocal ~= gizmoEngineLocal then
        ExecuteCommand('+gizmoLocal')
        gizmoLocalPressed = true
        gizmoEngineLocal = gizmoWantLocal
    end
end

function GTA5.ReleaseGizmoMode()
    if not gizmoModePressed then
        return
    end

    ExecuteCommand('-' .. gizmoModePressed)
    gizmoModePressed = nil
end

function GTA5.PressGizmoMode(mode)
    local command = GIZMO_MODE_COMMANDS[mode]
    if not command then
        return
    end

    GTA5.ReleaseGizmoMode()

    gizmoModePressed = command
    gizmoEngineMode = mode
    ExecuteCommand('+' .. command)
end

function GTA5.SyncGizmoModeToLock()
    syncGizmoLocal()
    GTA5.ReleaseGizmoMode()

    local lock = gizmoLockGetter and gizmoLockGetter()
    if lock and lock ~= gizmoEngineMode then
        GTA5.PressGizmoMode(lock)
    end
end


local cursorModeCount = 0
local nativeCursorEntered = false
local pendingLeaveGen = 0
local pendingCursorLeave = false

local function isCursorMouseButtonPressed()
    return IsDisabledControlPressed(0, 24) or IsControlPressed(0, 24)
        or IsDisabledControlPressed(0, 25) or IsControlPressed(0, 25)
        or IsDisabledControlPressed(0, 348) or IsControlPressed(0, 348)
end

function GTA5.GetCursorModeState()
    return cursorModeCount, nativeCursorEntered, pendingCursorLeave
end

function GTA5.EnterCursorMode()
    cursorModeCount = cursorModeCount + 1
    pendingLeaveGen = pendingLeaveGen + 1
    pendingCursorLeave = false

    if not nativeCursorEntered then
        nativeCursorEntered = true
        EnterCursorMode()
    end
end

function GTA5.LeaveCursorMode(immediate)
    if cursorModeCount <= 0 then
        return
    end

    cursorModeCount = cursorModeCount - 1
    if cursorModeCount > 0 or not nativeCursorEntered then
        return
    end

    if not immediate and isCursorMouseButtonPressed() then
        pendingLeaveGen = pendingLeaveGen + 1
        local gen <const> = pendingLeaveGen
        pendingCursorLeave = true

        SEED.Thread(function()
            local deadline = GetGameTimer() + 500
            while pendingLeaveGen == gen and cursorModeCount == 0 and GetGameTimer() < deadline and isCursorMouseButtonPressed() do
                Wait(0)
            end

            if pendingLeaveGen == gen and cursorModeCount == 0 and nativeCursorEntered then
                pendingCursorLeave = false
                nativeCursorEntered = false
                LeaveCursorMode()
            end
        end)
        return
    end

    pendingLeaveGen = pendingLeaveGen + 1
    pendingCursorLeave = false
    nativeCursorEntered = false
    LeaveCursorMode()
end

function GTA5.ResetCursorMode()
    local refsFreed = cursorModeCount
    local wasEntered = nativeCursorEntered

    cursorModeCount = 0
    pendingLeaveGen = pendingLeaveGen + 1
    pendingCursorLeave = false
    nativeCursorEntered = false

    if wasEntered then
        LeaveCursorMode()
    end

    return refsFreed, wasEntered
end

function GTA5.IsGizmoActive()
    return activeGizmoCount > 0
end

local function makeMatrix(forward, right, up, at)
    local view = DataView.ArrayBuffer(60)

    view:SetFloat32(0, right[1])
        :SetFloat32(4, right[2])
        :SetFloat32(8, right[3])
        :SetFloat32(12, 0)
        :SetFloat32(16, forward[1])
        :SetFloat32(20, forward[2])
        :SetFloat32(24, forward[3])
        :SetFloat32(28, 0)
        :SetFloat32(32, up[1])
        :SetFloat32(36, up[2])
        :SetFloat32(40, up[3])
        :SetFloat32(44, 0)
        :SetFloat32(48, at[1])
        :SetFloat32(52, at[2])
        :SetFloat32(56, at[3])
        :SetFloat32(60, 1)

    return view
end

local function lockGizmoChange(lock, reference, rt, fw, up, at)
    if lock == 'translation' then
        if #(at - reference.at) < GIZMO_LOCK_EPSILON then
            return nil
        end

        return reference.rt, reference.fw, reference.up, at
    end

    if lock == 'rotation' then
        if #(fw - reference.fw) < GIZMO_LOCK_EPSILON and #(up - reference.up) < GIZMO_LOCK_EPSILON then
            return nil
        end

        return rt, fw, up, reference.at
    end

    return rt, fw, up, at
end

function GTA5.StartGizmo(target, changeCb, getRefMatrix, getLock)
    local gizmoEnabled = true
    local stopHandled = false

    local isTargetCoords = type(target) == 'vector3'
    activeGizmoCount = activeGizmoCount + 1

    if getLock then
        gizmoLockGetter = getLock
    end

    local function releaseLock()
        if getLock and gizmoLockGetter == getLock then
            gizmoLockGetter = nil
        end
    end

    local function cleanupGizmo(immediate)
        if stopHandled then
            return
        end

        stopHandled = true
        gizmoEnabled = false
        releaseLock()
        activeGizmoCount = math.max(0, activeGizmoCount - 1)
        GTA5.LeaveCursorMode(immediate)

        if not isTargetCoords and DoesEntityExist(target) then
            SetEntityDrawOutline(target, false)
        end

        ResetEntityDrawOutlineRenderTechnique()
        SetEntityDrawOutlineColor(255, 0, 255, 255)
    end

    GTA5.EnterCursorMode()

    if not isTargetCoords then
        ResetEntityDrawOutlineRenderTechnique()
        SetEntityDrawOutlineColor(255, 0, 255, 255)
        SetEntityDrawOutline(target, true)
    end

    SEED.Thread(function()
        local reference = {}

        local ok, err = xpcall(function()
            while gizmoEnabled do
                Wait(0)

                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                SEED.GetControl('context_secondary'):DisableGameActionThisFrame()
                DisableControlAction(0, 140, true)
                DisableControlAction(0, 245, true)

                DisablePlayerFiring(PlayerId(), true)

                if getRefMatrix then
                    reference.fw, reference.rt, reference.up, reference.at = getRefMatrix()
                elseif isTargetCoords then
                    reference.fw, reference.rt, reference.up, reference.at = vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0), target
                else
                    reference.fw, reference.rt, reference.up, reference.at = GetEntityMatrix(target)
                end

                local matrixBuffer = makeMatrix(reference.fw, reference.rt, reference.up, reference.at)
                local matrixModified = Citizen.InvokeNative(0xEB2EDCA2, matrixBuffer:Buffer(), 'Editor1', Citizen.ReturnResultAnyway())

                if matrixModified then
                    local rt = vec3(matrixBuffer:GetFloat32(0), matrixBuffer:GetFloat32(4), matrixBuffer:GetFloat32(8))
                    local fw = vec3(matrixBuffer:GetFloat32(16), matrixBuffer:GetFloat32(20), matrixBuffer:GetFloat32(24))
                    local up = vec3(matrixBuffer:GetFloat32(32), matrixBuffer:GetFloat32(36), matrixBuffer:GetFloat32(40))
                    local at = vec3(matrixBuffer:GetFloat32(48), matrixBuffer:GetFloat32(52), matrixBuffer:GetFloat32(56))

                    rt, fw, up, at = lockGizmoChange(getLock and getLock(), reference, rt, fw, up, at)

                    if at and changeCb then
                        changeCb(rt, fw, up, at)
                    end

                    if at and isTargetCoords then
                        target = at
                    end
                end

                if not isTargetCoords and not DoesEntityExist(target) then
                    break
                end
            end
        end, debug.traceback)

        if not ok then
            Citizen.Trace(('^1SCRIPT ERROR in StartGizmo: %s^7\n'):format(tostring(err)))
        end

        cleanupGizmo(false)
    end)

    return function(immediate)
        cleanupGizmo(immediate)
        return target
    end
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    activeGizmoCount = 0
    GTA5.ResetCursorMode()
end)

RegisterKeyMapping('+gizmoSelect', i18n('core_gizmo_select'), 'MOUSE_BUTTON', 'MOUSE_LEFT')
RegisterKeyMapping('+gizmoTranslation', i18n('core_gizmo_mode_translation'), 'keyboard', 'T')
RegisterKeyMapping('+gizmoRotation', i18n('core_gizmo_mode_rotation'), 'keyboard', 'R')
RegisterKeyMapping('+gizmoScale', i18n('core_gizmo_mode_scale'), 'keyboard', 'G')

RegisterCommand('+seedGizmoSync', GTA5.SyncGizmoModeToLock, false)
RegisterCommand('-seedGizmoSync', GTA5.SyncGizmoModeToLock, false)
TriggerEvent('chat:removeSuggestion', '/+seedGizmoSync')
TriggerEvent('chat:removeSuggestion', '/-seedGizmoSync')
RegisterKeyMapping('+seedGizmoSync', i18n('core_gizmo_sync'), 'MOUSE_BUTTON', 'MOUSE_LEFT')

for _, entry in ipairs(GIZMO_MODE_GUARDS) do
    RegisterCommand('+' .. entry.guard, function()
        local lock = gizmoLockGetter and gizmoLockGetter()
        if not lock or lock == entry.mode then
            gizmoEngineMode = entry.mode
            return
        end

        ExecuteCommand('-' .. GIZMO_MODE_COMMANDS[entry.mode])
        GTA5.PressGizmoMode(lock)
    end, false)

    RegisterCommand('-' .. entry.guard, function()
        GTA5.ReleaseGizmoMode()
    end, false)

    TriggerEvent('chat:removeSuggestion', '/+' .. entry.guard)
    TriggerEvent('chat:removeSuggestion', '/-' .. entry.guard)

    RegisterKeyMapping('+' .. entry.guard, entry.label, 'keyboard', entry.key)
end
