--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local Errors = m.Errors

local ui = Modules.Get('ui')

local UPLOAD_BPS <const> = 1 * 1000 * 1000

Editor.UiReceivers = {}

local withoutPermission = {}

local pendingReplies = {}
local requestId = IID.NewFactory()

function Editor.WithoutPermission(receiver)
    withoutPermission[receiver] = true

    return receiver
end

local function receive(data, cb)
    local receiver = Editor.UiReceivers[data.action]
    if not receiver then
        return
    end

    if not withoutPermission[receiver] and not CPlayer.HasPermission('manage_world_editor') then
        cb(nil)
        return
    end

    local answered = false
    local ok, err = pcall(receiver, data, function(...)
        answered = true
        cb(...)
    end)

    if not ok then
        IO.Warn(('World editor: NUI %s crashed: %s'):format(data.action, tostring(err)))

        if not answered then
            cb(nil)
        end
    end
end

local function answer(eventName, cb, fn, ...)
    local results = table.pack(pcall(fn, ...))

    if not results[1] then
        IO.Warn(('World editor: NUI reply of %s crashed: %s'):format(eventName, tostring(results[2])))
        cb(nil)
        return
    end

    cb(table.unpack(results, 2, results.n))
end

local function receiverArgs(spec, data)
    local keys = spec.args

    if type(keys) == 'function' then
        return keys(data)
    end

    local args = {}

    for i, key in ipairs(keys or {}) do
        args[i] = data[key]
    end

    return table.unpack(args, 1, keys and #keys or 0)
end

local function firstValue(_, value)
    return value
end

local function emit(eventName, spec, onReply, ...)
    local latent = spec.latent

    if type(latent) == 'function' then
        latent = latent(...)
    end

    if latent then
        m:EmitLatentServerCb(eventName, onReply, UPLOAD_BPS, ...)
    else
        m:EmitServerCb(eventName, onReply, ...)
    end
end

local function replyHandler(eventName, spec, data, cb)
    return function(err, ...)
        if not err then
            answer(eventName, cb, spec.onSuccess or firstValue, data, ...)
            return
        end

        local message = Errors.Text(err)

        if spec.notifyError then
            GAME.Notification(message)
        end

        cb(spec.onError and spec.onError(message) or nil)
    end
end

function Editor.ServerCbReceiver(eventName, spec)
    return function(data, cb)
        emit(eventName, spec, replyHandler(eventName, spec, data, cb), receiverArgs(spec, data))
    end
end

function Editor.LatentCbReceiver(eventName, replyEvent, spec)
    m:OnNet(replyEvent, function(requestId, ...)
        local onReply = pendingReplies[requestId]

        if not onReply then
            return
        end

        pendingReplies[requestId] = nil
        onReply(...)
    end)

    return function(data, cb)
        local lastRequestId = requestId:NextId()
        pendingReplies[lastRequestId] = replyHandler(eventName, spec, data, cb)
        m:EmitServer(eventName, lastRequestId, receiverArgs(spec, data))
    end
end

function Editor.UiError(message)
    return { error = message }
end

function Editor.RecordsOf(value)
    return rawtype(value) == 'table' and value or {}
end

function Editor.NotifyErrors(errors)
    if rawtype(errors) ~= 'table' or #errors == 0 then
        return
    end

    local more = #errors > 1 and (' (+%d)'):format(#errors - 1) or ''
    GAME.Notification(Errors.Text(errors[1]) .. more)
end

function Editor.ErrorsToUi(errors)
    local out = {}

    for i, err in ipairs(Editor.RecordsOf(errors)) do
        out[i] = Errors.Text(err)
    end

    return out
end

function Editor.PeekToUi(peek)
    if peek and rawtype(peek) == 'table' and peek.undo ~= nil then
        peek.undo = Errors.Text(peek.undo)
    end

    return peek
end

function Editor.ToUiValue(value)
    local t = type(value)
    if t == 'vector2' then
        return { x = value.x, y = value.y }
    elseif t == 'vector3' then
        return { x = value.x, y = value.y, z = value.z }
    elseif t == 'vector4' then
        return { x = value.x, y = value.y, z = value.z, w = value.w }
    elseif t == 'table' then
        local out = {}
        for k, v in pairs(value) do
            out[k] = Editor.ToUiValue(v)
        end
        return out
    end

    return value
end

function Editor.SetInterfaceData(data)
    ui.vueUi:SendMessage({
        action = 'worldEditor_setInterfaceData',
        interfaceId = 'worldEditor',
        data = data
    })
end

ui:On('ready', function()
    ui.vueUi:on('message', receive)
end)
