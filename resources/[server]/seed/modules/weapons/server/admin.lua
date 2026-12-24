--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

local S = m.Server

local COLLECTION <const> = 'weapons_settings'
local PERMISSION <const> = 'manage_weapons'
local ERROR_GENERIC <const> = 0x1
local ERROR_PERMISSION <const> = 0x6

local function canManage(player)
    return player:IsOwner() or player:HasPermission(PERMISSION)
end

local function sanitize(hashKey, parameters)
    if type(hashKey) ~= 'string' or type(parameters) ~= 'table' then
        return nil
    end

    local overrides = {}

    for field in pairs(m.WeaponParameterFields) do
        if parameters[field] ~= nil then
            local value = m.SanitizeWeaponParameter(field, parameters[field])

            if value ~= nil then
                overrides[field] = value
            end
        end
    end

    return overrides
end

local function initClient(player)
    m:EmitClient('parameters:init', player.source, m.WeaponsParametersOverrides)
end

local function broadcast(batch)
    for _, player in pairs(SEED.GetPlayers()) do
        m:EmitClient('parameters:update', player.source, batch)
    end
end

m:OnNetCb('admin:saveWeaponParameters', function(playerId, reply, hashKey, parameters)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(ERROR_GENERIC)
    end

    if not canManage(player) then
        return reply(ERROR_PERMISSION)
    end

    if type(hashKey) ~= 'string' then
        return reply(ERROR_GENERIC)
    end

    hashKey = hashKey:lower()

    if not m.GetWeapon(hashKey) then
        return reply(ERROR_GENERIC)
    end

    local overrides = sanitize(hashKey, parameters)

    if not overrides then
        return reply(ERROR_GENERIC)
    end

    if next(overrides) == nil then
        overrides = nil
    end

    m.SetWeaponParametersOverrides(hashKey, overrides)

    if overrides then
        DB.Set(COLLECTION, hashKey, { parameters = overrides, updatedAt = os.time() })
    else
        DB.Delete(COLLECTION, hashKey)
    end

    broadcast({ [hashKey] = overrides })

    reply(nil)
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    local documents = DB.All(COLLECTION)

    for hashKey, document in pairs(documents) do
        if type(document.parameters) == 'table' then
            m.SetWeaponParametersOverrides(hashKey, document.parameters)
        end
    end

    for _, player in pairs(SEED.GetPlayers()) do
        initClient(player)
    end
end)

SEED.On('player:characterSelected', function(player)
    initClient(player)
end)

SEED.On('player:created', function(player)
    SetTimeout(2000, function()
        if SEED.GetPlayer(player.source) == player then
            initClient(player)
        end
    end)
end)
