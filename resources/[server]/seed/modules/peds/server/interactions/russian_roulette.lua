--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('peds')
if not m then
    return
end

local MAX_SOUND_DISTANCE <const> = 25.0
local MAX_RECIPIENTS <const> = 16
local SOUND_COOLDOWN_MS <const> = 150

local lastSoundAt = {}

m:OnNet('playRussianRouletteSoundSv', function(playerId, soundId, uid, recipients)
    local player = SEED.GetPlayer(playerId)

    if not player or type(soundId) ~= 'number' or type(recipients) ~= 'table' then
        return
    end

    if not player:HasItem('revolver', 1) then
        return
    end

    local now = GetGameTimer()

    if now - (lastSoundAt[playerId] or 0) < SOUND_COOLDOWN_MS then
        return
    end

    lastSoundAt[playerId] = now

    local coords = player:GetCoords()
    local sent = 0

    for i = 1, #recipients do
        if sent >= MAX_RECIPIENTS then
            break
        end

        local targetId = tonumber(recipients[i])
        local target = SEED.GetPlayer(targetId)

        if target and #(target:GetCoords() - coords) <= MAX_SOUND_DISTANCE then
            m:EmitClient('playRussianRouletteSoundCl', targetId, soundId, {
                x = coords.x,
                y = coords.y,
                z = coords.z,
            })

            sent = sent + 1
        end
    end
end)

AddEventHandler('playerDropped', function()
    lastSoundAt[source] = nil
end)
