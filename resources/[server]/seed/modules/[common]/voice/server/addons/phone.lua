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

local MAX_CHANNEL <const> = 4095

local phones = {}

local membersByChannel = {}

local function stateOf(playerId)
    local state = phones[playerId]

    if not state then
        state = { channel = 0, talking = false }
        phones[playerId] = state
    end

    return state
end

local function members(channel)
    local ids = {}

    for playerId in pairs(membersByChannel[channel] or {}) do
        ids[#ids + 1] = playerId
    end

    return ids
end

local function buildData(channel, except)
    local data = {}

    for _, memberId in ipairs(members(channel)) do
        if memberId ~= except then
            data[memberId] = stateOf(memberId).talking == true
        end
    end

    return data
end

local function syncChannel(channel)
    for _, memberId in ipairs(members(channel)) do
        m:EmitClient('phone:sync', memberId, buildData(channel, memberId))
    end
end

function m.SetPhoneChannel(playerId, channel)
    channel = math.floor(tonumber(channel) or 0)

    if channel < 0 then
        channel = 0
    elseif channel > MAX_CHANNEL then
        channel = MAX_CHANNEL
    end

    local state = stateOf(playerId)
    local oldChannel = state.channel

    if oldChannel > 0 then
        membersByChannel[oldChannel] = membersByChannel[oldChannel] or {}
        membersByChannel[oldChannel][playerId] = nil

        for _, memberId in ipairs(members(oldChannel)) do
            m:EmitClient('phone:removePlayer', memberId, playerId)
        end

        if not next(membersByChannel[oldChannel]) then
            membersByChannel[oldChannel] = nil
        end

        syncChannel(oldChannel)
    end

    state.channel = 0
    state.talking = false

    m:EmitClient('phone:markChannel', playerId, 0)

    if channel <= 0 then
        return
    end

    membersByChannel[channel] = membersByChannel[channel] or {}
    membersByChannel[channel][playerId] = true

    state.channel = channel

    m:EmitClient('phone:markChannel', playerId, channel)

    for _, memberId in ipairs(members(channel)) do
        if memberId ~= playerId then
            m:EmitClient('phone:addPlayer', memberId, playerId)
        end
    end

    m:EmitClient('phone:sync', playerId, buildData(channel, playerId))
    syncChannel(channel)

    IO.Debug(('voice: %d joined phone channel %d'):format(playerId, channel))
end

m.SetPlayerPhone = m.SetPhoneChannel
m.AddPlayerToPhone = m.SetPhoneChannel

function m.GetPhoneChannel(playerId)
    return stateOf(playerId).channel
end

m:OnNet('phone:talking', function(playerId, enabled)
    local state = stateOf(playerId)

    if state.channel <= 0 then
        return
    end

    state.talking = (enabled == true) and not m.IsMuted(playerId)

    for _, memberId in ipairs(members(state.channel)) do
        if memberId ~= playerId then
            m:EmitClient('phone:talking', memberId, playerId, state.talking)
        end
    end
end)

function m.OnPhonePlayerDropped(playerId)
    m.SetPhoneChannel(playerId, 0)
    phones[playerId] = nil
end

exports('setPhoneChannel', m.SetPhoneChannel)
exports('getPhoneChannel', m.GetPhoneChannel)
