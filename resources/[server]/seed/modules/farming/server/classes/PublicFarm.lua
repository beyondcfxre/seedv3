--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('farming')
if not m then
    return
end

local LIMITS_COLLECTION <const> = 'farm_limits'

local function getLimitDocument(characterId, farmId)
    local id = ('%s:%s'):format(characterId, farmId)
    local document = DB.Get(LIMITS_COLLECTION, id)
    local today = os.date('!%Y-%m-%d')

    if not document or document.day ~= today then
        document = { characterId = characterId, farmId = farmId, day = today, earned = 0 }
        DB.Set(LIMITS_COLLECTION, id, document)
    end

    return document
end

function m.ConsumeDailyLimit(player, farmId, amount, dailyLimit)
    local character = player and player:GetCharacter()

    if not character or not farmId then
        return false, 0
    end

    local document = getLimitDocument(character.id, farmId)
    local limit = math.max(0, math.floor(tonumber(dailyLimit) or 0))
    local earned = math.max(0, tonumber(amount) or 0)

    if limit <= 0 then
        document.earned = document.earned + earned
        DB.Set(LIMITS_COLLECTION, ('%s:%s'):format(character.id, farmId), document)
        return true, math.huge
    end

    local remaining = math.max(0, limit - document.earned)

    if remaining <= 0 then
        return false, 0
    end

    local accepted = math.min(remaining, earned)

    document.earned = document.earned + accepted
    DB.Set(LIMITS_COLLECTION, ('%s:%s'):format(character.id, farmId), document)

    return true, remaining - accepted
end

function m.IsDailyLimitReached(player, farmId, dailyLimit)
    local character = player and player:GetCharacter()
    local limit = math.max(0, math.floor(tonumber(dailyLimit) or 0))

    if not character or limit <= 0 then
        return false
    end

    local document = getLimitDocument(character.id, farmId)
    return document.earned >= limit
end

function m.NotifyLimitReached(playerId, farmId)
    m:EmitClient('limitReachedFarmZone', playerId, farmId)
end

function m.ResetDailyLimits(characterId)
    local documents = DB.Find(LIMITS_COLLECTION, { characterId = characterId })

    for id in pairs(documents) do
        DB.Delete(LIMITS_COLLECTION, id)
    end
end

exports('getFarmLimit', function(playerId, farmId)
    local player = SEED.GetPlayer(playerId)
    return player and getLimitDocument(player:GetCharacterId(), farmId) or nil
end)
