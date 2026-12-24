--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('player-parties')

if not m then
    return
end

local PlayerParty = SEED.Classes.PlayerParty

local partyByPlayer = {}
local invitations = {}

local ERROR_GENERIC <const> = 0x1
local ERROR_ALREADY_IN_GAME <const> = 0x2
local ERROR_PLAYER_ALREADY_IN_GAME <const> = 0x3
local ERROR_ALREADY_INVITED <const> = 0x4

local INVITE_LIFETIME <const> = 60 * 1000

function m.GetParty(playerId)
    return partyByPlayer[playerId]
end

function m.GetPartyById(partyId)
    return PlayerParty.List[partyId]
end

local function broadcast(party, eventName, ...)
    local players = party:GetPlayers()

    if #players > 0 then
        m:EmitClients(eventName, players, ...)
    end
end

local function sendParty(playerId)
    local party = partyByPlayer[playerId]

    if party then
        m:EmitClient('setParty', playerId, party:ToClientData())
    end
end

local function syncParty(party)
    for playerId in pairs(party.players) do
        sendParty(playerId)
    end
end

local function sendInvitation(playerId, hostServerId, partyType)
    local host = SEED.GetPlayer(hostServerId)

    invitations[playerId] = {
        hostId = hostServerId,
        expiresAt = GetGameTimer() + INVITE_LIFETIME,
        partyType = partyType,
    }

    m:EmitClient('invited', playerId, hostServerId, host and (host:GetFullName() or host:GetName()) or 'Unknown', partyType)
end

local function removeFromParty(party, playerId)
    party:RemovePlayer(playerId)
    partyByPlayer[playerId] = nil

    m:EmitClient('partyRemoved', playerId)

    if party.destroyed then
        return
    end

    if party:Count() == 0 then
        party:Destroy()
        return
    end

    broadcast(party, 'playerLeft', playerId, party.playerHostServerId)
    syncParty(party)
end

function m.CreateParty(hostServerId, partyType, extra)
    if partyByPlayer[hostServerId] then
        return nil
    end

    local party = PlayerParty(partyType, hostServerId, extra)
    party:AddPlayer(hostServerId)
    partyByPlayer[hostServerId] = party

    sendParty(hostServerId)
    return party
end

function m.AddPlayerToParty(party, playerId, state)
    if partyByPlayer[playerId] or party.destroyed then
        return false
    end

    party:AddPlayer(playerId, state)
    partyByPlayer[playerId] = party

    sendParty(playerId)

    local others = {}

    for memberId in pairs(party.players) do
        if memberId ~= playerId then
            others[#others + 1] = memberId
        end
    end

    local player = SEED.GetPlayer(playerId)
    local playerState = party.players[playerId]

    if #others > 0 then
        m:EmitClients('playerJoined', others, playerId, nil, playerState)
    end

    SEED.Emit('party:playerJoined', party, player, playerState)
    return true
end

function m.LeaveParty(playerId)
    local party = partyByPlayer[playerId]

    if not party then
        return false
    end

    removeFromParty(party, playerId)
    return true
end

function m.SetPartyState(party, state)
    party:SetState(state)
    broadcast(party, 'stateChanged', state)
    SEED.Emit('party:stateChanged', party, state)
end

local function invite(hostServerId, targetServerId)
    local party = partyByPlayer[hostServerId]

    if not party then
        return ERROR_GENERIC
    end

    if party.playerHostServerId ~= hostServerId then
        return ERROR_GENERIC
    end

    if partyByPlayer[targetServerId] then
        return ERROR_PLAYER_ALREADY_IN_GAME
    end

    local pending = invitations[targetServerId]

    if pending and pending.hostId == hostServerId and pending.expiresAt > GetGameTimer() then
        return ERROR_ALREADY_INVITED
    end

    sendInvitation(targetServerId, hostServerId, party.type)
    return nil
end

m:OnNetCb('invitePlayerToParty', function(playerId, reply, targetServerId)
    targetServerId = tonumber(targetServerId)

    if not targetServerId or not SEED.GetPlayer(targetServerId) then
        return reply(ERROR_GENERIC)
    end

    reply(invite(playerId, targetServerId))
end)

m:OnNetCb('leaveParty', function(playerId, reply)
    if not partyByPlayer[playerId] then
        return reply(ERROR_GENERIC)
    end

    m.LeaveParty(playerId)
    reply(nil)
end)

m:OnNetCb('startParty', function(playerId, reply)
    local party = partyByPlayer[playerId]

    if not party then
        return reply(ERROR_GENERIC)
    end

    if party.playerHostServerId ~= playerId then
        return reply(ERROR_GENERIC)
    end

    if party.state == 2 then
        return reply(ERROR_ALREADY_IN_GAME)
    end

    m.SetPartyState(party, 2)

    reply(nil)
end)

m:OnNetCb('endParty', function(playerId, reply)
    local party = partyByPlayer[playerId]

    if not party then
        return reply(ERROR_GENERIC)
    end

    if party.playerHostServerId ~= playerId then
        return reply(ERROR_GENERIC)
    end

    local members = party:GetPlayers()

    for i = 1, #members do
        local memberId = members[i]
        partyByPlayer[memberId] = nil
        m:EmitClient('partyRemoved', memberId)
    end

    party:Destroy()
    reply(nil)
end)

m:OnNet('acceptPartyInvitation', function(playerId, hostServerId)
    hostServerId = tonumber(hostServerId)

    local invitation = invitations[playerId]

    if not invitation or invitation.hostId ~= hostServerId or invitation.expiresAt <= GetGameTimer() then
        return
    end

    invitations[playerId] = nil

    local party = partyByPlayer[hostServerId]

    if not party then
        m:EmitClient('partyRemoved', playerId)
        return
    end

    if partyByPlayer[playerId] or party.state == 2 then
        return
    end

    m.AddPlayerToParty(party, playerId)
end)

m:OnNet('declinePartyInvitation', function(playerId, hostServerId)
    local invitation = invitations[playerId]

    if invitation and invitation.hostId == tonumber(hostServerId) then
        invitations[playerId] = nil
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    invitations[src] = nil

    local party = partyByPlayer[src]

    if party then
        removeFromParty(party, src)
    end
end)

CreateThread(function()
    while true do
        Wait(30 * 1000)

        local now = GetGameTimer()

        for playerId, invitation in pairs(invitations) do
            if invitation.expiresAt <= now or not partyByPlayer[invitation.hostId] then
                invitations[playerId] = nil
            end
        end
    end
end)

exports('GetParty', m.GetParty)
exports('CreateParty', m.CreateParty)
exports('AddPlayerToParty', m.AddPlayerToParty)
exports('LeaveParty', m.LeaveParty)
