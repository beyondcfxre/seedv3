--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ui')

local OWNER <const> = 'radial'
local RELEASE_MS <const> = 150
local HELD_MAX_MS <const> = 3000
local POINTER_RADIUS_CAMERA_DEGREES <const> = 25.0
local POINTER_DEAD_ZONE <const> = 0.3

local LOOK_CONTROLS <const> = { 1, 2, 3, 4, 5, 6, 106, 270, 271, 272, 273 }
local COMBAT_CONTROLS <const> = { 24, 25, 68, 69, 70, 91, 92, 114, 140, 141, 142, 257, 263, 264, 331 }
local DRIVE_CONTROLS <const> = {
    rageE.Controls.INPUT_VEH_MOVE_LR,
    rageE.Controls.INPUT_VEH_MOVE_UD,
    rageE.Controls.INPUT_VEH_MOVE_LEFT_ONLY,
    rageE.Controls.INPUT_VEH_MOVE_RIGHT_ONLY,
    rageE.Controls.INPUT_VEH_ACCELERATE,
    rageE.Controls.INPUT_VEH_BRAKE,
    rageE.Controls.INPUT_VEH_HANDBRAKE
}

local function isMouseHeld()
    return IsDisabledControlPressed(0, 24) or IsDisabledControlPressed(0, 25)
        or IsDisabledControlPressed(0, 237) or IsDisabledControlPressed(0, 238)
end

local function disableControls(list)
    for i = 1, #list do
        DisableControlAction(0, list[i], true)
    end
end

local function enableControls(list)
    for i = 1, #list do
        EnableControlAction(0, list[i], true)
    end
end

local onSelect = nil
local settings = nil
local isLocking = false
local hasCursor = false
local closedAt = 0
local pointer = vec2(0.0, 0.0)
local pointedAngle = nil

function m.IsRadialOpen()
    return onSelect ~= nil
end

local function send(action, data)
    data = data or {}
    data.action = action

    m.vueUi:SendMessage(data)
end

local function sendMouse()
    local gain <const> = (GAME.GetMouseCameraSpeed() or 0.0) / POINTER_RADIUS_CAMERA_DEGREES

    pointer = pointer + vec2(GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_LR), GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_UD)) * gain

    local length = #pointer

    if length > 1.0 then
        pointer = pointer / length
    end

    if length > POINTER_DEAD_ZONE then
        local angle = math.atan(pointer.y, pointer.x)

        if angle ~= pointedAngle then
            pointedAngle = angle

            send('radial_point', { angle = angle })
        end
    end

    if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_ATTACK) then
        send('radial_click')
    elseif IsDisabledControlJustPressed(0, rageE.Controls.INPUT_AIM) and not (settings and settings.rightClick == false) then
        send('radial_back')
    end

    local step = (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_NEXT) and 1 or 0)
        - (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_PREV) and 1 or 0)

    if step ~= 0 then
        send('radial_page', { step = step })
    end
end

local function lockControls()
    if isLocking then
        return
    end

    isLocking = true

    m:Thread(function()
        local pauseMenu = Modules.Get('pausemenu')
        local playerId = PlayerId()

        while true do
            if onSelect or GetGameTimer() - closedAt < RELEASE_MS then
                if onSelect and CPlayer().Dead then
                    m.CloseRadial()
                end

                DisablePlayerFiring(playerId, true)
                DisableFrontendThisFrame()
                DisableAllControlActions(0)
                DisableAllControlActions(1)
                DisableAllControlActions(2)
                disableControls(LOOK_CONTROLS)
                GAME.DisableAllAddonControlActions()

                EnableControlAction(0, 30, true)
                EnableControlAction(0, 31, true)
                EnableControlAction(0, 249 , true)

                if onSelect then
                    if settings and settings.sprint then
                        EnableControlAction(0, rageE.Controls.INPUT_SPRINT, true)
                    end

                    if settings and settings.drive then
                        enableControls(DRIVE_CONTROLS)
                    end

                    if settings and settings.keepAddonControl then
                        GAME.EnableAddonControlAction(settings.keepAddonControl)
                    end

                    if pauseMenu then
                        pauseMenu.CaptureMenuKeys()
                    end

                    if IsUsingKeyboard(0) and not hasCursor then
                        sendMouse()
                    end
                end
            elseif isMouseHeld() and GetGameTimer() - closedAt < HELD_MAX_MS then
                DisablePlayerFiring(playerId, true)
                disableControls(COMBAT_CONTROLS)
            else
                break
            end

            Wait(0)
        end

        isLocking = false
    end)
end

local function release()
    local callback, closing = onSelect, settings

    onSelect, settings = nil, nil
    hasCursor = false
    closedAt = GetGameTimer()

    m.vueUi:Unfocus(OWNER)

    return callback, closing
end

function m.OpenRadial(options, callback, radialSettings)
    if onSelect or not m.vueUi then
        return false
    end

    local pages <const> = radialSettings and radialSettings.pages
    local hasPages <const> = type(pages) == 'table' and type(pages[1]) == 'table' and #pages[1] > 0

    if not hasPages and (type(options) ~= 'table' or #options == 0) then
        return false
    end

    onSelect, settings = callback, radialSettings
    pointer, pointedAngle = vec2(0.0, 0.0), nil

    local hasMouse = IsUsingKeyboard(0)

    hasCursor = hasMouse and radialSettings ~= nil and radialSettings.cursor == true

    send('radial_aim', { gamepad = not hasMouse })
    send('radial_open', {
        options = options,
        pages = radialSettings and radialSettings.pages,
        keys = radialSettings and radialSettings.keys,
        cursor = hasCursor,
        sector = radialSettings and radialSettings.sector,
        item = radialSettings and radialSettings.item,
        actionLabel = radialSettings and radialSettings.onAction and radialSettings.action
    })

    m.vueUi:Focus(hasCursor, true, OWNER)

    if hasCursor then
        SetCursorLocation(0.5, 0.5)
    end

    lockControls()

    return true
end

function m.UpdateRadial(options)
    if not onSelect then
        return
    end

    send('radial_update', { options = options })
end

function m.ReleaseRadial()
    if not onSelect then
        return
    end

    send('radial_release')
end

function m.CloseRadial()
    if not onSelect then
        return
    end

    local _, closing = release()

    send('radial_close')

    if closing and closing.onClosed then
        closing.onClosed()
    end
end

m:On('ready', function()
    m.vueUi:on('message', function(data, cb)
        if data.action == 'radial_select' then
            local callback = release()

            cb({})

            if callback then
                callback(data.id, data.sector)
            end
        elseif data.action == 'radial_drop' then
            local _, closing = release()

            cb({})

            if closing and closing.onDrop then
                closing.onDrop(data.id, data.sector, data.amount)
            end
        elseif data.action == 'radial_action' then
            local _, closing = release()

            cb({})

            if closing and closing.onAction then
                closing.onAction(data.sector)
            end
        elseif data.action == 'radial_closed' then
            local _, closing = release()

            cb({})

            local pauseMenu = Modules.Get('pausemenu')

            if pauseMenu then
                pauseMenu.SwallowEscape()
            end

            if closing and closing.onClosed then
                closing.onClosed(data.sector)
            end
        end
    end)
end)
