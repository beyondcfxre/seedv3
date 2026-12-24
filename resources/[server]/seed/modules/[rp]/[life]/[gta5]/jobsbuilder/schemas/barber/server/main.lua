--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('barber')

local SCHEMA <const> = 'barber'

local function cfg()
    return s:Get('cfg') or {}
end

local busyChairs = {}
local sessions = {}
local handledBy = {}
local proposals = {}

local function setChair(chairId, playerId)
    busyChairs[chairId] = playerId
    m:EmitClient('barber:updateBusyChairPlayer', -1, chairId, playerId)
end

local function chairOf(playerId)
    for chairId, customer in pairs(busyChairs) do
        if customer == playerId then
            return chairId
        end
    end

    return nil
end

local function endSession(barberId, notifyBarber)
    local session = sessions[barberId]
    sessions[barberId] = nil

    if not session then
        return
    end

    if handledBy[session.customer] == barberId then
        handledBy[session.customer] = nil
    end

    local proposal = proposals[session.customer]
    if proposal and proposal.barberId == barberId then
        proposals[session.customer] = nil
    end

    if notifyBarber and SEED.GetPlayer(barberId) then
        m:EmitClient('barber:stopBarberSession', barberId)
    end
end

local function leaveChair(playerId)
    local chairId = chairOf(playerId)

    if chairId then
        setChair(chairId, nil)
    end

    local barberId = handledBy[playerId]
    if barberId then
        endSession(barberId, true)
    end

    proposals[playerId] = nil
end

m:OnNetCb('barber:canEnterChair', function(playerId, reply, chairId)
    if type(chairId) ~= 'string' or #chairId > 64 or busyChairs[chairId] or chairOf(playerId) or sessions[playerId] then
        return reply(false)
    end

    setChair(chairId, playerId)
    reply(true)
end)

m:OnNet('barber:leftChair', function(playerId)
    leaveChair(playerId)
end)

m:OnNetCb('barber:handleCustomer', function(playerId, reply, jobId, chairId)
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

    m:EmitClient('barber:setPlayerAsHandled', customer)
    reply(nil, character.skin or {})
end)

local function sessionOf(barberId, jobId)
    local session = sessions[barberId]

    if not session or session.jobId ~= jobId or not SEED.GetPlayer(session.customer) then
        return nil
    end

    return session
end

m:OnNet('barber:previewOnCustomer', function(playerId, jobId, look)
    local session = sessionOf(playerId, jobId)

    if session and type(look) == 'table' then
        m:EmitClient('barber:previewLook', session.customer, look)
    end
end)

m:OnNetCb('barber:proposeBasketToCustomer', function(playerId, reply, jobId, basket)
    local session = sessionOf(playerId, jobId)
    local barbers = Modules.Get('barbers-gta5')

    if not session or not barbers or not barbers.IsValidBasket or not barbers.IsValidBasket(basket) then
        return reply(0x1)
    end

    if proposals[session.customer] then
        return reply(0x1)
    end

    proposals[session.customer] = { barberId = playerId, jobId = jobId, basket = barbers.NormalizeBasket(basket) }
    m:EmitClient('barber:sendBasketProposalToCustomer', session.customer, basket)

    reply(nil)
end)

m:OnNetCb('barber:acceptBasketProposal', function(playerId, reply, paymentMethod)
    local proposal = proposals[playerId]
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local barbers = Modules.Get('barbers-gta5')

    proposals[playerId] = nil

    if not proposal or not character or not barbers or sessions[proposal.barberId] == nil then
        return reply(0x1)
    end

    if cfg().UseAutomaticPaymentSystem then
        local price = barbers.GetCharacterBasketPrice(character, proposal.basket)

        if price > 0 then
            local gateway = Modules.Get('payment-gateway-gta5')

            if not gateway or not gateway.Charge(player, price, paymentMethod, { reason = 'barber' }) then
                m:EmitClient('barber:proposalAnswered', proposal.barberId, false)
                return reply(0x2)
            end

            local share = math.floor(price * (tonumber(cfg().BasketSocietyPercentage) or 50) / 100)
            if share > 0 then
                gateway.CreditSociety(proposal.jobId, share, 'barber')
            end
        end
    end

    barbers.ApplyBasketToCharacter(character, proposal.basket)
    m:EmitClient('barber:proposalAnswered', proposal.barberId, true)

    reply(nil)
end)

m:OnNet('barber:denyBasketProposal', function(playerId)
    local proposal = proposals[playerId]
    proposals[playerId] = nil

    if proposal and SEED.GetPlayer(proposal.barberId) then
        m:EmitClient('barber:proposalAnswered', proposal.barberId, false)
    end
end)

m:OnNet('barber:stopSession', function(playerId)
    endSession(playerId, false)
end)

SEED.On('player:characterSelected', function(player)
    m:EmitClient('barber:updateBusyChairs', player.source, busyChairs)
end)

SEED.On('player:dropped', function(player)
    if not player then
        return
    end

    local playerId = player.source

    leaveChair(playerId)

    endSession(playerId, false)
end)

IO.Info('jobsbuilder: barber server ready')
