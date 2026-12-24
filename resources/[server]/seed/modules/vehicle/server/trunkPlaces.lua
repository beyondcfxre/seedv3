--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local MAX_MODELS <const> = 4096

local function canManage(player)
    return player:HasPermission('manage_vehicles') or player:HasPermission('admin')
end

m:OnNetCb('getEditedTrunkPlaces', function(playerId, reply)
    local edited = m.Repository.GetTrunkPlaces()
    local payload = {}
    local count = 0

    for model, places in pairs(edited) do
        count = count + 1

        if count > MAX_MODELS then
            break
        end

        payload[model] = places
    end

    reply(payload)
end)

m:OnNetCb('admin:saveTrunkPlaces', function(playerId, reply, model, rawPlaces)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    if type(model) ~= 'string' or model == '' or #model > 64 then
        return reply(0x1)
    end

    if rawPlaces ~= nil and type(rawPlaces) ~= 'table' then
        return reply(0x1)
    end

    local normalized = rawPlaces and m.NormalizeTrunkPlaces(rawPlaces) or nil
    local serialized = normalized and m.SerializeTrunkPlaces(normalized) or nil

    m.Repository.SetTrunkPlaces(model, serialized or nil)

    local playerIds = {}

    for id in pairs(SEED.GetPlayers()) do
        playerIds[#playerIds + 1] = id
    end

    m:EmitClients('trunkPlacesUpdated', playerIds, model, serialized)

    reply(nil)
end)
