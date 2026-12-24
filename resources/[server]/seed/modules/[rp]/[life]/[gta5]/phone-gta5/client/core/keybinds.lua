--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local INPUT_PUSH_TO_TALK <const> = 249

local state <const> = m.phoneState

local controlIds = {}

function m.GetKeyControlId(key)
    return controlIds[key]
end

local function isPushToTalkPressed()
    return (m:CFG().DisableFocusTalking and IsDisabledControlPressed(0, INPUT_PUSH_TO_TALK))
        or IsDisabledControlJustReleased(0, INPUT_PUSH_TO_TALK)
end

local waitingForTalk = false

local function toggleFocus()
    if not state.open or waitingForTalk then
        return
    end

    if isPushToTalkPressed() then
        waitingForTalk = true
        while IsDisabledControlPressed(0, INPUT_PUSH_TO_TALK) or IsDisabledControlJustReleased(0, INPUT_PUSH_TO_TALK) do
            Wait(0)
        end
        waitingForTalk = false
    end

    if IsNuiFocused() then
        m.UI.Unfocus()
    else
        m.UI.Focus(m:CFG().KeepInput)
    end
end

local cameraCommands <const> = {
    TakePhoto = 'toggleTaking',
    ToggleFlash = 'toggleFlash',
    LeftMode = 'leftMode',
    RightMode = 'rightMode',
    FlipCamera = 'toggleFlip',
    ExitFullscreen = 'exitFullscreen',
}

local shiftedKeys <const> = {}

for _, bind in pairs(m:CFG().KeyBinds) do
    if bind.Shift and bind.Bind then
        shiftedKeys[bind.Bind] = true
    end
end

local function matchesShift(key)
    local bind <const> = m:CFG().KeyBinds[key]
    local shift <const> = IsDisabledControlPressed(0, rageE.Controls.INPUT_SPRINT)

    if bind.Shift then
        return shift
    end

    return not (shift and shiftedKeys[bind.Bind])
end

local function onKeyPressed(key)
    if IsPauseMenuActive() or not matchesShift(key) then
        return
    end

    if key == 'Open' then
        m.impl.ToggleOpen(not state.open)
    elseif key == 'Focus' then
        toggleFocus()
    elseif key == 'StopSounds' then
        m.UI.Send('stopSounds')
    elseif key == 'AnswerCall' then
        m.UI.Send('usedCommand', 'answer')
    elseif key == 'DeclineCall' then
        m.UI.Send('usedCommand', 'decline')
    elseif cameraCommands[key] then
        m.UI.Send('camera:usedCommand', cameraCommands[key])
    end

    m:Emit('keyPressed', key)
end

for key, bind in pairs(m:CFG().KeyBinds) do
    local command = bind.Command and bind.Command:lower()

    if key == 'Focus' then
        local pressedAt = 0

        controlIds[key] = 'focus_cursor'

        GAME.GetControl('focus_cursor'):on('pressed', function()
            pressedAt = GetGameTimer()
            onKeyPressed(key)
        end, { dead = true }):on('released', function()
            if not IsPauseMenuActive() then
                m:Emit('keyReleased', key, GetGameTimer() - pressedAt)
            end
        end, { dead = true })
    elseif command and bind.Bind then
        local id = 'phone_' .. command
        local mapper = bind.Mapper or 'keyboard'
        local pressedAt = 0

        controlIds[key] = id

        GAME.RegisterControl(id, bind.Description and i18n(bind.Description) or 'no description', { mapper, bind.Bind }, { pad = bind.SecondaryBind and { bind.SecondaryMapper or mapper, bind.SecondaryBind } }):on('pressed', function()
                pressedAt = GetGameTimer()
                onKeyPressed(key)
            end, { dead = true }):on('released', function()
                if not IsPauseMenuActive() then
                    m:Emit('keyReleased', key, GetGameTimer() - pressedAt)
                end
            end, { dead = true })
    elseif command then
        RegisterCommand(command, function()
            onKeyPressed(key)
            Wait(0)
            m:Emit('keyReleased', key, 0)
        end, false)
    end
end

SEED.RegisterControlHandler(0, rageE.Controls.INPUT_PHONE, false, function()
    if state.open or IsUsingKeyboard(0) or IsPauseMenuActive() or SEED.IsAnyFrameFocused() then
        return
    end

    if controlIds.Open and not GAME.CanUseAddonControl(controlIds.Open, { dead = true }) then
        return
    end

    m.impl.ToggleOpen(true)
end)
