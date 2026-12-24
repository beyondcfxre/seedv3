--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local DisableControlAction <const> = DisableControlAction

local INPUT_FRONTEND_PAUSE_ALTERNATE <const> = 200

local ALWAYS <const> = { 199, 200, 24, 25, 69, 70, 91, 92, 106, 114, 140, 141, 142, 257, 263, 264, 330, 331 }

local WITH_CURSOR <const> = { 1, 2, 245, 14, 15, 16, 17, 37, 50, 99, 115, 180, 181, 198, 241, 242, 261, 262, 85 }

local state <const> = m.phoneState

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local function controlsThread()
    local player = PlayerId()
    local pauseMenu <const> = Modules.Get('pausemenu')

    while state.open do
        Wait(0)

        pauseMenu.CaptureEscape()

        for i = 1, #ALWAYS do
            DisableControlAction(0, ALWAYS[i], true)
        end

        DisablePlayerFiring(player, true)

        if IsNuiFocused() then
            for i = 1, #WITH_CURSOR do
                DisableControlAction(0, WITH_CURSOR[i], true)
            end
        end

        if m.UI.PadDrives() then
            GAME.KeepPadForMovingOnly()
        end
    end

    while IsDisabledControlPressed(0, INPUT_FRONTEND_PAUSE_ALTERNATE) do
        DisableControlAction(0, INPUT_FRONTEND_PAUSE_ALTERNATE, true)
        pauseMenu.CaptureEscape()
        Wait(0)
    end

    if impl('IsCameraOpen') and impl('IsWalkingCamEnabled') then
        local selfie = impl('IsSelfieCam')
        impl('DisableWalkableCam')

        while not state.open do
            Wait(500)
        end

        if impl('IsCameraOpen') then
            impl('SetPhoneAction', 'camera')
            impl('EnableWalkableCam', selfie)
        end
    end
end

SEED.RegisterControlHandler(0, INPUT_FRONTEND_PAUSE_ALTERNATE, true, function()
    if not state.open or IsNuiFocused() or IsPauseMenuActive() then
        return
    end

    if impl('IsCameraFullscreen') then
        m.UI.Send('camera:usedCommand', 'exitFullscreen')

        return
    end

    m.UI.Focus(m:CFG().KeepInput)
    m.UI.Send('stepBack')
end)

m:On('phoneToggled', function(open)
    if open and m:CFG().KeepInput then
        CreateThread(controlsThread)
    end
end)
