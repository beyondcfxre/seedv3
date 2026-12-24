--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local ui = Modules.Get('ui')

m.warns = {}

local UiReceivers = {
    ['adminWarn_hideUI'] = function(_, cb)
        ui.vueUi:Unfocus('adminWarn')
        cb('ok')
    end,

    ['adminWarn_remove'] = function(data, cb)
        m:TriggerServerCallback('removeAccountWarn', function(err)
            if err then
                GAME.Notification(m.Errors[err] or i18n("generic_error"))
                return
            end
        end, data.accountWarnId, data.accountId)
        cb('ok')
    end,

    ['adminWarn_apply'] = function(data, cb)
        m:TriggerServerCallback('applyWarns', function(err)
            if err then
                GAME.Notification(m.Errors[err] or i18n("generic_error"))
                return
            end

            GAME.Notification(i18n("admin_sanction_added"))
        end, data.warnIds, data.note, data.accountId, data.noSanction)
        cb('ok')
    end,
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)

function m.ShowWarnFrame(accountId, accountName, accountWarns)
    ui.vueUi:SendMessage({
        action = 'adminWarn_setInterfaceData',
        data = {
            visible = true,
            accountId = accountId,
            accountName = accountName,
            accountWarns = accountWarns or {},
            warns = m.warns,
        },
    })
    ui.vueUi:Focus(true, false, 'adminWarn')
end
