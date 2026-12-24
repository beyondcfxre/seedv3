--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local function definition(name)
    return SEED.GetItem(name)
end

function m.GiveAward(player, key, items)
    if not player or type(key) ~= 'string' or type(items) ~= 'table' then
        return false
    end

    local awarded = player:GetSession('awards') or {}
    player:SetSession('awards', awarded)

    if awarded[key] then
        return false
    end

    local given = 0

    for i = 1, #items do
        local entry = items[i]

        if type(entry) == 'table' and definition(entry.name) then
            if S.GiveItem(player, entry.name, entry.amount or 1, entry.extra) then
                given = given + 1
            end
        end
    end

    if given == 0 then
        return false
    end

    awarded[key] = os.time()

    S.Log(player, 'items.award', '${actor} a reçu la récompense ${key}', {
        key = key,
    })

    return true
end

m:OnNetCb('awards:claim', function(playerId, reply, key, items)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:IsOwner() then
        return reply(false)
    end

    reply(m.GiveAward(player, tostring(key), items))
end)
