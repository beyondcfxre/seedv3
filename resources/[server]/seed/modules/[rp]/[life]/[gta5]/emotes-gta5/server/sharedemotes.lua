--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')

local REQUEST_DISTANCE <const> = 10.0
local REQUEST_TTL_MS <const> = 30000

local requests = {}

local readiness = {}

local function pairKey(a, b)
    if a > b then
        a, b = b, a
    end

    return ('%d:%d'):format(a, b)
end

local function near(a, b)
    local pedA, pedB = GetPlayerPed(a), GetPlayerPed(b)

    if not pedA or pedA == 0 or not pedB or pedB == 0 then
        return false
    end

    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB)) <= REQUEST_DISTANCE
end

local function characterIdOf(playerId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    return character and character.id or nil
end

m:OnNet('sharedEmoteRequest', function(playerId, targetId, emoteId, emoteType)
    targetId = math.tointeger(tonumber(targetId))

    if not targetId or targetId == playerId or not SEED.GetPlayer(targetId) or not m.GetEmote(emoteId) then
        return
    end

    if emoteType ~= nil and emoteType ~= 'Dances' and emoteType ~= 'SharedEmotes' then
        return
    end

    if not near(playerId, targetId) then
        return
    end

    requests[('%d:%d'):format(playerId, targetId)] = GetGameTimer()

    m:EmitClient('sharedEmoteRequestReceived', targetId, playerId, emoteId, emoteType)
end)

m:OnNet('sharedEmoteRequestAccepted', function(playerId, requesterId, emoteId)
    requesterId = math.tointeger(tonumber(requesterId))

    if not requesterId or not m.GetEmote(emoteId) then
        return
    end

    local key = ('%d:%d'):format(requesterId, playerId)
    local askedAt = requests[key]

    requests[key] = nil

    if not askedAt or GetGameTimer() - askedAt > REQUEST_TTL_MS or not SEED.GetPlayer(requesterId) or not near(playerId, requesterId) then
        return
    end

    readiness[pairKey(requesterId, playerId)] = {}

    m:EmitClient('sharedEmotePlay', requesterId, emoteId, playerId, characterIdOf(playerId), os.time())
    m:EmitClient('sharedEmotePlayOther', playerId, emoteId, requesterId)
end)

m:OnNet('sharedEmoteRequestDenied', function(playerId, requesterId)
    requesterId = math.tointeger(tonumber(requesterId))

    if not requesterId then
        return
    end

    requests[('%d:%d'):format(requesterId, playerId)] = nil

    local requester = SEED.GetPlayer(requesterId)

    if requester then
        requester:Notify('~r~Demande refusée~s~ pour l\'emote partagée.')
    end
end)

m:OnNet('sharedEmoteReady', function(playerId, partnerId)
    partnerId = math.tointeger(tonumber(partnerId))

    if not partnerId then
        return
    end

    local key = pairKey(playerId, partnerId)
    local ready = readiness[key]

    if not ready then
        return
    end

    ready[playerId] = true

    if ready[partnerId] then
        readiness[key] = nil

        m:EmitClient('sharedEmoteStart', playerId, partnerId)
        m:EmitClient('sharedEmoteStart', partnerId, playerId)
    end
end)

m:OnNet('cancelSharedEmote', function(playerId, targetId)
    targetId = math.tointeger(tonumber(targetId))

    if not targetId or not SEED.GetPlayer(targetId) then
        return
    end

    readiness[pairKey(playerId, targetId)] = nil

    m:EmitClient('cancelPlayerSharedEmote', targetId, playerId)
end)

m:OnNetCb('getTargetPlayerCharIdentifier', function(playerId, reply, targetId)
    reply(characterIdOf(tonumber(targetId) or -1))
end)

AddEventHandler('playerDropped', function()
    local id = tostring(source)

    for key in pairs(requests) do
        local a, b = key:match('^(%d+):(%d+)$')

        if a == id or b == id then
            requests[key] = nil
        end
    end

    for key in pairs(readiness) do
        local a, b = key:match('^(%d+):(%d+)$')

        if a == id or b == id then
            readiness[key] = nil
        end
    end
end)
