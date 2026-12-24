--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local PlayerParty = {}
local __instance = { __index = PlayerParty, __type = 'PlayerParty' }

PlayerParty.List = {}

function PlayerParty.New(_type, hostServerId, extra)
    local self = setmetatable({}, __instance)

    self.id = DB.GenerateId()
    self.type = _type
    self.playerHostServerId = hostServerId
    self.players = {}
    self.state = 1
    self.extra = extra or {}
    self.leaderboard = {}
    self.createdAt = os.time()
    self.destroyed = false

    PlayerParty.List[self.id] = self

    return self
end

setmetatable(PlayerParty, {
    __call = function(_, ...)
        return PlayerParty.New(...)
    end,
})

function PlayerParty:AddPlayer(playerId, state)
    self.players[playerId] = state or {
        joinedAt = os.time(),
        score = 0,
    }

    return self
end

function PlayerParty:RemovePlayer(playerId)
    if not self.players[playerId] then
        return false
    end

    self.players[playerId] = nil
    self.leaderboard[playerId] = nil

    if self.playerHostServerId == playerId then
        local newHost = nil

        for candidate in pairs(self.players) do
            newHost = candidate
            break
        end

        self.playerHostServerId = newHost
    end

    return true
end

function PlayerParty:HasPlayer(playerId)
    return self.players[playerId] ~= nil
end

function PlayerParty:Count()
    local count = 0

    for _ in pairs(self.players) do
        count = count + 1
    end

    return count
end

function PlayerParty:GetPlayers()
    local players = {}

    for playerId in pairs(self.players) do
        players[#players + 1] = playerId
    end

    return players
end

function PlayerParty:SetScore(playerId, score)
    self.leaderboard[playerId] = score

    if self.players[playerId] then
        self.players[playerId].score = score
    end
end

function PlayerParty:GetLeaderboard()
    local rows = {}

    for playerId, score in pairs(self.leaderboard) do
        local player = SEED.GetPlayer(playerId)

        rows[#rows + 1] = {
            playerId = playerId,
            displayName = player and (player:GetFullName() or player:GetName()) or GetPlayerName(playerId) or 'Unknown',
            score = score,
        }
    end

    table.sort(rows, function(a, b)
        return a.score > b.score
    end)

    return rows
end

function PlayerParty:SetState(state)
    self.state = state
end

function PlayerParty:ToClientData()
    return {
        id = self.id,
        type = self.type,
        playerHostServerId = self.playerHostServerId,
        state = self.state,
        extra = self.extra,
        players = self.players,
    }
end

function PlayerParty:Destroy()
    if self.destroyed then
        return
    end

    self.destroyed = true
    PlayerParty.List[self.id] = nil
end

SEED.Classes = SEED.Classes or {}
SEED.Classes.PlayerParty = PlayerParty
