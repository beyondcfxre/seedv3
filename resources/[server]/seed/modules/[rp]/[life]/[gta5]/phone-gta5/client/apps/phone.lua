--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local cfg <const> = m:CFG()

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local inCall = false
local exportCall = false
local videoCall = false
local callId

local customNumbers = {}

local dynamicNumbers = {}
local lastDynamicId = 0

local customCall
local customCallId
local customAnswered = false
local customForwarded = false

local function resetCustomCall()
    customCall, customCallId = nil, nil
    customAnswered, customForwarded = false, false
end

local function endCustomCall()
    inCall = false
    callId = nil
    resetCustomCall()
    impl('SetPhoneAction', 'default')
    m.UI.Send('call:endCall')

    if not m.phoneState.open then
        impl('PlayCloseAnim')
    end
end

local function customAction(action)
    local entry = customCall
    if not entry then
        return
    end

    if action == 'end' then
        if entry.onEnd then
            Citizen.CreateThreadNow(entry.onEnd)
        end

        m:EmitServer('phone:endCall')
        endCustomCall()
        return
    end

    local key = action:match('^keypad_(.+)$')

    if key then
        if entry.onKeypad then
            Citizen.CreateThreadNow(function()
                entry.onKeypad(key)
            end)
        end
        return
    end

    if entry.onAction then
        entry.onAction(action)
    end
end

local function findCustomNumber(number)
    if customNumbers[number] then
        return customNumbers[number]
    end

    for id, dynamic in pairs(dynamicNumbers) do
        local ok, valid = pcall(dynamic.isValid, number)

        if not ok then
            IO.Warn(('phone: dynamic number validator %d failed: %s'):format(id, tostring(valid)))
        elseif valid then
            return dynamic.customNumber
        end
    end
end

local function startCustomCall(number)
    local entry = type(number) == 'string' and findCustomNumber(number)
    if not entry then
        return false
    end

    local id = 'CUSTOM_NUMBER_' .. math.random(9999999)
    local serverCallId, err = m.AwaitCallback('startCustomCall', number)

    if not serverCallId then
        IO.Debug(('phone: custom call to %s refused: %s'):format(number, tostring(err)))
        m.UI.Send('call:userBusy')
        return true
    end

    inCall = true
    callId = serverCallId
    customCall, customCallId = entry, id
    customAnswered, customForwarded = false, false

    Citizen.CreateThreadNow(function()
        local function isCurrent()
            return customCallId == id
        end

        entry.onCall({
            id = id,
            number = number,
            accept = function()
                if customAnswered or customForwarded or not isCurrent() then
                    return
                end

                if not m.AwaitCallback('answerCustomCall', serverCallId) or not isCurrent() then
                    return
                end

                customAnswered = true
                impl('SetPhoneAction', 'call')
                m.UI.Send('call:connected')
            end,
            deny = function()
                if isCurrent() then
                    m:EmitServer('phone:endCall')
                    endCustomCall()
                end
            end,
            setName = function(name)
                if isCurrent() then
                    m.UI.Send('call:setContactData', { name = name })
                end
            end,
            hasEnded = function()
                return not isCurrent()
            end,
        })
    end)

    return true
end

local function toggleCallOption(data, cb, customName, serverEvent)
    if not callId then
        return cb(false)
    end

    if customCall then
        customAction(customName)

        if not customForwarded then
            return cb(data.toggle)
        end
    end

    m:EmitServer(serverEvent, data.toggle == true)
    cb(data.toggle)
end

local actions <const> = {
    getContacts = function(_, cb)
        cb(m.AwaitCallback('getContacts') or {})
    end,
    toggleFavourite = function(data, cb)
        m.TriggerCallback('toggleFavourite', cb, data.number, data.favourite)
    end,
    toggleBlock = function(data, cb)
        m.TriggerCallback('toggleBlock', cb, data.number, data.blocked)
    end,
    removeContact = function(data, cb)
        m.TriggerCallback('removeContact', cb, data.number)
    end,
    updateContact = function(data, cb)
        m.TriggerCallback('updateContact', cb, data.data)
    end,
    saveContact = function(data, cb)
        m.TriggerCallback('saveContact', cb, data.data)
    end,
    getRecent = function(data, cb)
        m.TriggerCallback('getRecentCalls', cb, data.missed == true, data.lastId)
    end,
    getBlockedNumbers = function(_, cb)
        m.TriggerCallback('getBlockedNumbers', function(rows)
            local numbers = {}

            for i = 1, #(rows or {}) do
                numbers[i] = rows[i].number
            end

            cb(numbers)
        end)
    end,
    toggleMute = function(data, cb)
        toggleCallOption(data, cb, data.toggle and 'mute' or 'unmute', 'phone:phone:toggleMute')
    end,
    toggleSpeaker = function(data, cb)
        toggleCallOption(data, cb, data.toggle and 'enable_speaker' or 'disable_speaker', 'phone:phone:toggleSpeaker')
    end,
    toggleOpenMic = function(data, cb)
        if not callId then
            return cb(false)
        end

        if not customCall or customForwarded then
            m:EmitServer('phone:phone:toggleOpenMic', data.toggle == true)
        end

        cb(data.toggle)
    end,
    sendVoicemail = function(data, cb)
        m.TriggerCallback('sendVoicemail', cb, data.data)
    end,
    getVoiceMails = function(data, cb)
        m.TriggerCallback('getRecentVoicemails', cb, data.page)
    end,
    deleteVoiceMail = function(data, cb)
        m.TriggerCallback('deleteVoiceMail', cb, data.id)
    end,
    keypad = function(data, cb)
        cb('ok')

        if customCall and data.key ~= nil then
            customAction('keypad_' .. tostring(data.key))
        end
    end,
    call = function(data, cb)
        videoCall = data.videoCall == true

        if startCustomCall(data.number or data.company) then
            return cb('CUSTOM_NUMBER')
        end

        cb(m.AwaitCallback('call', data))
    end,
    answerCall = function(data, cb)
        if inCall then
            return cb(false)
        end

        if impl('IsLive') then
            impl('EndLive')
        else
            local live = impl('IsWatchingLive')

            if live then
                m.UI.Send('instagram:liveEnded', live)
            end
        end

        m.TriggerCallback('answerCall', nil, data.callId)
        cb('ok')
    end,
    endCall = function(_, cb)
        m.impl.EndCall()
        cb('ok')
    end,
    flipCamera = function(_, cb)
        impl('ToggleSelfieCam', not impl('IsSelfieCam'))
        cb('ok')
    end,
    requestVideoCall = function(data, cb)
        m.TriggerCallback('requestVideoCall', cb, data.callId, data.peerId)
    end,
    answerVideoRequest = function(data, cb)
        m.TriggerCallback('answerVideoRequest', cb, data.callId, data.accept)

        if data.accept then
            videoCall = true
            impl('EnableWalkableCam')
        end
    end,
    stopVideoCall = function(data, cb)
        m.TriggerCallback('stopVideoCall', cb, data.callId)
    end,
    setGroupVideo = function(data, cb)
        local enabled = data.enabled == true

        if enabled ~= videoCall then
            videoCall = enabled
            impl(enabled and 'EnableWalkableCam' or 'DisableWalkableCam')
        end

        m.TriggerCallback('setGroupVideo', cb, data.callId, enabled, data.peerId)
    end,
    stopRingtone = function(_, cb)
        cb('ok')
    end,
}

m.UI.On('Phone', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = actions[data.action]

    if action then
        action(data, cb)
    end
end)

m:OnNet('phone:phone:setCall', function(data)
    local state = m.phoneState

    if type(data) ~= 'table' or not state.number or not m.bridge.HasPhoneItem(state.number) or state.disabled
        or impl('IsPhoneDead') or customCall or inCall then
        return
    end

    if (impl('GetServiceBars') or 4) == 0 and (not data.company or not cfg.Companies.AllowNoService) then
        return
    end

    if IsPedDeadOrDying(PlayerPedId(), false) then
        return
    end

    videoCall = data.videoCall == true
    m.UI.Send('incomingCall', data)
end)

m:OnNet('phone:phone:enableExportCall', function()
    exportCall = true
end)

m:OnNet('phone:phone:forwardCall', function(forwardedCallId)
    if customCall and callId == forwardedCallId then
        customForwarded = true
    end
end)

m:OnNet('phone:phone:connectCall', function(connectedCallId, isExportCall, participants)
    inCall = true
    callId = connectedCallId

    if customCall then
        customAnswered, customForwarded = true, true
    end

    if isExportCall then
        return
    end

    impl('SetPhoneAction', 'call')
    m.UI.Send('call:connected', participants and { participants = participants } or nil)

    if videoCall then
        impl('EnableWalkableCam')
    end
end)

m:OnNet('phone:phone:participantJoined', function(participant)
    m.UI.Send('call:participantJoined', participant)
end)

m:OnNet('phone:phone:participantLeft', function(source)
    m.UI.Send('call:participantLeft', source)
end)

m:OnNet('phone:phone:participantVideo', function(source, peerId)
    m.UI.Send('call:participantVideo', { source = source, peerId = peerId or false })
end)

m:OnNet('phone:phone:endCall', function()
    local wasInCall, wasVideoCall = inCall, videoCall

    inCall, videoCall, exportCall = false, false, false
    callId = nil
    resetCustomCall()

    if wasInCall then
        impl('SetPhoneAction', 'default')

        if wasVideoCall then
            impl('DisableWalkableCam')
        end

        if not m.phoneState.open then
            impl('PlayCloseAnim')
        end
    end

    m.UI.Send('call:endCall')
end)

m:OnNet('phone:phone:userUnavailable', function()
    m.UI.Send('call:userUnavailable')
end)

m:OnNet('phone:phone:userBusy', function()
    m.UI.Send('call:userBusy')
end)

m:OnNet('phone:phone:videoRequested', function(peerId)
    m.UI.Send('call:videoRequested', peerId)
end)

m:OnNet('phone:phone:videoRequestAnswered', function(accepted)
    m.UI.Send('call:videoRequestAnswered', accepted)

    if accepted then
        videoCall = true
        impl('EnableWalkableCam')
    end
end)

m:OnNet('phone:phone:stopVideoCall', function()
    m.UI.Send('call:stopVideoCall')
    videoCall = false
    impl('DisableWalkableCam')
end)

m:OnNet('phone:phone:contactAdded', function(contact)
    m.UI.Send('phone:contactAdded', contact)
end)

function m.impl.IsInCall()
    return inCall
end

function m.impl.IsInExportCall()
    return exportCall
end

function m.impl.EndCall()
    if customCall then
        customAction('end')
        return
    end

    m:EmitServer('phone:endCall')
end

function m.impl.CreateCall(options)
    assert(type(options) == 'table', 'options must be a table')
    assert(options.number or options.company, 'options must contain either a number or company')

    if not m.phoneState.number then
        return false
    end

    local hideNumber = options.hideNumber

    if hideNumber == nil then
        local settings = m.phoneState.settings
        hideNumber = settings and settings.phone and settings.phone.showCallerId == false
    end

    if options.company then
        local job = tostring(options.company)
        local services = m.GetClientServices and m.GetClientServices() or {}

        for i = 1, #services do
            if services[i].job == job then
                m.UI.Send('call', { company = job, companylabel = services[i].name, hideCallerId = hideNumber == true })
                return true
            end
        end

        IO.Debug(('CreateCall: invalid company %s'):format(job))
        return false
    end

    m.UI.Send('call', { number = options.number, videoCall = options.videoCall == true, hideCallerId = hideNumber == true })

    return true
end

function m.impl.AddContact(contact)
    assert(type(contact) == 'table', 'contact must be a table')
    assert(type(contact.number) == 'string', 'contact.number must be a string')
    assert(type(contact.firstname) == 'string', 'contact.firstname must be a string')

    local saved = m.AwaitCallback('saveContact', contact)

    if saved then
        m.UI.Send('phone:contactAdded', contact)
    end

    return saved == true
end

function m.impl.UpdateContact(contact)
    assert(type(contact) == 'table', 'contact must be a table')
    assert(type(contact.number) == 'string', 'contact.number must be a string')
    assert(type(contact.firstname) == 'string', 'contact.firstname must be a string')

    local data = m.util.deep_clone(contact)
    data.oldNumber = data.oldNumber or data.number

    m.TriggerCallback('updateContact', nil, data)
    m.UI.Send('phone:contactUpdated', contact)

    return true
end

function m.impl.RemoveContact(number)
    assert(type(number) == 'string', 'phoneNumber must be a string')

    m.TriggerCallback('removeContact', nil, number)
    m.UI.Send('phone:contactRemoved', number)

    return true
end

local function isCallable(handler)
    return type(handler) == 'function' or type(handler) == 'table'
end

function m.impl.CreateCustomNumber(number, data)
    assert(type(number) == 'string', 'number must be a string')
    assert(type(data) == 'table', 'data must be a table')
    assert(isCallable(data.onCall), 'data.onCall must be a function')

    if customNumbers[number] then
        return false, 'Number already exists'
    end

    customNumbers[number] = {
        number = number,
        onCall = data.onCall,
        onEnd = data.onEnd,
        onAction = data.onAction,
        onKeypad = data.onKeypad,
    }

    return true
end

function m.impl.RemoveCustomNumber(number)
    assert(type(number) == 'string', 'number must be a string')

    if not customNumbers[number] then
        return false, 'Number does not exist'
    end

    if customCall == customNumbers[number] then
        customAction('end')
    end

    customNumbers[number] = nil

    return true
end

function m.impl.CreateDynamicCustomNumber(validator, data)
    assert(isCallable(validator), 'validator must be a function')
    assert(type(data) == 'table', 'data must be a table')
    assert(isCallable(data.onCall), 'data.onCall must be a function')

    lastDynamicId = lastDynamicId + 1
    dynamicNumbers[lastDynamicId] = { isValid = validator, customNumber = data }

    return lastDynamicId
end

function m.impl.RemoveDynamicCustomNumber(id)
    assert(type(id) == 'number', 'id must be a number')

    if not dynamicNumbers[id] then
        return false, 'Dynamic number does not exist'
    end

    dynamicNumbers[id] = nil

    return true
end

function m.impl.EndCustomCall()
    if not customCall then
        return false
    end

    m:EmitServer('phone:endCall')
    endCustomCall()

    return true
end
