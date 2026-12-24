--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not MATCH_PROJECT('rp:ninja') then
    return
end

local m = iAm("characters")
local ui = Modules.Get('ui')

local function debugPrint(line)
    return ("[%s] %s"):format(m:GetName(), line)
end

local uiReceivers = {}

function m.IsUiVisible()
    return ui.GetCurrentPage() == 'CharacterCreation_UI'
end

function m.IsUiReady()
    return ui.IsReady()
end

function m.RegisterUiReceiver(action, cb)
    if uiReceivers[action] then
        IO.Warn(debugPrint('Action already registered: ' .. action))
        return
    end

    uiReceivers[action] = cb
end

function m.ToggleCreationUi(visible)
    if visible then
        ui.SetCurrentPage('CharacterCreation_UI')
        ui.frame:Focus(true, true)
    else
        ui.frame:Unfocus()
        ui.SetCurrentPage(nil)
    end
end

ui:On('ready', function()
    ui.frame:on('message', function(msg, cb)
        if not m.IsUiVisible() then
            return
        end

        if not msg or not msg.action then
            return
        end

        IO.Debug(debugPrint("Received message: " .. msg.action))
        local uiMessageCb = uiReceivers[msg.action]
        if uiMessageCb then
            uiMessageCb(msg, cb)
        else
            IO.Debug(debugPrint("No action found for: " .. msg.action))
        end
    end)
end)