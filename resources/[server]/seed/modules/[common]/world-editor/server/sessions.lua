--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local Sessions = {
    active = {},
}

function Sessions.Open(player)
    local session = Sessions.active[player.source]

    if session then
        return session
    end

    session = {
        playerId = player.source,
        startedAt = os.time(),
        history = {},
        openedNodes = {},
    }

    Sessions.active[player.source] = session

    return session
end

function Sessions.Get(playerId)
    return Sessions.active[playerId]
end

function Sessions.Close(playerId)
    Sessions.active[playerId] = nil
end

function Sessions.Versions(playerId)
    local session = Sessions.active[playerId]
    local versions = {}

    if session then
        for nodeId, version in pairs(session.openedNodes) do
            versions[nodeId] = version
        end
    end

    return versions
end

function Sessions.PushHistory(playerId, action)
    local session = Sessions.active[playerId]

    if not session then
        return
    end

    session.history[#session.history + 1] = action

    if #session.history > 100 then
        table.remove(session.history, 1)
    end
end

function Sessions.PopHistory(playerId)
    local session = Sessions.active[playerId]

    if not session or #session.history == 0 then
        return nil
    end

    return table.remove(session.history)
end

function Sessions.Peek(playerId)
    local session = Sessions.active[playerId]
    local action = session and session.history[#session.history] or nil

    return {
        undo = action and action.label or nil,
        undoCount = session and #session.history or 0,
    }
end

AddEventHandler('playerDropped', function()
    Sessions.Close(source)
end)

m.Sessions = Sessions
