--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local phone <const> = Modules.Get("phone-gta5")

local appIdentifier = "drugs-selling-gta5"

local iconUrl =
"https://s.widget-club.com/samples/xYYhazhMjLefuY6vCeK9iejU2FM2/XVLIEIR2eKhQh1B4g6cf/B497B9A3-B996-44AA-9700-92965DACA920.jpg?q=70"

local function initApp()
    phone.AddCustomApp({
        identifier = appIdentifier,
        name = i18n("drugs_selling_app_name"),
        description = i18n("drugs_selling_app_description"),
        defaultApp = true,
        keepOpen = true,
        icon = iconUrl,
    })
end

if phone then
    m:Thread(initApp)
end

RegisterNuiCallback("drugselling-gta5:fetchCustomers", function(_data, cb)
    m:EmitServerCb("fetchCustomers", function(customers)
        cb(customers)
    end, false)
end)

RegisterNuiCallback("drugselling-gta5:fetchConversations", function(_data, cb)
    m:EmitServerCb("fetchConversations", function(conversations)
        for i = 1, #conversations do
            local conversation = conversations[i]
            assert(#conversation.messages == 1, "expected conversation messages to be len 1")
            m.PatchMessage(conversation.messages[1])
        end
        cb(conversations)
    end, false)
end)

RegisterNuiCallback("drugselling-gta5:fetchNetworkStatus", function(_data, cb)
    m:EmitServerCb("getNetworkStatus", function(status)
        cb({ status = status })
    end, false)
end)

RegisterNuiCallback("drugselling-gta5:acceptDeal", function(data, cb)
    m:EmitServerCb("acceptDeal", function(success)
        cb(success)
    end, data.customerId)
end)

RegisterNuiCallback("drugselling-gta5:refuseDeal", function(data, cb)
    m:EmitServerCb("refuseDeal", function(success)
        cb(success)
    end, data.customerId)
end)

RegisterNuiCallback("drugselling-gta5:counterOffer", function(data, cb)
    m:EmitServerCb("counterOffer", function(success)
        cb(success)
    end, data.customerId, data.offer)
end)

RegisterNuiCallback("drugselling-gta5:deleteConversation", function(data, cb)
    m:EmitServerCb("deleteConversation", function(success)
        cb(success)
    end, data.conversationId)
end)

RegisterNuiCallback("drugselling-gta5:openConversation", function(data, cb)
    m:EmitServerCb("getConversationMessages", function(messages)
        for i = 1, #messages do m.PatchMessage(messages[i]) end
        cb(messages)
    end, data.conversationId)
end)

RegisterNuiCallback("drugselling-gta5:setGPSWaypoint", function(data, cb)
    SetNewWaypoint(data.x, data.y)
    cb({ success = true })
end)

RegisterNuiCallback("drugselling-gta5:deleteCustomer", function(data, cb)
    local customerId = data.customerId

    m:EmitServerCb("deleteCustomer", function(success)
        cb(success)
    end, customerId)
end)

RegisterNuiCallback("drugselling-gta5:setNetworkStatus", function(data, cb)
    local newStatus = data.status

    m:EmitServerCb("setNetworkStatus", function(success)
        cb(success)
    end, newStatus)
end)

m:OnNet("newMessage", function(conversationId, _message)
    if not phone then
        return
    end

    local message <const> = m.PatchMessage(_message)

    if message.isIncoming then
        phone.SendNotification({
            app = appIdentifier,
            title = i18n("layouts.words.new_message"),
            content = message.content,
        })
    end

    phone.SendCustomAppMessage(appIdentifier, {
        type = "newMessage",
        conversationId = conversationId,
        message = message
    })
end)

m:OnNet("newConversation", function(data)
    if not phone then
        return
    end

    local message <const> = m.PatchMessage(data.conversation.messages[1])

    phone.SendNotification({
        app = appIdentifier,
        title = i18n("layouts.words.new_message"),
        content = message.content,
    })

    phone.SendCustomAppMessage(appIdentifier, {
        type = "newConversation",
        conversation = data.conversation,
        customer = data.customer
    })
end)

m:OnNet("removeCustomer", function(customerId)
    if not phone then
        return
    end

    phone.SendCustomAppMessage(appIdentifier, {
        type = "removeCustomer",
        customerId = customerId
    })
end)

m:OnNet("newCustomerSatisfaction", function(customerId, satisfaction)
    if not phone then
        return
    end

    phone.SendCustomAppMessage(appIdentifier, {
        type = "newCustomerSatisfaction",
        customerId = customerId,
        satisfaction = satisfaction
    })
end)

m:OnNet("refreshConversation", function(conversationId, messages)
    if not phone then
        return
    end

    for i = 1, #messages do m.PatchMessage(messages[i]) end

    phone.SendCustomAppMessage(appIdentifier, {
        type = "refreshConversation",
        conversationId = conversationId,
        messages = messages
    })
end)

m.networkLevel = 0

m:OnNet("setNetworkLevel", function(newNetworkLevel)
    m.networkLevel = newNetworkLevel
end)
local function createRankBar(oldLevel, newLevel, oldXp, newXp, oldLevelCap, levelCap)
    if not HasHudScaleformLoaded(19) then
        RequestHudScaleform(19)
        while not HasHudScaleformLoaded(19) do
            Wait(0)
        end
    end
    BeginScaleformMovieMethodHudComponent(19, "SET_COLOUR")
    PushScaleformMovieFunctionParameterInt(116)
    EndScaleformMovieMethodReturn()
    BeginScaleformMovieMethodHudComponent(19, "SET_RANK_SCORES")
    PushScaleformMovieFunctionParameterInt(oldLevelCap)
    PushScaleformMovieFunctionParameterInt(levelCap)
    PushScaleformMovieFunctionParameterInt(oldXp)
    PushScaleformMovieFunctionParameterInt(newXp)
    PushScaleformMovieFunctionParameterInt(oldLevel)
    PushScaleformMovieFunctionParameterInt(100)
    PushScaleformMovieFunctionParameterInt(newLevel)
    EndScaleformMovieMethodReturn()
end

m:OnNet("levelUp", function(oldLevel, newLevel, oldXp, newXp, oldLevelCap, levelCap)
    m.networkLevel = newLevel
    if oldLevel == newLevel then
        newLevel += 1
    end
    createRankBar(oldLevel, newLevel, oldXp, newXp, oldLevelCap, levelCap)
end)
