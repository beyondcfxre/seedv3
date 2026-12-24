--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('rageshit')

if not m then
    return
end

local COOLDOWN_MS <const> = 60 * 1000
local MAX_SHIFT <const> = 5.0
local ERR_REFUSED <const> = 0x1

local lastUnstuck = {}

m:OnNetCb('askForUnstuck', function(playerId, reply, coords)
    local player = SEED.GetPlayer(playerId)
    local ped = GetPlayerPed(playerId)
    local nowMs = GetGameTimer()

    if not player or ped == 0 or type(coords) ~= 'vector3' then
        return reply(ERR_REFUSED)
    end

    if nowMs - (lastUnstuck[playerId] or -COOLDOWN_MS) < COOLDOWN_MS then
        player:Notify(i18nU('action_repeated_too_fast'))
        return reply(ERR_REFUSED)
    end

    local current = GetEntityCoords(ped)

    if #(vector2(current.x, current.y) - vector2(coords.x, coords.y)) > MAX_SHIFT then
        return reply(ERR_REFUSED)
    end

    lastUnstuck[playerId] = nowMs
    reply(nil)
end)

AddEventHandler('playerDropped', function()
    lastUnstuck[source] = nil
end)
