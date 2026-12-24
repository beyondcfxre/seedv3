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

local ChatCompletion = {}
ChatCompletion.__index = ChatCompletion
ChatCompletion.__type = 'OpenRouterChatCompletion'

function ChatCompletion.new(response)
    local choices = type(response) == 'table' and response.choices or {}
    local choice = choices[1] or {}
    local message = choice.message or {}

    return setmetatable({
        id = response and response.id,
        model = response and response.model,
        content = message.content or '',
        role = message.role or 'assistant',
        reasoning = message.reasoning,
        toolCalls = message.tool_calls,
        finishReason = choice.finish_reason,
        usage = response and response.usage,
        raw = response,
    }, ChatCompletion)
end

function ChatCompletion:GetContent()
    return self.content or ''
end

function ChatCompletion:GetFinishReason()
    return self.finishReason
end

function ChatCompletion:GetUsage()
    return self.usage
end

function ChatCompletion:ToAssistantMessage()
    local message = { role = 'assistant', content = self.content }

    if self.toolCalls then
        message.tool_calls = self.toolCalls
    end

    return message
end

m.ChatCompletion = ChatCompletion

return ChatCompletion
