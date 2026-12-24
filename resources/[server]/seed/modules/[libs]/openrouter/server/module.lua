--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('openrouter')

if not m then
    return
end

m:Description('OpenRouter API client')
m:Version('1.0.0')

local ApiClient = m.ApiClient
local Chat = m.Chat
local RequestError = m.RequestError

local client = ApiClient.new()

m.client = client

function m.GetClient()
    return client
end

function m.IsAvailable()
    return m.IsConfigured()
end

function m.Complete(messages, options)
    if type(messages) ~= 'table' then
        return nil, RequestError.new(m.Enums.ErrorCode.INVALID_REQUEST, 'messages must be a table')
    end

    return client:ChatCompletionSync(messages, options)
end

function m.CompleteAsync(messages, options, cb)
    if type(messages) ~= 'table' then
        return cb(nil, RequestError.new(m.Enums.ErrorCode.INVALID_REQUEST, 'messages must be a table'))
    end

    client:ChatCompletion(messages, options, cb)
end

function m.Ask(systemPrompt, userPrompt, options)
    local chat = Chat.new(systemPrompt)
    chat:AddUser(userPrompt)

    return m.Complete(chat:ToPayloadMessages(), options)
end

function m.GetGeneration(id)
    return m.Generation.Get(id)
end

function m.ListModels()
    return m.Models.Fetch()
end

exports('isConfigured', m.IsConfigured)
exports('complete', m.Complete)
exports('listModels', m.ListModels)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    if m.IsConfigured() then
        IO.Info('openrouter: client ready')
    else
        IO.Warn('openrouter: seed_openrouterKey is not set, AI features are disabled')
    end
end)
