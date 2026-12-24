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

local RECORD_RANGE <const> = 30.0
local VIEW_RANGE <const> = 4.0
local VIEW_MAX_VIEWERS <const> = 3

local peerOwner = {}
local peersOf = {}

local function distance(a, b)
    local pedA, pedB = GetPlayerPed(a), GetPlayerPed(b)

    if pedA == 0 or pedB == 0 then
        return math.huge
    end

    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB))
end

local viewing = {}
local viewersOf = {}
local asked = {}

local function turnCredentials()
    local urls = GetConvar('phone_turn_urls', '')
    local username = GetConvar('phone_turn_username', '')
    local credential = GetConvar('phone_turn_credential', '')

    if urls == '' or username == '' then
        return nil
    end

    local list = {}

    for url in urls:gmatch('[^;%s]+') do
        list[#list + 1] = url
    end

    return { urls = list, username = username, credential = credential }
end

GlobalState['phone:viewTurn'] = turnCredentials() ~= nil

local function endView(viewer, notifyViewer, notifyTarget)
    local target = viewing[viewer]

    if not target then
        return
    end

    viewing[viewer] = nil

    local viewers = viewersOf[target]

    if viewers then
        viewers[viewer] = nil

        if next(viewers) == nil then
            viewersOf[target] = nil

            if notifyTarget and GetPlayerName(target) then
                m:EmitClient('phone:view:mirror', target, false)
            end
        end
    end

    if notifyViewer and GetPlayerName(viewer) then
        m:EmitClient('phone:view:stop', viewer)
    end
end

m:OnNet('phone:view:request', function(source, target)
    target = tonumber(target)

    if not target or target == source or not GetPlayerName(target) or not GlobalState['phone:viewTurn'] then
        return
    end

    if not Player(target).state.phoneOpen or distance(source, target) > VIEW_RANGE then
        return m:EmitClient('phone:view:unavailable', source)
    end

    local count = 0

    for _ in pairs(viewersOf[target] or {}) do
        count = count + 1
    end

    if count >= VIEW_MAX_VIEWERS then
        return m:EmitClient('phone:view:full', source)
    end

    endView(source, false, true)
    asked[source] = target
    m:EmitClient('phone:view:ask', target, source)
end)

m:OnNet('phone:view:answer', function(source, requester, accepted)
    requester = tonumber(requester)

    if not requester or asked[requester] ~= source then
        return
    end

    asked[requester] = nil

    if not accepted or not GetPlayerName(requester) or distance(source, requester) > VIEW_RANGE then
        return m:EmitClient('phone:view:unavailable', requester)
    end

    local turn = turnCredentials()

    if not turn then
        return m:EmitClient('phone:view:unavailable', requester)
    end

    viewing[requester] = source
    viewersOf[source] = viewersOf[source] or {}
    viewersOf[source][requester] = true

    m:EmitClient('phone:view:start', requester, source, turn)
    m:EmitClient('phone:view:mirror', source, true, requester, turn)
end)

m:OnNet('phone:view:peer', function(source, peerId, viewer)
    viewer = tonumber(viewer)

    if type(peerId) == 'string' and viewer and viewing[viewer] == source then
        m:EmitClient('phone:view:peer', viewer, peerId)
    end
end)

m:OnNet('phone:view:stop', function(source)
    endView(source, false, true)
end)

AddStateBagChangeHandler('phoneOpen', nil, function(bagName, _, value)
    if value then
        return
    end

    local target = tonumber(bagName:match('^player:(%d+)$'))

    for viewer in pairs(target and viewersOf[target] or {}) do
        endView(viewer, true, false)
    end

    if target and viewersOf[target] == nil and GetPlayerName(target) then
        m:EmitClient('phone:view:mirror', target, false)
    end
end)

m:OnNet('phone:setListeningPeerId', function(source, peerId)
    local state = Player(source).state

    if type(peerId) == 'string' and peerOwner[peerId] == source then
        state:set('listeningPeerId', peerId, true)
    else
        state:set('listeningPeerId', nil, true)
    end
end)

local function mayConnect(a, b, targetPeer)
    local call = m.IsInCall and m.IsInCall(a)

    if call and call.answered and (call.caller.source == b or (call.callee and call.callee.source == b)) then
        return true
    end

    if m.sv.SharesLive and m.sv.SharesLive(a, b) then
        return true
    end

    local recorderA = Player(a).state.listeningPeerId
    local recorderB = Player(b).state.listeningPeerId

    if (recorderA or recorderB == targetPeer) and distance(a, b) <= RECORD_RANGE then
        return true
    end

    return viewing[a] == b or viewing[b] == a
end

m:OnNet('phone:webrtc:createdPeer', function(source, peerId)
    if type(peerId) ~= 'string' or #peerId > 64 or (peerOwner[peerId] and peerOwner[peerId] ~= source) then
        return
    end

    local owned = peersOf[source] or {}
    local count = 0

    for _ in pairs(owned) do
        count = count + 1
    end

    if count >= 16 then
        return
    end

    peerOwner[peerId] = source
    owned[peerId] = true
    peersOf[source] = owned
end)

m:OnNet('phone:webrtc:deletedPeer', function(source, peerId)
    if type(peerId) == 'string' and peerOwner[peerId] == source then
        peerOwner[peerId] = nil
        peersOf[source][peerId] = nil

        if Player(source).state.listeningPeerId == peerId then
            Player(source).state:set('listeningPeerId', nil, true)
        end
    end
end)

m:OnNet('phone:webrtc:signal', function(source, from, target, signalData)
    if type(from) ~= 'string' or type(target) ~= 'string' or peerOwner[from] ~= source then
        return
    end

    local other = peerOwner[target]

    if not other or other == source or not mayConnect(source, other, target) then
        return
    end

    m:EmitClient('phone:webrtc:signal', other, { from = from, target = target, signalData = signalData })
end)

local routed = {}

local function otherParty(speaker)
    local call = m.IsInCall and m.IsInCall(speaker)

    if not call or not call.answered then
        return nil
    end

    if call.caller.source == speaker then
        return call.callee and call.callee.source
    end

    return call.caller.source
end

m:OnNet('phone:phone:enteredCallProximity', function(source, speaker)
    speaker = tonumber(speaker)

    local call = speaker and m.IsInCall and m.IsInCall(speaker)
    local other = speaker and otherParty(speaker)

    if not call or not other or other == source or distance(source, speaker) > 12.0 then
        return
    end

    routed[source] = routed[source] or {}

    if routed[source][speaker] then
        return
    end

    routed[source][speaker] = other

    if call.speaker and call.speaker[speaker] then
        m:EmitClient('phone:phone:addVoiceTarget', other, { sources = { source } })
    end

    if call.openMic and call.openMic[speaker] then
        m:EmitClient('phone:phone:addVoiceTarget', source, { sources = { other } })
    end
end)

local function leaveProximity(source, speaker)
    local other = routed[source] and routed[source][speaker]

    if not other then
        return
    end

    routed[source][speaker] = nil

    if GetPlayerName(other) then
        m:EmitClient('phone:phone:removeVoiceTarget', other, { source })
    end

    if GetPlayerName(source) then
        m:EmitClient('phone:phone:removeVoiceTarget', source, { other })
    end
end

m:OnNet('phone:phone:leftCallProximity', function(source, speaker)
    leaveProximity(source, tonumber(speaker))
end)

m:On('callEnded', function(call)
    local parties = { [call.caller.source] = true }

    if call.callee and call.callee.source then
        parties[call.callee.source] = true
    end

    for listener, speakers in pairs(routed) do
        for speaker in pairs(speakers) do
            if parties[speaker] then
                leaveProximity(listener, speaker)
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source

    for peerId in pairs(peersOf[src] or {}) do
        peerOwner[peerId] = nil
    end

    peersOf[src] = nil
    asked[src] = nil
    endView(src, false, true)

    for viewer in pairs(viewersOf[src] or {}) do
        endView(viewer, true, false)
    end

    for speaker in pairs(routed[src] or {}) do
        leaveProximity(src, speaker)
    end

    routed[src] = nil

    for listener, speakers in pairs(routed) do
        if speakers[src] then
            leaveProximity(listener, src)
        end
    end
end)
