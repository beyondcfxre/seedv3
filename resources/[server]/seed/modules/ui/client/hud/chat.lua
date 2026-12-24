--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local suggestions = {}
local removedSuggestions = {}

local chatOpen = false
local chatHidden = nil

local function addMessage(message)
    local args, color, multiline, pre

    if type(message) == "string" then
        args = { message }
    elseif type(message) == "table" then
        args = message.args
        color = message.color
        multiline = message.multiline
        pre = message.pre
    end

    if not args or #args == 0 then
        return
    end

    local hasAuthor <const> = #args > 1
    local body <const> = table.concat(args, " ", hasAuthor and 2 or 1)

    if body == "" then
        return
    end

    local author = hasAuthor and tostring(args[1]) or nil

    if author == "" then
        author = nil
    end

    m.SendHud({
        action = "hud_pushChatMessage",
        message = {
            author = author,
            body = (multiline or pre) and body or body:gsub("\n", " "),
            color = color,
            multiline = multiline,
            pre = pre,
        }
    })
end

local function clearMessages()
    m.SendHud({ action = "hud_clearChatMessages" })
end

SEED.AddCommand("clear", clearMessages, {
    help = i18n("hud_chat_clear_help")
}, { everyone = true })

RegisterNetEvent("chatMessage")
RegisterNetEvent("chat:addMessage")
RegisterNetEvent("chat:clear")
RegisterNetEvent("chat:addSuggestion")
RegisterNetEvent("chat:addSuggestions")
RegisterNetEvent("chat:removeSuggestion")
CfxRegisterNetEvent("__cfx_internal:serverPrint")

AddEventHandler("chatMessage", function(author, color, text)
    addMessage({
        color = color,
        multiline = true,
        args = {
            author or "",
            text or "",
        }
    })
end)

AddEventHandler("chat:addMessage", addMessage)

AddEventHandler("chat:clear", clearMessages)

CfxAddEventHandler("__cfx_internal:serverPrint", function(msg)
    if msg == "" then
        return
    end

    print(msg)

    addMessage({
        pre = true,
        multiline = true,
        args = { msg },
    })
end)

local TRANSLATE_PREFIX <const> = "i18n:"

local function translateHelp(text)
    if type(text) ~= "string" or not Utils.String.StartsWith(text, TRANSLATE_PREFIX) then
        return text
    end

    return i18n(text:sub(#TRANSLATE_PREFIX + 1))
end

local function addSuggestion(suggestion, fromRegistry)
    local name <const> = suggestion.name

    if not name then
        return
    end

    if fromRegistry then
        if removedSuggestions[name] then
            return
        end
    else
        removedSuggestions[name] = nil
    end

    if suggestions[name] and (suggestion.help or "") == "" and not suggestion.params then
        return
    end

    suggestions[name] = suggestion
end

AddEventHandler("chat:addSuggestion", function(name, help, params)
    addSuggestion({
        name = name,
        help = help,
        params = params
    })
end)

AddEventHandler("chat:addSuggestions", function(list)
    for i = 1, #list do
        addSuggestion(list[i])
    end
end)

AddEventHandler("chat:removeSuggestion", function(name)
    removedSuggestions[name] = true
    suggestions[name] = nil
end)

local function buildParams(params)
    if not params or #params == 0 then
        return nil
    end

    local payload = {}

    for i = 1, #params do
        payload[i] = {
            name = params[i].name,
            description = translateHelp(params[i].help),
            required = not params[i].optional,
        }
    end

    return payload
end

local function buildSuggestions()
    local payload = {}

    for name, suggestion in pairs(suggestions) do
        local command <const> = name:gsub("^/", "")
        local seedCommand <const> = SEED.Commands[command]

        if command:find("^%a") and (not seedCommand or seedCommand:CanPlayerRun(CPlayer)) then
            payload[#payload + 1] = {
                command = command,
                description = translateHelp(suggestion.help) or "",
                params = buildParams(suggestion.params),
            }
        end
    end

    table.sort(payload, function(a, b)
        return a.command < b.command
    end)

    return payload
end

local function refreshCommands()
    local commandSuggestions <const> = SEED.CommandsSuggestions

    for i = 1, #commandSuggestions do
        addSuggestion(commandSuggestions[i], true)
    end

    local registeredCommands <const> = GetRegisteredCommands()

    for i = 1, #registeredCommands do
        local command <const> = registeredCommands[i]

        if IsAceAllowed(("command.%s"):format(command.name)) then
            addSuggestion({ name = ("/%s"):format(command.name) }, true)
        end
    end
end

local function openChat()
    chatOpen = true

    refreshCommands()

    m.vueUi:Focus(false, false)
    m.SendHud({
        action = "hud_setChat",
        chat = {
            text = "",
            suggestions = buildSuggestions()
        }
    })
end

local function closeChat()
    if not chatOpen then
        return
    end

    chatOpen = false

    m.vueUi:Unfocus()
    m.SendHud({ action = "hud_setChat" })
end

function m.IsChatOpen()
    return chatOpen
end

local UiReceivers <const> = {
    ["hud_chatSubmit"] = function(data, cb)
        closeChat()
        ExecuteCommand(data.text)

        cb({})
    end,

    ["hud_chatCancel"] = function(_, cb)
        closeChat()

        cb({})
    end
}

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        local receiver <const> = UiReceivers[data.action]

        if receiver then
            receiver(data, cb)
        end
    end)

    TriggerServerEvent("chat:init")

    m:Thread(function()
        if not IsGameEnhancedVersion() then
            SetTextChatEnabled(false)
        end

        while true do
            Wait(0)

            local shouldHide <const> = SEED.IsScreenFadedOut() or IsPauseMenuActive()

            if shouldHide ~= chatHidden then
                chatHidden = shouldHide

                if shouldHide then
                    closeChat()
                end

                m.SendHud({
                    action = "hud_setElementEnabled",
                    id = "chat",
                    enabled = not shouldHide,
                })
            end

            if chatOpen then
                EnableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
                EnableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
            end

            if not chatOpen and not chatHidden and IsControlJustReleased(0, rageE.Controls.INPUT_MP_TEXT_CHAT_ALL) then
                openChat()
            end
        end
    end)
end)
