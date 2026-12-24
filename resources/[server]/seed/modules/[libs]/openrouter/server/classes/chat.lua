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

local Roles = m.Enums.Role
local Constants = m.Constants

local Chat = {}
Chat.__index = Chat
Chat.__type = 'OpenRouterChat'

function Chat.new(systemPrompt, options)
    local self = setmetatable({
        messages = {},
        options = options or {},
    }, Chat)

    if systemPrompt and systemPrompt ~= '' then
        self:AddSystem(systemPrompt)
    end

    return self
end

function Chat:Add(role, content, extra)
    if type(content) == 'string' and #content > Constants.MAX_MESSAGE_LENGTH then
        content = content:sub(1, Constants.MAX_MESSAGE_LENGTH)
    end

    local message = { role = role, content = content }

    if type(extra) == 'table' then
        for key, value in pairs(extra) do
            message[key] = value
        end
    end

    self.messages[#self.messages + 1] = message

    while #self.messages > Constants.MAX_MESSAGES do
        local removed = false

        for i = 1, #self.messages do
            if self.messages[i].role ~= Roles.SYSTEM then
                table.remove(self.messages, i)
                removed = true
                break
            end
        end

        if not removed then
            break
        end
    end

    return self
end

function Chat:AddSystem(content)
    return self:Add(Roles.SYSTEM, content)
end

function Chat:AddUser(content)
    return self:Add(Roles.USER, content)
end

function Chat:AddAssistant(content, toolCalls)
    return self:Add(Roles.ASSISTANT, content, toolCalls and { tool_calls = toolCalls } or nil)
end

function Chat:GetMessages()
    return self.messages
end

function Chat:ToPayloadMessages()
    local messages = {}

    for i = 1, #self.messages do
        local message = self.messages[i]
        messages[i] = {
            role = message.role,
            content = message.content,
            tool_calls = message.tool_calls,
            tool_call_id = message.tool_call_id,
            name = message.name,
        }
    end

    return messages
end

function Chat.FromMessages(messages, options)
    local self = setmetatable({ messages = {}, options = options or {} }, Chat)

    for i = 1, #(messages or {}) do
        local message = messages[i]

        if type(message) == 'table' and type(message.role) == 'string' then
            self.messages[#self.messages + 1] = {
                role = message.role,
                content = tostring(message.content or ''),
                tool_calls = message.tool_calls,
                tool_call_id = message.tool_call_id,
                name = message.name,
            }
        end
    end

    return self
end

function Chat:CloneWithUser(content)
    local clone = Chat.FromMessages(self.messages, self.options)
    clone:AddUser(content)
    return clone
end

m.Chat = Chat

return Chat
