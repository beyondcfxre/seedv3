--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statistics')

local ui = Modules.Get('ui')

local frame = nil

local function closeFrame()
    if not frame then
        return
    end

    DisplayRadar(true)

    if ui then
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    end

    frame:Hide()
    frame:Unfocus()
end

local function ensureFrame()
    if frame then
        return true
    end

    frame = SEED.AddFrame('statistics', ('%s/ui/dist/index.html'):format(m:GetCfxNuiPath()), false)

    if not frame then
        IO.Warn('statistics : could not create the panel frame')
        return false
    end

    frame:on('message', function(data, cb)
        local action = data.action

        if action == 'close' then
            closeFrame()
            cb({})
        elseif action == 'bootstrap' then
            m:EmitServerCb('bootstrap', function(response)
                cb(response or { error = 'no_response' })
            end)
        elseif action == 'query' then
            m:EmitServerCb('query', function(response)
                cb(response or { error = 'no_response' })
            end, data.request)
        else
            cb({ error = 'unknown_action' })
        end
    end)

    return true
end

function m.Open()
    if not CPlayer.HasPermission('access_statistics') then
        GAME.Notification(i18n('statistics_not_allowed'))
        return
    end

    if not ensureFrame() then
        return
    end

    DisplayRadar(false)

    if ui then
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    end

    frame:Show()
    frame:Focus(true, false)
    frame:SendMessage({ action = 'open' })

    m:Thread(function()
        while frame.visible do
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)
end

SEED.AddCommand('statistics', function()
    m.Open()
end, { help = i18n('statistics_command_help') })
