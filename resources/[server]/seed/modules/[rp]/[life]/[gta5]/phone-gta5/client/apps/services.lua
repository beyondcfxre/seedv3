--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local cfg <const> = m:CFG()

local services

local callsDisabled = cfg.Companies.DefaultCallsDisabled == true

if callsDisabled then
    m:EmitServer('phone:phone:disableCompanyCalls', true)
end

function m.GetClientServices()
    if not services then
        services = m.AwaitCallback('services:getOnline') or {}
    end

    return services
end

local function getCompany(job)
    local list = m.GetClientServices()

    for i = 1, #list do
        if list[i].job == job then
            return list[i]
        end
    end
end

local function formatRecentMessages(messages)
    for i = 1, #(messages or {}) do
        local message = messages[i]
        local company = getCompany(message.company)

        message.number = message.phone_number
        message.lastMessage = message.last_message

        if company then
            message.company = { icon = company.icon, name = company.name, job = company.job }
        end
    end

    return messages
end

local function formatMessages(messages)
    for i = 1, #(messages or {}) do
        messages[i].content = messages[i].message
    end

    return messages
end

local function companyData()
    local company = m.bridge.GetCompanyData()
    company.receiveCalls = not callsDisabled
    return company
end

local throttled <const> = { sendMessage = true, depositMoney = true, withdrawMoney = true, hireEmployee = true,
    fireEmployee = true, setGrade = true, toggleDuty = true }

local actions <const> = {
    getCompanies = function(_, cb)
        m.TriggerCallback('services:getOnline', function(list)
            services = list or services
            cb(list)
        end)
    end,
    getCompany = function(_, cb)
        cb(companyData())
    end,
    toggleCalls = function(_, cb)
        callsDisabled = not callsDisabled
        m:EmitServer('phone:phone:disableCompanyCalls', callsDisabled)
        cb(not callsDisabled)
    end,
    getEmployees = function(data, cb)
        m.TriggerCallback('services:getEmployees', cb, data.company)
    end,
    sendMessage = function(data, cb)
        m.TriggerCallback('services:sendMessage', cb, data.id, data.company, data.content)
    end,
    getRecentMessages = function(data, cb)
        m.TriggerCallback('services:getRecentMessages', function(messages)
            cb(formatRecentMessages(messages))
        end, data.page)
    end,
    getChannelId = function(data, cb)
        m.TriggerCallback('services:getChannelId', cb, data.company)
    end,
    getMessages = function(data, cb)
        m.TriggerCallback('services:getMessages', function(messages)
            cb(formatMessages(messages))
        end, data.id, data.page)
    end,
    deleteChannel = function(data, cb)
        m.TriggerCallback('services:deleteChannel', cb, data.id)
    end,
    getQuickServices = function(_, cb)
        m.TriggerCallback('services:getQuick', cb)
    end,
    resolveQuick = function(data, cb)
        m.TriggerCallback('services:resolveQuick', cb, data.id, data.purpose)
    end,
}

m.UI.On('Services', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = data.action

    if throttled[action] and not m.impl.CanInteract() then
        return cb(false)
    end

    local handler = actions[action]

    if not handler then
        return cb(false)
    end

    handler(data, cb)
end)

SEED.On('gm:data:updated', function(target)
    if (target == 'society:added' or target == 'society:removed') and m.phoneState.number then
        SetTimeout(0, function()
            m.UI.Send('services:setCompany', companyData())
        end)
    end
end)

m:OnNet('phone:services:setServices', function(list)
    services = list
end)

m:OnNet('phone:services:updateOpen', function(job, open)
    local company = services and getCompany(job)
    if company then
        company.open = open
    end

    m.UI.Send('services:updateOpen', { job = job, open = open })
end)

m:OnNet('phone:services:setQuickServices', function(list)
    m.UI.Send('services:setQuickServices', list)
end)

m:OnNet('phone:services:newMessage', function(data)
    m.UI.Send('services:newMessage', data)
end)

m:OnNet('phone:services:channelDeleted', function(channelId)
    m.UI.Send('services:channelDeleted', channelId)
end)

function m.impl.OpenCompanyChat(companyId)
    m.impl.OpenApp('Services', { company = tostring(companyId) })
end
