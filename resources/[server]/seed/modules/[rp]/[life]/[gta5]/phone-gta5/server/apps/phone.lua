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

local contacts = m.Store('contacts')
local blocked = m.Store('blocked')
local history = m.Store('calls')
local voicemails = m.Store('voicemails')

local RING_TIMEOUT_MS <const> = 30000
local PER_PAGE <const> = 25
local FIELD_MAX <const> = 60

local function voiceMod()
    return Modules.Get('voice')
end

local function findContact(owner, number)
    return contacts:First(function(row)
        return row.phone_number == owner and row.number == number
    end)
end

function m.sv.IsBlocked(owner, number)
    return blocked:First(function(row)
        return row.phone_number == owner and row.number == number
    end) ~= nil
end

function m.sv.ContactName(owner, number)
    local contact = findContact(owner, number)

    if not contact then
        return nil
    end

    return ('%s %s'):format(contact.firstname or '', contact.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function contactFields(data)
    if type(data) ~= 'table' then
        return nil
    end

    local number = m.sv.Str(data.number, 20)
    local firstname = m.sv.Str(data.firstname, FIELD_MAX)

    if not number or number == '' or not firstname or firstname == '' then
        return nil
    end

    return {
        number = number,
        firstname = firstname,
        lastname = m.sv.Str(data.lastname, FIELD_MAX),
        avatar = m.sv.Str(data.avatar, 500),
        email = m.sv.Str(data.email, 100),
        address = m.sv.Str(data.address, 100),
    }
end

m.cb.Register('getContacts', function(_, number)
    local list = {}

    for _, row in pairs(contacts:All()) do
        if row.phone_number == number then
            list[#list + 1] = {
                number = row.number,
                firstname = row.firstname,
                lastname = row.lastname,
                avatar = row.avatar,
                email = row.email,
                address = row.address,
                favourite = row.favourite == true,
                blocked = m.sv.IsBlocked(number, row.number),
            }
        end
    end

    return list
end, { default = {} })

m.cb.Register('saveContact', function(_, number, data)
    local fields = contactFields(data)

    if not fields then
        return false
    end

    local row = findContact(number, fields.number) or { phone_number = number, favourite = false }

    for key, value in pairs(fields) do
        row[key] = value
    end

    if row.id then
        contacts:Save(row)
    else
        contacts:Insert(row)
    end

    return true
end, { default = false })

m.cb.Register('updateContact', function(_, number, data)
    local fields = contactFields(data)

    if not fields then
        return false
    end

    local oldNumber = m.sv.Str(data.oldNumber, 20) or fields.number
    local row = findContact(number, oldNumber)

    if not row then
        return false
    end

    if oldNumber ~= fields.number then
        local other = findContact(number, fields.number)

        if other then
            contacts:Delete(other.id)
        end
    end

    for key, value in pairs(fields) do
        row[key] = value
    end

    contacts:Save(row)

    return true
end, { default = false })

m.cb.Register('removeContact', function(_, number, contactNumber)
    local row = findContact(number, contactNumber)

    if row then
        contacts:Delete(row.id)
    end

    return true
end, { default = false })

m.cb.Register('toggleFavourite', function(_, number, contactNumber, favourite)
    local row = findContact(number, contactNumber)

    if not row then
        return false
    end

    row.favourite = favourite == true
    contacts:Save(row)

    return true
end, { default = false })

m.cb.Register('toggleBlock', function(_, number, other, block)
    other = m.sv.Str(other, 20)

    if not other or other == '' then
        return false
    end

    local row = blocked:First(function(r)
        return r.phone_number == number and r.number == other
    end)

    if block and not row then
        blocked:Insert({ phone_number = number, number = other })
    elseif not block and row then
        blocked:Delete(row.id)
    end

    return true
end, { default = false })

m.cb.Register('getBlockedNumbers', function(_, number)
    local list = {}

    for _, row in pairs(blocked:All()) do
        if row.phone_number == number then
            list[#list + 1] = { number = row.number }
        end
    end

    return list
end, { default = {} })

m.cb.Register('getRecentCalls', function(_, number, missed, lastId)
    local rows = history:Filter(function(row)
        if missed then
            return row.callee == number and not row.answered
        end

        return row.caller == number or row.callee == number
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.After(rows, lastId, PER_PAGE)) do
        local called = row.caller == number

        list[#list + 1] = {
            id = row.id,
            called = called,
            answered = row.answered == true,
            number = called and row.callee or row.caller,
            hideCallerId = not called and row.hide_caller_id == true,
            duration = row.duration or 0,
            timestamp = row.timestamp,
        }
    end

    return list
end, { default = {} })

m.cb.Register('sendVoicemail', function(_, number, data)
    if type(data) ~= 'table' then
        return false
    end

    local callee = m.sv.Str(data.number, 20)
    local url = m.sv.Str(data.src, 500)

    if not callee or not url or not m.media.IsMediaLinkAllowed(url) then
        return false
    end

    local row = voicemails:Insert({
        caller = number,
        callee = callee,
        url = url,
        duration = math.floor(tonumber(data.duration) or 0),
        hide_caller_id = data.hideCallerId == true,
        timestamp = m.sv.Now(),
    })

    local name = not row.hide_caller_id and m.sv.ContactName(callee, number) or nil

    m.SendNotification(callee, {
        app = 'Phone',
        title = i18n('phone_backend_calls_new_voicemail'),
        content = row.hide_caller_id and i18n('phone_backend_calls_no_caller_id') or (name or number),
    })

    return true
end, { default = false })

m.cb.Register('getRecentVoicemails', function(_, number, page)
    local rows = voicemails:Filter(function(row)
        return row.callee == number
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        list[#list + 1] = {
            id = row.id,
            number = row.caller,
            url = row.url,
            duration = row.duration,
            hideCallerId = row.hide_caller_id == true,
            timestamp = row.timestamp,
        }
    end

    return list
end, { default = {} })

m.cb.Register('deleteVoiceMail', function(_, number, id)
    local row = voicemails:Get(tonumber(id))

    if not row or row.callee ~= number then
        return false
    end

    voicemails:Delete(row.id)

    return true
end, { default = false })

local calls = {}
local callOf = {}
local lastCallId = 0

function m.IsInCall(source)
    local id = callOf[source]
    return id and calls[id] or nil
end

local function members(call)
    local list = { call.caller.source }

    if call.callee and call.callee.source then
        list[#list + 1] = call.callee.source
    end

    return list
end

local function otherOf(call, source)
    if call.caller.source == source then
        return call.callee and call.callee.source
    end

    return call.caller.source
end

local function channelOf(call)
    return (call.id % 4000) + 1
end

local function finish(call)
    if not calls[call.id] then
        return
    end

    calls[call.id] = nil

    local voice = voiceMod()

    for _, source in ipairs(members(call)) do
        if callOf[source] == call.id then
            callOf[source] = nil
        end

        if call.answered and voice and GetPlayerName(source) then
            voice.SetPhoneChannel(source, 0)
        end

        if GetPlayerName(source) then
            m:EmitClient('phone:phone:endCall', source)
        end
    end

    for _, source in ipairs(call.ringing or {}) do
        if callOf[source] == call.id then
            callOf[source] = nil
        end

        if GetPlayerName(source) then
            m:EmitClient('phone:phone:endCall', source)
        end
    end

    local row = call.historyId and history:Get(call.historyId)

    if row then
        row.answered = call.answered
        row.duration = call.startedAt and math.floor((GetGameTimer() - call.startedAt) / 1000) or 0
        history:Save(row)
    end

    if not call.answered and not call.custom and call.callee and call.callee.number and row then
        local caller = call.caller
        local name = not caller.hideCallerId and m.sv.ContactName(call.callee.number, caller.number) or nil

        m.SendNotification(call.callee.number, {
            app = 'Phone',
            title = i18n('phone_backend_calls_missed_call'),
            content = caller.hideCallerId and i18n('phone_backend_calls_no_caller_id') or (name or caller.number),
        })
    end

    m:Emit('callEnded', call)
end

function m.EndCall(source)
    local call = m.IsInCall(source)

    if not call then
        return false
    end

    if call.company and not call.answered and call.caller.source ~= source then
        for i = #call.ringing, 1, -1 do
            if call.ringing[i] == source then
                table.remove(call.ringing, i)
            end
        end

        callOf[source] = nil
        m:EmitClient('phone:phone:endCall', source)

        if #call.ringing == 0 then
            m:EmitClient('phone:phone:userUnavailable', call.caller.source)
            finish(call)
        end

        return true
    end

    finish(call)

    return true
end

local function connect(call)
    call.answered = true
    call.startedAt = GetGameTimer()

    local voice = voiceMod()
    local channel = channelOf(call)

    for _, source in ipairs(members(call)) do
        if voice then
            voice.SetPhoneChannel(source, channel)
        end

        m:EmitClient('phone:phone:connectCall', source, call.id)
    end

    m:Emit('callAnswered', call)
end

local function newCall(source, number, data)
    lastCallId = lastCallId + 1

    local call = {
        id = lastCallId,
        caller = { source = source, number = number, hideCallerId = data.hideCallerId == true },
        ringing = {},
        answered = false,
        videoCall = data.videoCall == true,
    }

    calls[call.id] = call
    callOf[source] = call.id

    return call
end

local function ringTimeout(call)
    SetTimeout(RING_TIMEOUT_MS, function()
        if calls[call.id] == call and not call.answered then
            m:EmitClient('phone:phone:userUnavailable', call.caller.source)
            finish(call)
        end
    end)
end

local function unavailable(call)
    SetTimeout(1500, function()
        if calls[call.id] == call then
            m:EmitClient('phone:phone:userUnavailable', call.caller.source)
            finish(call)
        end
    end)
end

m.cb.Register('call', function(source, number, data)
    if type(data) ~= 'table' or m.IsInCall(source) then
        return false
    end

    if data.groupId then
        return false
    end

    if data.company then
        if not (CFG.Companies and CFG.Companies.Enabled) or not m.sv.RingCompany then
            return false
        end

        local call = newCall(source, number, data)

        call.company = tostring(data.company)
        call.companyLabel = m.sv.Str(data.companylabel, 60)

        if not m.sv.RingCompany(call, function(employee)
            callOf[employee] = call.id
            call.ringing[#call.ringing + 1] = employee

            m:EmitClient('phone:phone:setCall', employee, {
                callId = call.id,
                number = call.caller.number,
                company = call.company,
                companylabel = call.companyLabel,
                hideCallerId = call.caller.hideCallerId,
                videoCall = false,
            })
        end) or #call.ringing == 0 then
            unavailable(call)
        else
            ringTimeout(call)
        end

        return call.id
    end

    local target = m.sv.Str(data.number, 20)

    if not target or target == '' or target == number then
        return false
    end

    local call = newCall(source, number, data)
    call.callee = { number = target }
    call.webRTC = data.webRTC

    local exists = m.GetPhone(target) ~= nil

    if exists then
        call.historyId = history:Insert({
            caller = number,
            callee = target,
            answered = false,
            duration = 0,
            hide_caller_id = call.caller.hideCallerId,
            timestamp = m.sv.Now(),
        }).id
    end

    local targetSource = m.GetSourceFromNumber(target)

    if not exists or not targetSource or m.sv.IsBlocked(target, number) then
        unavailable(call)
        return call.id
    end

    if m.IsInCall(targetSource) then
        SetTimeout(1000, function()
            if calls[call.id] == call then
                m:EmitClient('phone:phone:userBusy', source)
                finish(call)
            end
        end)

        return call.id
    end

    call.callee.source = targetSource
    callOf[targetSource] = call.id

    m:EmitClient('phone:phone:setCall', targetSource, {
        callId = call.id,
        number = number,
        videoCall = call.videoCall,
        hideCallerId = call.caller.hideCallerId,
        webRTC = call.webRTC,
    })

    ringTimeout(call)

    return call.id
end, { default = false })

m.cb.Register('answerCall', function(source, _, callId)
    local call = calls[tonumber(callId)]

    if not call or call.answered then
        return false
    end

    if call.company then
        local ringing = false

        for _, employee in ipairs(call.ringing) do
            if employee == source then
                ringing = true
            end
        end

        if not ringing then
            return false
        end

        for _, employee in ipairs(call.ringing) do
            if employee ~= source then
                if callOf[employee] == call.id then
                    callOf[employee] = nil
                end

                m:EmitClient('phone:phone:endCall', employee)
            end
        end

        call.ringing = {}
        call.callee = { source = source, number = m.GetEquippedNumber(source) }
        callOf[source] = call.id
    elseif not call.callee or call.callee.source ~= source then
        return false
    end

    connect(call)

    return true
end, { locked = true, default = false })

m:OnNet('phone:endCall', function(source)
    m.EndCall(source)
end)

AddEventHandler('playerDropped', function()
    m.EndCall(source)
end)

m.cb.Register('startCustomCall', function(source, number, customNumber)
    if m.IsInCall(source) or type(customNumber) ~= 'string' then
        return false, 'busy'
    end

    local call = newCall(source, number, {})
    call.custom = true
    call.callee = { number = customNumber }

    return call.id
end, { default = false })

m.cb.Register('answerCustomCall', function(source, _, callId)
    local call = calls[tonumber(callId)]

    if not call or not call.custom or call.caller.source ~= source then
        return false
    end

    call.answered = true
    call.startedAt = GetGameTimer()

    return true
end, { default = false })

local function connectedCall(source, callId)
    local call = m.IsInCall(source)

    if not call or not call.answered or (callId and tonumber(callId) ~= call.id) then
        return nil
    end

    return call, otherOf(call, source)
end

m.cb.Register('requestVideoCall', function(source, _, callId, peerId)
    local call, other = connectedCall(source, callId)

    if not call or not other then
        return false
    end

    m:EmitClient('phone:phone:videoRequested', other, peerId)

    return true
end, { default = false })

m.cb.Register('answerVideoRequest', function(source, _, callId, accept)
    local call, other = connectedCall(source, callId)

    if not call or not other then
        return false
    end

    call.videoCall = accept == true or call.videoCall
    m:EmitClient('phone:phone:videoRequestAnswered', other, accept == true)

    return true
end, { default = false })

m.cb.Register('stopVideoCall', function(source, _, callId)
    local call, other = connectedCall(source, callId)

    if not call then
        return false
    end

    call.videoCall = false

    if other then
        m:EmitClient('phone:phone:stopVideoCall', other)
    end

    return true
end, { default = false })

m.cb.Register('setGroupVideo', function()
    return false
end, { default = false })

m:OnNet('phone:phone:toggleMute', function(source, muted)
    local call = m.IsInCall(source)

    if call then
        call.muted = call.muted or {}
        call.muted[source] = muted == true or nil
    end
end)

m:OnNet('phone:phone:toggleSpeaker', function(source, enabled)
    local call = m.IsInCall(source)

    if call then
        call.speaker = call.speaker or {}
        call.speaker[source] = enabled == true or nil
    end
end)

m:OnNet('phone:phone:toggleOpenMic', function(source, enabled)
    local call = m.IsInCall(source)

    if call then
        call.openMic = call.openMic or {}
        call.openMic[source] = enabled == true or nil
    end
end)

m.sv.OnFactoryReset(function(number)
    contacts:DeleteWhere(function(row)
        return row.phone_number == number
    end)

    blocked:DeleteWhere(function(row)
        return row.phone_number == number
    end)

    history:DeleteWhere(function(row)
        return row.caller == number or row.callee == number
    end)

    voicemails:DeleteWhere(function(row)
        return row.callee == number
    end)
end)

m:On('phoneChanged', function(source)
    if m.IsInCall(source) then
        m.EndCall(source)
    end
end)
