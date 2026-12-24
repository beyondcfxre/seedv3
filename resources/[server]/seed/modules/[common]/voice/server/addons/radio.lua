--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('voice')

if not m then
    return
end

local MAX_CHANNEL <const> = 999

local radios = {}

local nearSpeakers = {}

local function stateOf(playerId)
    local state = radios[playerId]

    if not state then
        state = { channel = 0, talking = false, speaker = false }
        radios[playerId] = state
    end

    return state
end

local function members(channel, except)
    local ids = {}

    for playerId, state in pairs(radios) do
        if state.channel == channel and playerId ~= except then
            ids[#ids + 1] = playerId
        end
    end

    return ids
end

local function buildSync(playerId)
    local state = stateOf(playerId)
    local data = {}
    local listeners = {}

    for memberId, member in pairs(radios) do
        if memberId ~= playerId and member.channel == state.channel and state.channel > 0 then
            data[memberId] = member.talking == true
            listeners[#listeners + 1] = memberId
        end
    end

    return data, listeners
end

local function syncPlayer(playerId)
    local state = stateOf(playerId)

    if state.channel <= 0 then
        return
    end

    local data, listeners = buildSync(playerId)
    m:EmitClient('radio:sync', playerId, data, listeners)
end

local function syncChannel(channel)
    if channel <= 0 then
        return
    end

    for _, playerId in ipairs(members(channel)) do
        syncPlayer(playerId)
    end
end

local function announceTalking(playerId, enabled)
    local state = stateOf(playerId)

    if state.channel <= 0 then
        return
    end

    state.talking = enabled

    local speakerIds = {}

    for _, memberId in ipairs(members(state.channel, playerId)) do
        m:EmitClient('radio:talking', memberId, playerId, enabled)

        if stateOf(memberId).speaker then
            speakerIds[#speakerIds + 1] = memberId
        end
    end

    if not next(speakerIds) then
        return
    end

    for speakerId, listenersNear in pairs(nearSpeakers) do
        if stateOf(speakerId).speaker and stateOf(speakerId).channel == state.channel then
            for listenerId in pairs(listenersNear) do
                if stateOf(listenerId).channel == state.channel then
                    m:EmitClient('radio:speakerTalking', listenerId, playerId, enabled, speakerIds)
                end
            end
        end
    end
end

function m.RadioSetChannel(playerId, channel, silent)
    channel = math.floor(tonumber(channel) or 0)

    if channel < 0 then
        channel = 0
    elseif channel > MAX_CHANNEL then
        channel = MAX_CHANNEL
    end

    local state = stateOf(playerId)
    local oldChannel = state.channel

    if oldChannel == channel and channel > 0 then
        m.RadioLeaveChannel(playerId, true)
        state = stateOf(playerId)
    elseif oldChannel > 0 then
        m.RadioLeaveChannel(playerId, true)
        state = stateOf(playerId)
    end

    state.channel = channel

    if channel <= 0 then
        m:EmitClient('radio:markChannel', playerId, 0)
        return
    end

    m:EmitClient('radio:markChannel', playerId, channel)

    for _, memberId in ipairs(members(channel, playerId)) do
        m:EmitClient('radio:addPlayer', memberId, playerId)
        m:EmitClient('radio:addListener', memberId, playerId)
    end

    syncPlayer(playerId)
    syncChannel(channel)

    if not silent then
        IO.Debug(('voice: %d joined radio channel %d'):format(playerId, channel))
    end
end

function m.RadioLeaveChannel(playerId, silent)
    local state = radios[playerId]

    if not state or state.channel <= 0 then
        if state then
            state.channel = 0
            state.talking = false
        end
        return
    end

    local channel = state.channel
    state.channel = 0
    state.talking = false
    state.speaker = false

    for _, memberId in ipairs(members(channel)) do
        m:EmitClient('radio:removePlayer', memberId, playerId)
        m:EmitClient('radio:removeListener', memberId, playerId)
    end

    if not silent then
        m:EmitClient('radio:markChannel', playerId, 0)
    end
end

function m.GetRadioChannel(playerId)
    return stateOf(playerId).channel
end

function m.IsRadioTalking(playerId)
    return stateOf(playerId).talking
end

m:OnNet('radio:setChannel', function(playerId, channel)
    if GetConvarBool('voice_radioEnabled', true) == false then
        return
    end

    channel = Utils.ValidateInteger(channel, 0, MAX_CHANNEL)

    if channel == nil then
        return
    end

    m.RadioSetChannel(playerId, channel)
end)

m:OnNet('radio:talking', function(playerId, enabled)
    local state = stateOf(playerId)

    if state.channel <= 0 then
        return
    end

    if m.IsMuted(playerId) then
        enabled = false
    end

    announceTalking(playerId, enabled == true)
end)

m:OnNet('radio:talkAnim', function(playerId, emoteId)
    local state = stateOf(playerId)

    if state.channel <= 0 or (type(emoteId) ~= 'number' and type(emoteId) ~= 'string') or (type(emoteId) == 'string' and #emoteId > 64) then
        return
    end

    for _, memberId in ipairs(members(state.channel, playerId)) do
        m:EmitClient('radio:talkAnim', memberId, playerId, emoteId)
    end
end)

m:OnNet('radio:setSpeaker', function(playerId, enabled)
    local state = stateOf(playerId)

    if state.channel <= 0 then
        return
    end

    state.speaker = enabled == true

    if not state.speaker then
        nearSpeakers[playerId] = nil
    end
end)

m:OnNet('radio:enteredSpeaker', function(playerId, speakerId)
    if type(speakerId) ~= 'number' or speakerId == playerId or not radios[speakerId] then
        return
    end

    nearSpeakers[speakerId] = nearSpeakers[speakerId] or {}
    nearSpeakers[speakerId][playerId] = true
end)

m:OnNet('radio:leftSpeaker', function(playerId, speakerId)
    if nearSpeakers[speakerId] then
        nearSpeakers[speakerId][playerId] = nil

        if not next(nearSpeakers[speakerId]) then
            nearSpeakers[speakerId] = nil
        end
    end
end)

function m.OnPlayerDropped(playerId)
    m.RadioLeaveChannel(playerId, true)
    radios[playerId] = nil
    nearSpeakers[playerId] = nil

    for _, listeners in pairs(nearSpeakers) do
        listeners[playerId] = nil
    end
end

exports('radioSetChannel', m.RadioSetChannel)
exports('getRadioChannel', m.GetRadioChannel)
