--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

local sessions = {}

local function closeSession(player)
    local session = sessions[player.source]

    if not session then
        return nil
    end

    sessions[player.source] = nil

    local duration = os.time() - session.startedAt

    if duration < 1 then
        return nil
    end

    return m.Record(m.EventKind.SESSION, {
        characterId = session.characterId,
        accountId = session.accountId,
        source = 'session:character',
        domain = 'players',
        amount = duration,
        meta = {
            accountAge = player.joinedAt and (os.time() - player.joinedAt) or nil,
        },
    })
end

SEED.On('player:characterSelected', function(player, character)
    if not player or not character then
        return
    end

    sessions[player.source] = {
        characterId = character.id,
        accountId = player:GetAccountId(),
        startedAt = os.time(),
    }

    m.Record(m.EventKind.LIFECYCLE, {
        characterId = character.id,
        accountId = player:GetAccountId(),
        source = 'player:character_selected',
        domain = 'players',
        meta = { slot = character.slot },
    })
end)

SEED.On('player:characterUnloaded', function(player)
    if player then
        closeSession(player)
    end
end)

AddEventHandler('playerDropped', function()
    local player = SEED.GetPlayer(source)

    if player then
        closeSession(player)
    end
end)

CreateThread(function()
    local interval = (m:CFG() or {}).OnlineSampleInterval or 60000

    while true do
        Wait(interval)

        local online = SEED.GetPlayerCount()
        m.Metric('players.online', online, 'gauge')
        m.Metric('players.peak', online, 'max')
    end
end)
