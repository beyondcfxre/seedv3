--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('sitprops')

if not m then
    return
end

local ATTACH_REACH <const> = 3.0
local MAX_PROP_KEY_LENGTH <const> = 96

local function validPlayer(playerId)
    if type(playerId) ~= 'number' then
        return nil
    end

    return SEED.GetPlayer(math.tointeger(playerId))
end

local function inReach(carrier, target)
    return #(carrier:GetCoords() - target:GetCoords()) <= ATTACH_REACH
end

local function isAttached(target)
    return target:GetSession('sitPropAttached') == true
end

function m.SeatEscorted(target, prop, benchX, seatIndex)
    if not target or type(prop) ~= 'table' or type(prop.key) ~= 'string' or #prop.key > MAX_PROP_KEY_LENGTH then
        return false
    end

    if isAttached(target) then
        return false
    end

    target:SetSession('sitPropAttached', true)
    target:SetSession('sitPropKey', prop.key)

    Player(target.source).state.attachedToProp = true

    m:EmitClient('seatEscorted', target.source, prop, benchX, seatIndex)

    return true
end

function m.ReleaseEscorted(target)
    if not target or not isAttached(target) then
        return false
    end

    target:ClearSession('sitPropAttached')
    target:ClearSession('sitPropKey')

    Player(target.source).state.attachedToProp = nil

    m:EmitClient('releaseEscorted', target.source)

    return true
end

m:OnNetCb('sitprops:attachToProp', function(carrierId, reply, targetId, prop, benchX, seatIndex)
    local carrier = validPlayer(carrierId)
    local target = validPlayer(targetId)

    if not carrier or not target then
        return reply(m.Errors and m.Errors.GENERIC or 0x1)
    end

    if carrier.source == target.source then
        return reply(m.Errors and m.Errors.GENERIC or 0x1)
    end

    if not inReach(carrier, target) then
        return reply(m.Errors and m.Errors.TOO_FAR or 0x2)
    end

    if isAttached(target) then
        return reply(m.Errors and m.Errors.ATTACHED or 0x5)
    end

    if type(prop) ~= 'table' or type(prop.key) ~= 'string' then
        return reply(m.Errors and m.Errors.GENERIC or 0x1)
    end

    local reserved, usedBenchX, usedSeatIndex = m.ReserveSeatFor(target.source, prop.key, {})

    if not reserved then
        return reply(m.Errors and m.Errors.SEAT_TAKEN or 0x4)
    end

    if not m.SeatEscorted(target, prop, usedBenchX or benchX, usedSeatIndex or seatIndex) then
        m.ReleaseSeat(target.source)
        return reply(m.Errors and m.Errors.GENERIC or 0x1)
    end

    reply(nil)
end)

m:OnNetCb('sitprops:detachFromProp', function(carrierId, reply, targetId)
    local carrier = validPlayer(carrierId)
    local target = validPlayer(targetId)

    if not carrier or not target then
        return reply(m.Errors and m.Errors.GENERIC or 0x1)
    end

    if not inReach(carrier, target) then
        return reply(m.Errors and m.Errors.TOO_FAR or 0x2)
    end

    if not isAttached(target) then
        return reply(m.Errors and m.Errors.NOT_ATTACHED or 0x6)
    end

    m.ReleaseSeat(target.source)
    m.ReleaseEscorted(target)

    reply(nil)
end)

AddEventHandler('playerDropped', function()
    local target = SEED.GetPlayer(source)

    if not target then
        return
    end

    if isAttached(target) then
        target:ClearSession('sitPropAttached')
        target:ClearSession('sitPropKey')
    end

    Player(target.source).state.attachedToProp = nil
end)
