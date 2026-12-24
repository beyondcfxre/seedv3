--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local TILL_DISTANCE <const> = 5.0
local STRIKE_KINDS <const> = { [m.StrikeKinds.HIT] = true, [m.StrikeKinds.SMASH] = true, [m.StrikeKinds.MISS] = true }

m:OnNetCb('openTill', function(playerId, reply, groceryId)
    local grocery, robbery = m.RobberyOf(playerId, groceryId)
    local player = SEED.GetPlayer(playerId)

    if not grocery or not robbery.hasTill or robbery.tillOpenedAt or not m.IsNear(player, grocery, TILL_DISTANCE) then
        return reply(false)
    end

    robbery.tillOpenedAt = GetGameTimer()
    robbery.hits = 0
    robbery.misses = 0

    grocery.netEvent.data.smasher = playerId
    m.SendStoreEvent(grocery, 'groceries:tillSmasher', playerId)

    reply(true)
end)

local function breakTill(grocery)
    local data = grocery.netEvent.data

    if data.isTillBroken then
        return
    end

    data.isTillBroken = true
    m.SendStoreEvent(grocery, 'groceries:tillBroken')
end

m:OnNet('tillStrike', function(playerId, groceryId, kind, coords)
    local grocery, robbery = m.RobberyOf(playerId, groceryId)

    if not grocery or not robbery.tillOpenedAt or robbery.tillBrokenAt or not STRIKE_KINDS[kind] then
        return
    end

    if kind == m.StrikeKinds.MISS then
        robbery.misses = robbery.misses + 1
    else
        robbery.hits = robbery.hits + 1
    end

    if type(coords) == 'vector3' and #(coords - grocery.coords) < 10.0 then
        m.SendStoreEvent(grocery, 'groceries:tillStrike', kind, coords)
    end

    if kind == m.StrikeKinds.SMASH and robbery.hits >= m.TillHitsNeeded then
        breakTill(grocery)
    end
end)

m:OnNetCb('tillResult', function(playerId, reply, groceryId, isBroken)
    local grocery, robbery = m.RobberyOf(playerId, groceryId)

    if not grocery or not robbery.tillOpenedAt or robbery.tillBrokenAt then
        return reply(false)
    end

    local waitUntil = GetGameTimer() + 2500

    while isBroken == true and robbery.hits < m.TillHitsNeeded and GetGameTimer() < waitUntil do
        Wait(100)
    end

    local data = grocery.netEvent.data

    if data.smasher then
        data.smasher = nil
        m.SendStoreEvent(grocery, 'groceries:tillSmasher', nil)
    end

    local ok = isBroken == true
        and robbery.hits >= m.TillHitsNeeded
        and robbery.misses < m.TillMaxMisses
        and GetGameTimer() - robbery.tillOpenedAt >= m.TillGameMinTime

    if not ok then
        m.EndRobbery(grocery, m.ClerkStates.FLED)
        return reply(false)
    end

    robbery.tillBrokenAt = GetGameTimer()
    breakTill(grocery)

    reply(true)
end)

m:OnNet('tillLooted', function(playerId, groceryId)
    local grocery, robbery = m.RobberyOf(playerId, groceryId)
    local player = SEED.GetPlayer(playerId)

    if not grocery or not robbery.tillBrokenAt or not m.IsNear(player, grocery, TILL_DISTANCE) then
        return
    end

    if GetGameTimer() - robbery.tillBrokenAt < m.TillLootMinTime then
        return
    end

    grocery.netEvent.data.isTillEmpty = true
    m.SendStoreEvent(grocery, 'groceries:tillEmptied')

    m.PayRobbery(grocery)
end)
