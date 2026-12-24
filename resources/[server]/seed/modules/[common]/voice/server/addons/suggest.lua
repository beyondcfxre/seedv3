--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('voice')

if not m then
    return
end

local MAX_DISTANCE <const> = 5.0
local COOLDOWN <const> = 5000
local VOICE_MODES <const> = 3

local lastSuggestion = {}

m:OnNetCb('suggest:mode', function(playerId, reply, targetId, modeIdx)
    local player = SEED.GetPlayer(playerId)
    local target = type(targetId) == 'number' and SEED.GetPlayer(targetId) or nil

    if not player or not target or targetId == playerId then
        return reply('invalid_target')
    end

    if type(modeIdx) ~= 'number' or modeIdx % 1 ~= 0 or modeIdx < 1 or modeIdx > VOICE_MODES then
        return reply('invalid_mode')
    end

    if #(player:GetCoords() - target:GetCoords()) > MAX_DISTANCE then
        return reply('too_far')
    end

    local key = ('%d:%d'):format(playerId, targetId)
    local now = GetGameTimer()

    if lastSuggestion[key] and now - lastSuggestion[key] < COOLDOWN then
        return reply('cooldown')
    end

    lastSuggestion[key] = now

    m:EmitClient('suggest:received', targetId, modeIdx)
    reply(nil)
end)

AddEventHandler('playerDropped', function()
    local prefix = ('%d:'):format(source)

    for key in pairs(lastSuggestion) do
        if key:sub(1, #prefix) == prefix then
            lastSuggestion[key] = nil
        end
    end
end)
