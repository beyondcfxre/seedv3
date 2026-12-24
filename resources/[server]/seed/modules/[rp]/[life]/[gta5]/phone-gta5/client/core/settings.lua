--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local state <const> = m.phoneState

m.UI.On('finishedSetup', function(settings, cb)
    if state.fetched then
        state.isSetup = true
    end

    local name = type(settings) == 'table' and settings.name or nil

    m.UI.Send('setName', name)
    m.TriggerCallback('setName', nil, name)
    m:EmitServer('phone:togglePhone', state.open)
    m.TriggerCallback('finishedSetup', nil, settings)

    if m:CFG().AutoBackup then
        m.TriggerCallback('backup:createBackup')
    end

    cb('ok')
end)

m.UI.On('setPhoneName', function(name, cb)
    if state.isSetup then
        if state.settings then
            state.settings.name = name
        end

        m.TriggerCallback('setName', nil, name)
    end

    cb('ok')
end)

m.UI.On('setSettings', function(settings, cb)
    cb('ok')

    if not state.fetched then
        IO.Warn('phone setSettings: no phone data yet')
        return
    end

    state.settings = settings
    m.AwaitCallback('setSettings', settings)

    m:Emit('settingsUpdated', settings)
    m.UI.Send('customApp:sendMessage', {
        identifier = 'any',
        message = { type = 'settingsUpdated', action = 'settingsUpdated', settings = settings, data = settings },
    })
end)
