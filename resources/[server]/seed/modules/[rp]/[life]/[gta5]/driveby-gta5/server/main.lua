--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driveby-gta5')

local COLLECTION <const> = 'driveby_anims'
local ERR_GENERIC <const> = 0x1
local ERR_PERMISSION <const> = 0x6

local shipped = {}
local overrides = {}

local function seatsOf(modelKey)
    local override = overrides[modelKey]

    if override == false then
        return nil
    end

    return override or shipped[modelKey]
end

local function isKnownClipset(seat, clipset)
    if clipset == m.DISABLED_CLIPSET then
        return true
    end

    local family, code = tostring(clipset):match('^(%w+)@(%w+)$')

    if not family or not m.ClipsetFamilies[family] then
        return false
    end

    for _, known in ipairs(m.ClipsetFamilies[family]) do
        if known == code then
            return true
        end
    end

    return false
end

local function allowed(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and (player:IsOwner() or player:HasPermission('manage_driveby'))
end

local function save(modelKey, seats)
    local empty = not seats or next(seats) == nil

    if empty and not shipped[modelKey] then
        overrides[modelKey] = nil
        DB.Delete(COLLECTION, modelKey)
    else
        overrides[modelKey] = empty and false or seats
        DB.Set(COLLECTION, modelKey, { seats = empty and false or seats })
    end

    m:EmitClient('anims:update', -1, modelKey, (not empty) and seats or nil)
end

m:OnNetCb('admin:setSeatClipset', function(playerId, reply, modelKey, seat, clipset)
    if not allowed(playerId) then
        return reply(ERR_PERMISSION)
    end

    seat = math.tointeger(tonumber(seat))

    if type(modelKey) ~= 'string' or modelKey == '' or #modelKey > 64 or not seat or seat < 0 or seat > 15 then
        return reply(ERR_GENERIC)
    end

    if clipset ~= nil and not isKnownClipset(seat, clipset) then
        return reply(ERR_GENERIC)
    end

    modelKey = modelKey:lower()

    local seats = {}

    for key, value in pairs(seatsOf(modelKey) or {}) do
        seats[tostring(key)] = value
    end

    seats[tostring(seat)] = clipset
    save(modelKey, seats)
    reply(nil)
end)

m:OnNetCb('admin:removeModels', function(playerId, reply, hashes)
    if not allowed(playerId) then
        return reply(ERR_PERMISSION)
    end

    if type(hashes) ~= 'table' then
        return reply(ERR_GENERIC)
    end

    local wanted = {}

    for _, hash in ipairs(hashes) do
        local n = tonumber(hash)

        if n then
            wanted[n] = true
            wanted[n & 0xFFFFFFFF] = true
            wanted[n >= 0x80000000 and n - 0x100000000 or n] = true
        end
    end

    local keys = {}

    for key in pairs(shipped) do
        keys[key] = true
    end

    for key in pairs(overrides) do
        keys[key] = true
    end

    local removed = 0

    for key in pairs(keys) do
        local hash = joaat(key)

        if (wanted[hash] or wanted[hash & 0xFFFFFFFF]) and seatsOf(key) then
            save(key, nil)
            removed = removed + 1
        end
    end

    reply(nil, removed)
end)

local function sendAll(playerId)
    for key, seats in pairs(overrides) do
        m:EmitClient('anims:update', playerId, key, seats or nil)
    end
end

m:OnStart(function()
    local raw = LoadResourceFile(CURRENT_RESOURCE, ('%s/data/anims.json'):format(m:GetPath()))
    local ok, decoded = pcall(json.decode, raw or '{}')
    shipped = ok and type(decoded) == 'table' and decoded or {}

    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        for key, doc in pairs(DB.All(COLLECTION) or {}) do
            if type(doc) == 'table' then
                overrides[tostring(key)] = doc.seats or false
            end
        end

        for _, id in ipairs(GetPlayers()) do
            sendAll(tonumber(id))
        end
    end)
end)

SEED.On('player:characterSelected', function(player)
    if player and player.source then
        sendAll(player.source)
    end
end)
