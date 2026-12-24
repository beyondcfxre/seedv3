--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('gov-territories')

if not m then
    return
end

local COLLECTION <const> = 'gov_territories'
local MAX_TERRITORY_ID <const> = 16
local MANAGE_PERMISSION <const> = 'gov_territories.manage'

local cache = {}

function m.GetTerritory(territoryId)
    territoryId = math.tointeger(tonumber(territoryId))

    if not territoryId or territoryId < 1 or territoryId > MAX_TERRITORY_ID then
        return nil
    end

    local cached = cache[territoryId]
    if cached then
        return cached
    end

    local document = DB.Get(COLLECTION, tostring(territoryId))
    if document then
        cache[territoryId] = document
    end

    return document
end

function m.GetSocietyForTerritory(territoryId)
    local territory = m.GetTerritory(territoryId)
    return territory and territory.societyId or nil
end

function m.GetPercentRadarFine(territoryId)
    local territory = m.GetTerritory(territoryId)
    return territory and tonumber(territory.percentRadarFine) or 0.0
end

function m.SetTerritory(territoryId, societyId, percentRadarFine, actor)
    territoryId = math.tointeger(tonumber(territoryId))

    if not territoryId or territoryId < 1 or territoryId > MAX_TERRITORY_ID then
        return false, 'invalid_territory'
    end

    if societyId ~= nil and type(societyId) ~= 'string' then
        return false, 'society_not_found'
    end

    if societyId ~= nil and societyId ~= '' then
        local societyModule = Modules.Get('society')

        if societyModule then
            local society = societyModule.GetSociety(societyId)

            if not society then
                return false, 'society_not_found'
            end
        end
    else
        societyId = nil
    end

    percentRadarFine = tonumber(percentRadarFine) or 0

    if not (percentRadarFine >= 0 and percentRadarFine <= 100) then
        return false, 'invalid_percent'
    end

    local document = {
        territoryId = territoryId,
        societyId = societyId,
        percentRadarFine = percentRadarFine,
        updatedAt = os.time(),
        updatedBy = actor and actor:GetCharacterId() or nil,
    }

    cache[territoryId] = document
    DB.Set(COLLECTION, tostring(territoryId), document)

    SEED.Emit('govterritories:updated', territoryId, document)

    return true
end

local function canManage(player)
    return player:IsOwner() or player:HasPermission(MANAGE_PERMISSION) or player:HasPermission('societies.manage')
end

m:OnNetCb('getGovTerritoryInfos', function(playerId, reply, territoryId)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(true)
    end

    local territory = m.GetTerritory(territoryId)

    reply(nil, territory and territory.societyId or nil, territory and territory.percentRadarFine or nil)
end)

m:OnNetCb('setGovTerritory', function(playerId, reply, territoryId, societyId, percentRadarFine)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(true)
    end

    local saved = m.SetTerritory(territoryId, societyId, percentRadarFine, player)

    if not saved then
        return reply(true)
    end

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('govterritories.set', '${actor} a modifié le territoire ${territory}', {
            actor = player,
            territory = tostring(territoryId),
        })
    end

    reply(nil)
end)

CreateThread(function()
    for territoryId, document in pairs(DB.All(COLLECTION)) do
        local numericId = tonumber(territoryId)

        if numericId then
            cache[math.tointeger(numericId)] = document
        end
    end
end)

m.Server = m.Server or {}
m.Server.Get = m.GetTerritory
m.Server.Set = m.SetTerritory
m.Server.GetSocietyForTerritory = m.GetSocietyForTerritory
m.Server.GetPercentRadarFine = m.GetPercentRadarFine

exports('getGovTerritory', m.GetTerritory)
exports('setGovTerritory', m.SetTerritory)
