--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("warden")
local CFG = m:CFG()

local isWardenLoaded = false

SEED.On('nui:ready', function()
    local frame = SEED.AddFrame('warden-ui', ("%s/html/index.html"):format(m:GetCfxNuiPath()), false)

    frame:on('message', function(data, cb)
        if data.action == 'close' then
            m.ToggleUI(false, nil)
        end

        cb({})
    end)

    m.frame = frame
end)

SEED.On('playerDied', function()
    if not m.frame or not m.frame.visible then
        return
    end

    m.ToggleUI(false, nil)
end)

function m.ToggleUI(toggled, authToken)
    local frame = m.frame
    if toggled == frame.visible then
        return
    end

    if toggled then
        local payload = { action = "toggleUI" }

        if authToken then
            payload.src = CFG.BaseIframeUrl
        end

        frame:SendMessage(payload)
        frame:Show()
        frame:Focus(true, true)

        m:Thread(function()
            while frame and frame.visible do
                DisableAllControlActions(0)
                DisableAllControlActions(1)
                DisableAllControlActions(2)
                GAME.DisableAllAddonControlActions()
                EnableControlAction(0, 249 , true)
                Wait(0)
            end
        end)
    else
        frame:SendMessage({ action = 'forceClose' })
        frame:Hide()
        frame:Unfocus()
    end
end

function m.OpenWarden()
    if not isWardenLoaded then
        m:TriggerServerCallback('getAuthToken', function(authToken)
            if not authToken then
                GAME.Notification('Impossible de se connecter au serveur Warden !')
                return
            end

            isWardenLoaded = true
            m.ToggleUI(true, authToken)
        end)

        return
    end

    m.ToggleUI(true, nil)
end

if DEV then
    m:OnStart(function()
        RegisterCommand('warden', function()
            m.OpenWarden()
        end)
    end)
end