--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('events')

if not m then
    return
end

local sessions = {}

SEED.On('player:created', function(player)
    m.Log(m.Action.PLAYER_CONNECT, {
        player = player,
        subject = player:GetIdentifier('license'),
        message = ('%s connected'):format(player:GetName()),
    })
end)

SEED.On('player:characterSelected', function(player, character)
    sessions[player.source] = {
        startedAt = os.time(),
        characterId = character and character.id or nil,
        accountId = player:GetAccountId(),
    }

    m.Log(m.Action.WORLD_ACTION, {
        player = player,
        characterId = character and character.id,
        subject = 'character.select',
        message = ('%s %s entered the world'):format(character.firstname or '', character.lastname or ''),
    }, { level = m.Level.DEBUG })
end)

local function endSession(player, reason)
    local session = sessions[player.source]

    if not session then
        return
    end

    sessions[player.source] = nil

    local duration = math.max(0, os.time() - session.startedAt)

    m.Log(m.Action.PLAYER_SESSION, {
        player = player,
        characterId = session.characterId,
        duration = duration,
        message = ('Session of %d seconds'):format(duration),
    })

    m.Log(m.Action.PLAYER_DISCONNECT, {
        player = player,
        characterId = session.characterId,
        subject = reason,
        message = ('%s disconnected (%s)'):format(player:GetName(), tostring(reason)),
    })
end

SEED.On('player:characterDropped', function(player)
    endSession(player, 'dropped')
end)

SEED.On('player:dropped', function(player, reason)
    endSession(player, reason)
end)

SEED.On('player:characterUnloaded', function(player)
    endSession(player, 'character unloaded')
end)

function m.GetSessionDuration(playerId)
    local session = sessions[playerId]
    return session and (os.time() - session.startedAt) or nil
end

exports('GetSessionDuration', m.GetSessionDuration)
