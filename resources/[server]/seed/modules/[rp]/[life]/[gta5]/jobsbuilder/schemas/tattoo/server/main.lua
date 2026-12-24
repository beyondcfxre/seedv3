--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local SCHEMA <const> = 'tattoo'

local busyChairs = {}
local sessions = {}
local handledBy = {}
local proposals = {}

local function hashOf(value)
    if type(value) == 'string' then
        return math.tointeger(tonumber(value)) or GetHashKey(value)
    end

    return type(value) == 'number' and value == value and value > -2 ^ 53 and value < 2 ^ 53 and math.tointeger(math.floor(value)) or nil
end

local function setChair(chairId, playerId)
    busyChairs[chairId] = playerId
    m:EmitClient('tattoo:updateBusyChairPlayer', -1, chairId, playerId)
end

local function chairOf(playerId)
    for chairId, customer in pairs(busyChairs) do
        if customer == playerId then
            return chairId
        end
    end

    return nil
end

local function endSession(tattooistId, notify)
    local session = sessions[tattooistId]
    sessions[tattooistId] = nil

    if not session then
        return
    end

    if handledBy[session.customer] == tattooistId then
        handledBy[session.customer] = nil
    end

    local proposal = proposals[session.customer]
    if proposal and proposal.tattooistId == tattooistId then
        proposals[session.customer] = nil
    end

    if SEED.GetPlayer(session.customer) then
        m:EmitClient('tattoo:restoreTattoos', session.customer)
    end

    if notify and SEED.GetPlayer(tattooistId) then
        m:EmitClient('tattoo:stopTattooistSession', tattooistId)
    end
end

local function leaveChair(playerId)
    local chairId = chairOf(playerId)

    if chairId then
        setChair(chairId, nil)
    end

    local tattooistId = handledBy[playerId]
    if tattooistId then
        endSession(tattooistId, true)
    end

    proposals[playerId] = nil
end

local function sessionOf(tattooistId, jobId)
    local session = sessions[tattooistId]

    if not session or session.jobId ~= jobId or not SEED.GetPlayer(session.customer) then
        return nil
    end

    return session
end

local function hasTattoo(character, collection, preset)
    for _, decoration in ipairs(character.skin and character.skin.decorations or {}) do
        if (decoration.collectionHash & 0xFFFFFFFF) == (collection & 0xFFFFFFFF) and (decoration.nameHash & 0xFFFFFFFF) == (preset & 0xFFFFFFFF) then
            return true
        end
    end

    return false
end

m:OnNetCb('tattoo:canEnterChair', function(playerId, reply, chairId)
    if type(chairId) ~= 'string' or #chairId > 64 or busyChairs[chairId] or chairOf(playerId) or sessions[playerId] then
        return reply(false)
    end

    setChair(chairId, playerId)
    reply(true)
end)

m:OnNet('tattoo:leftChair', function(playerId)
    leaveChair(playerId)
end)

m:OnNetCb('tattoo:handleCustomer', function(playerId, reply, jobId, chairId)
    local player = SEED.GetPlayer(playerId)
    local customer = type(chairId) == 'string' and busyChairs[chairId]

    if not player or not m.CheckJob(player, jobId, SCHEMA, true) or type(chairId) ~= 'string' or chairId:sub(1, #tostring(jobId) + 1) ~= tostring(jobId) .. ':' then
        return reply(0x1)
    end

    local target = customer and SEED.GetPlayer(customer)
    local character = target and target:GetCharacter()

    if not character or customer == playerId or handledBy[customer] or sessions[playerId] or m.Distance(playerId, customer) > 5.0 then
        return reply(0x1)
    end

    sessions[playerId] = { chairId = chairId, customer = customer, jobId = jobId }
    handledBy[customer] = playerId

    m:EmitClient('tattoo:setPlayerAsHandled', customer)
    reply(nil, character.skin and character.skin.decorations or {})
end)

m:OnNet('tattoo:tryToApplyToCustomer', function(playerId, jobId, collection, preset, facing, updateGroup)
    local session = sessionOf(playerId, jobId)
    collection, preset = hashOf(collection), hashOf(preset)

    if session and collection and preset then
        m:EmitClient('tattoo:applyToCustomer', session.customer, collection, preset, facing, updateGroup)
    end
end)

m:OnNet('tattoo:clearCustomerPreview', function(playerId, jobId)
    local session = sessionOf(playerId, jobId)

    if session then
        m:EmitClient('tattoo:clearPreview', session.customer)
    end
end)

m:OnNet('tattoo:restoreCustomerTattoos', function(playerId, jobId)
    local session = sessionOf(playerId, jobId)

    if session then
        m:EmitClient('tattoo:restoreTattoos', session.customer)
    end
end)

m:OnNetCb('tattoo:proposeTattoo', function(playerId, reply, jobId, collection, preset)
    local session = sessionOf(playerId, jobId)
    collection, preset = hashOf(collection), hashOf(preset)

    local target = session and SEED.GetPlayer(session.customer)
    local character = target and target:GetCharacter()

    if not character or not collection or not preset or proposals[session.customer] then
        return reply(0x1)
    end

    local isRemoval = hasTattoo(character, collection, preset)

    proposals[session.customer] = { tattooistId = playerId, collection = collection, preset = preset, isRemoval = isRemoval }
    m:EmitClient('tattoo:sendTattooProposal', session.customer, collection, preset, isRemoval)

    reply(nil)
end)

m:OnNetCb('tattoo:acceptProposal', function(playerId, reply)
    local proposal = proposals[playerId]
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local tattoos = Modules.Get('tattoos-gta5')

    proposals[playerId] = nil

    if not proposal or not character or not tattoos or not sessions[proposal.tattooistId] then
        return reply(0x1)
    end

    if proposal.isRemoval then
        tattoos.RemoveCharacterTattoo(character, proposal.collection, proposal.preset)
    else
        tattoos.AddCharacterTattoo(character, proposal.collection, proposal.preset)
    end

    SEED.SaveCharacter(character)
    m:EmitClient('tattoo:proposalAnswered', proposal.tattooistId, true)

    reply(nil)
end)

m:OnNet('tattoo:denyProposal', function(playerId)
    local proposal = proposals[playerId]
    proposals[playerId] = nil

    if proposal and SEED.GetPlayer(proposal.tattooistId) then
        m:EmitClient('tattoo:proposalAnswered', proposal.tattooistId, false)
    end
end)

m:OnNet('tattoo:stopSession', function(playerId)
    endSession(playerId, false)
end)

SEED.On('player:characterSelected', function(player)
    m:EmitClient('tattoo:updateBusyChairs', player.source, busyChairs)
end)

SEED.On('player:dropped', function(player)
    if player then
        leaveChair(player.source)
        endSession(player.source, false)
    end
end)

IO.Info('jobsbuilder: tattoo server ready')
