--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local ui <const> = Modules.Get('ui')

local MAX_QUEUED <const> = 200

m.UI = m.UI or {}

local handlers = {}

local queue = {}

local mounted = false

local function flush()
    mounted = true

    for i = 1, #queue do
        ui.vueUi:SendMessage(queue[i])
    end

    queue = {}
end

function m.UI.On(event, handler)
    assert(type(event) == 'string', 'event must be a string')
    assert(handlers[event] == nil, ('phone NUI event %s already has a handler'):format(event))
    handlers[event] = handler
end

function m.UI.Send(action, data)
    local message <const> = { action = 'phone', event = action, data = data }

    if mounted then
        ui.vueUi:SendMessage(message)
        return
    end

    if #queue >= MAX_QUEUED then
        table.remove(queue, 1)
    end

    queue[#queue + 1] = message
end

RegisterNUICallback('phone:nui', function(message, cb)
    local event = type(message) == 'table' and message.event

    if type(event) ~= 'string' then
        IO.Warn(('phone:nui: malformed message %s'):format(json.encode(message)))
        return
    end

    if not mounted and ui.vueUi then
        flush()
    end

    local handler = handlers[event]

    if not handler then
        IO.Warn(('phone:nui: no handler for %s'):format(event))
        return
    end

    local ok, err = xpcall(handler, debug.traceback, message.data, cb)

    if not ok then
        IO.Warn(('phone:nui: %s failed: %s'):format(event, err))
    end
end)

local function onVueReady()
    mounted = false
    ui.vueUi:SendMessage({ action = 'phone', event = 'activate' })
end

ui:On('ready', onVueReady)

if ui.IsReady() and ui.vueUi then
    onVueReady()
end

if DEV then
    m.UI.On('devEcho', function(data, cb)
        cb(data)
    end)
end
