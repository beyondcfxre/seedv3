--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

local CFG = m:CFG()
local COMPANIES = CFG.Companies or {}

local channels = m.Store('service_channels')
local messages = m.Store('service_messages')

local PER_PAGE <const> = 25
local CONTENT_MAX <const> = 1000

local callsDisabled = {}

local function societyMod()
    return Modules.Get('society')
end

local function jobsMod()
    return Modules.Get('jobsbuilder')
end

local function schemaOf(society)
    return society.schemaName or (society.extra and society.extra.SchemaName) or 'basic'
end

local function canCallSchema(schema)
    local rule = CFG.CanCallSocieties or {}

    if rule.All then
        return true
    end

    for _, allowed in ipairs(rule.SpecificSchemas or {}) do
        if allowed == schema then
            return true
        end
    end

    return false
end

local function onDutyMembers(societyId)
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        local character = player:GetCharacter()

        for _, entry in ipairs(character and character.societies or {}) do
            if entry.id == societyId and entry.inService then
                list[#list + 1] = player
                break
            end
        end
    end

    return list
end

local function isMember(player, societyId)
    local character = player and player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        if entry.id == societyId then
            return true
        end
    end

    return false
end

local function locationOf(societyId)
    local jobs = jobsMod()
    local editor = Modules.Get('world-editor')

    if not jobs or not jobs.GetJobNodeValues or not editor or not editor.Store or not editor.Store.ResolveCoords then
        return nil
    end

    local _, record = jobs.GetJobNodeValues(societyId)

    if not record then
        return nil
    end

    local ok, coords = pcall(editor.Store.ResolveCoords, record)

    return ok and coords or nil
end

local ICONS <const> = {
    police = './assets/img/services/police.svg',
    ambulance = './assets/img/services/secours.svg',
    taxi = './assets/img/services/taxi.svg',
    mechanic = './assets/img/services/mecano.svg',
}

local function toCompany(society)
    local schema = schemaOf(society)
    local coords = locationOf(society.id)
    local extra = society.extra or {}

    return {
        job = society.id,
        name = society.name,
        icon = extra.logo or extra.Logo or ICONS[schema],
        schema = schema,
        canCall = COMPANIES.Enabled ~= false and canCallSchema(schema),
        canMessage = true,
        open = #onDutyMembers(society.id) > 0,
        location = coords and { name = society.name, coords = { x = coords.x, y = coords.y } } or nil,
    }
end

local function companyList()
    local society = societyMod()
    local list = {}

    for _, row in pairs(society and society.GetAllSocieties() or {}) do
        if row.type == 'job' and row.name then
            list[#list + 1] = row
        end
    end

    table.sort(list, function(a, b)
        return tostring(a.name) < tostring(b.name)
    end)

    return list
end

local function getSociety(job)
    local society = type(job) == 'string' and societyMod() and societyMod().GetSociety(job)
    return society and society.type == 'job' and society or nil
end

function m.GetServices()
    local list = {}

    for _, society in ipairs(companyList()) do
        list[#list + 1] = toCompany(society)
    end

    return list
end

m.cb.Register('services:getOnline', function()
    return m.GetServices()
end, { default = {} })

m.cb.Register('services:getEmployees', function(source, _, job)
    local society = getSociety(job)
    local player = SEED.GetPlayer(source)
    local see = COMPANIES.SeeEmployees or 'employees'

    if not society or see == 'none' or (see == 'employees' and not isMember(player, society.id)) then
        return {}
    end

    local online = {}

    for _, member in ipairs(onDutyMembers(society.id)) do
        online[member:GetCharacterId()] = member
    end

    local grades = {}

    for index, grade in ipairs(society.grades or {}) do
        grades[grade.id] = { label = grade.label, position = grade.position or index }
    end

    local list = {}

    for _, member in ipairs(societyMod().GetMembers(society.id)) do
        local onlinePlayer = online[member.characterId]
        local grade = grades[member.gradeId] or {}

        list[#list + 1] = {
            firstname = member.firstname,
            lastname = member.lastname,
            grade = grade.position or 0,
            gradeLabel = grade.label,
            number = onlinePlayer and m.GetEquippedNumber(onlinePlayer.source) or nil,
            online = onlinePlayer ~= nil,
        }
    end

    return list
end, { default = {} })

m:OnNet('phone:phone:disableCompanyCalls', function(source, disabled)
    callsDisabled[source] = disabled == true or nil
end)

AddEventHandler('playerDropped', function()
    callsDisabled[source] = nil
end)

function m.sv.RingCompany(call, ring)
    local society = getSociety(call.company)

    if not society or not canCallSchema(schemaOf(society)) then
        return false
    end

    call.companyLabel = call.companyLabel or society.name

    for _, member in ipairs(onDutyMembers(society.id)) do
        local source = member.source

        if source ~= call.caller.source and not callsDisabled[source] and m.GetEquippedNumber(source)
            and not m.IsInCall(source) then
            ring(source)
        end
    end

    return true
end

local function channelFor(number, job)
    local channel = channels:First(function(row)
        return row.phone_number == number and row.company == job
    end)

    if channel then
        return channel
    end

    return channels:Insert({ phone_number = number, company = job, last_message = '', timestamp = m.sv.Now() })
end

local function canRead(channel, source, number)
    return channel.phone_number == number or isMember(SEED.GetPlayer(source), channel.company)
end

local function pushToChannel(channel, except, event, ...)
    local targets = {}
    local customer = m.GetSourceFromNumber(channel.phone_number)

    if customer then
        targets[customer] = true
    end

    for _, member in ipairs(societyMod().GetOnlineMembers(channel.company)) do
        targets[member.source] = true
    end

    for source in pairs(targets) do
        if source ~= except and m.GetEquippedNumber(source) then
            m:EmitClient(event, source, ...)
        end
    end
end

m.cb.Register('services:getChannelId', function(_, number, job)
    local society = getSociety(job)

    if not society then
        return false
    end

    return channelFor(number, society.id).id
end, { default = false })

m.cb.Register('services:sendMessage', function(source, number, channelId, job, content)
    content = m.sv.Str(content, CONTENT_MAX)

    if not content or content == '' or m.sv.IsBlacklisted(source, content, 'Other') then
        return false
    end

    local channel = channelId and channels:Get(tonumber(channelId))

    if not channel then
        local society = getSociety(job)

        if not society then
            return false
        end

        channel = channelFor(number, society.id)
    end

    if not canRead(channel, source, number) then
        return false
    end

    local society = getSociety(channel.company)

    if not society then
        return false
    end

    local fromCustomer = channel.phone_number == number

    if fromCustomer and not COMPANIES.MessageOffline and #onDutyMembers(society.id) == 0
        and not isMember(SEED.GetPlayer(source), society.id) then
        return false
    end

    messages:Insert({
        channel_id = channel.id,
        sender = number,
        message = content,
        timestamp = m.sv.Now(),
    })

    channel.last_message = content
    channel.timestamp = m.sv.Now()
    channels:Save(channel)

    pushToChannel(channel, source, 'phone:services:newMessage', {
        channelId = channel.id,
        sender = number,
        content = content,
    })

    if fromCustomer then
        for _, member in ipairs(onDutyMembers(society.id)) do
            local memberNumber = member.source ~= source and m.GetEquippedNumber(member.source)

            if memberNumber then
                m.SendNotification(memberNumber, {
                    app = 'Services',
                    title = society.name,
                    content = content,
                    store = false,
                })
            end
        end
    else
        m.SendNotification(channel.phone_number, {
            app = 'Services',
            title = society.name,
            content = content,
        })
    end

    return true
end, { default = false })

m.cb.Register('services:getRecentMessages', function(source, number, page)
    local player = SEED.GetPlayer(source)
    local jobs = {}
    local character = player and player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        jobs[entry.id] = true
    end

    local rows = channels:Filter(function(row)
        return row.phone_number == number or jobs[row.company] == true
    end)

    table.sort(rows, function(a, b)
        return (a.timestamp or 0) > (b.timestamp or 0)
    end)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        if row.last_message ~= '' then
            list[#list + 1] = {
                id = row.id,
                phone_number = row.phone_number,
                company = row.company,
                last_message = row.last_message,
                timestamp = row.timestamp,
            }
        end
    end

    return list
end, { default = {} })

m.cb.Register('services:getMessages', function(source, number, channelId, page)
    local channel = channels:Get(tonumber(channelId))

    if not channel or not canRead(channel, source, number) then
        return {}
    end

    local rows = messages:Filter(function(row)
        return row.channel_id == channel.id
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        list[#list + 1] = { id = row.id, sender = row.sender, message = row.message, timestamp = row.timestamp }
    end

    return list
end, { default = {} })

m.cb.Register('services:deleteChannel', function(source, number, channelId)
    local channel = channels:Get(tonumber(channelId))

    if not channel or not COMPANIES.DeleteConversations or not isMember(SEED.GetPlayer(source), channel.company) then
        return false
    end

    pushToChannel(channel, nil, 'phone:services:channelDeleted', channel.id)

    messages:DeleteWhere(function(row)
        return row.channel_id == channel.id
    end)

    channels:Delete(channel.id)

    return true
end, { default = false })

local function quickSocieties(quick)
    local schemas = {}

    for _, schema in ipairs(quick.Schemas or {}) do
        schemas[schema] = true
    end

    local list = {}

    for _, society in ipairs(companyList()) do
        if schemas[schemaOf(society)] then
            list[#list + 1] = society
        end
    end

    return list
end

m.cb.Register('services:getQuick', function()
    local list = {}

    for _, quick in ipairs(CFG.QuickServices or {}) do
        local open = false

        for _, society in ipairs(quickSocieties(quick)) do
            if #onDutyMembers(society.id) > 0 then
                open = true
                break
            end
        end

        list[#list + 1] = {
            id = quick.Id,
            label = quick.Label,
            icon = quick.Icon,
            keywords = quick.Keywords,
            open = open,
            canCall = quick.CanCall == true,
            canMessage = quick.CanMessage == true,
            canGps = quick.CanGps == true,
        }
    end

    return list
end, { default = {} })

m.cb.Register('services:resolveQuick', function(source, _, id, purpose)
    local quick

    for _, row in ipairs(CFG.QuickServices or {}) do
        if row.Id == id then
            quick = row
        end
    end

    if not quick then
        return false
    end

    local needOpen = purpose == 'call' or (purpose == 'message' and not COMPANIES.MessageOffline)
    local ped = GetPlayerPed(source)
    local from = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local best, bestDistance

    for _, society in ipairs(quickSocieties(quick)) do
        local company = toCompany(society)

        if (not needOpen or company.open) and (purpose ~= 'gps' or company.location) then
            local distance = company.location
                and #(vector2(from.x, from.y) - vector2(company.location.coords.x, company.location.coords.y))
                or math.huge

            if not best or distance < bestDistance then
                best, bestDistance = company, distance
            end
        end
    end

    if not best then
        return false
    end

    best.icon = quick.Icon or best.icon

    return best
end, { default = false })

CreateThread(function()
    local known = {}

    while true do
        Wait(15000)

        local ok, list = pcall(companyList)

        for _, society in ipairs(ok and list or {}) do
            local open = #onDutyMembers(society.id) > 0

            if known[society.id] ~= nil and known[society.id] ~= open then
                for _, playerId in ipairs(GetPlayers()) do
                    local id = tonumber(playerId)

                    if m.GetEquippedNumber(id) then
                        m:EmitClient('phone:services:updateOpen', id, society.id, open)
                    end
                end
            end

            known[society.id] = open
        end
    end
end)

m.sv.OnFactoryReset(function(number)
    for _, channel in ipairs(channels:Filter(function(row) return row.phone_number == number end)) do
        messages:DeleteWhere(function(row)
            return row.channel_id == channel.id
        end)

        channels:Delete(channel.id)
    end
end)
