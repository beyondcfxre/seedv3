--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local RELEASE_DELAY <const> = 30000
local upperVariable = GetHashKey(m.UpperBodyClipsetVariable)

m.AppliedRemoteActions = {}

local remoteDancers = {}
local remoteActions = {}

local function parseRemotePlayerServerId(bagName)
    local serverId = tonumber(bagName:match('^player:(%d+)$'))
    if not serverId or serverId == GetPlayerServerId(PlayerId()) then
        return nil
    end
    return serverId
end

local function tryApplyRemoteAction(playerId, action)
    local remotePed = GetPlayerPed(playerId)
    if remotePed == 0 or not action or not IsTaskMoveNetworkActive(remotePed) then
        m.AppliedRemoteActions[playerId] = nil
        return
    end

    if m.AssetsLoaded() and m.AppliedRemoteActions[playerId] ~= action and m.Actions[action] then
        GTA5.SetTaskMoveNetworkAnimSet(remotePed, m.Actions[action].upperClipset, upperVariable)
        m.AppliedRemoteActions[playerId] = action
    end
end

AddStateBagChangeHandler('dancing', nil, function(bagName, _, value)
    local serverId = parseRemotePlayerServerId(bagName)
    if not serverId then return end

    remoteDancers[serverId] = value and true or nil
end)

AddStateBagChangeHandler('danceAction', nil, function(bagName, _, value)
    local serverId = parseRemotePlayerServerId(bagName)
    if not serverId then return end

    remoteActions[serverId] = value or nil

    local playerId = GetPlayerFromServerId(serverId)
    if playerId == -1 then return end

    if not value then
        m.AppliedRemoteActions[playerId] = nil
    else
        tryApplyRemoteAction(playerId, value)
    end
end)

AddEventHandler('onPlayerDropped', function(serverId, _name, slotId)
    remoteDancers[serverId] = nil
    remoteActions[serverId] = nil

    local playerId = (slotId and slotId ~= -1) and slotId or GetPlayerFromServerId(serverId)
    if playerId and playerId ~= -1 then
        m.AppliedRemoteActions[playerId] = nil
    end
end)

m:Thread(function()
    local lastNeededTime = 0
    local localPlayerId = CPlayer().ID

    local initialPlayers = GetActivePlayers()
    for i = 1, #initialPlayers do
        local playerId = initialPlayers[i]
        if playerId ~= localPlayerId then
            local serverId = GetPlayerServerId(playerId)
            local playerState = Player(serverId).state
            if playerState.dancing then
                remoteDancers[serverId] = true
            end
            if playerState.danceAction then
                remoteActions[serverId] = playerState.danceAction
            end
        end
    end

    while true do
        local loaded = m.AssetsLoaded()
        local hasRemote = next(remoteDancers) ~= nil or next(remoteActions) ~= nil

        if not state.loading and not state.loopRunning and not loaded and not hasRemote and not next(m.AppliedRemoteActions) then
            Wait(500)
        else
            local needed = state.loading or state.loopRunning
            localPlayerId = CPlayer().ID

            for serverId in next, remoteDancers do
                local playerId = GetPlayerFromServerId(serverId)
                if playerId ~= -1 and playerId ~= localPlayerId then
                    needed = true
                end
            end

            for serverId, action in next, remoteActions do
                local playerId = GetPlayerFromServerId(serverId)
                if playerId ~= -1 and playerId ~= localPlayerId then
                    tryApplyRemoteAction(playerId, action)
                end
            end

            for playerId in next, m.AppliedRemoteActions do
                local serverId = GetPlayerServerId(playerId)
                local remotePed = GetPlayerPed(playerId)
                if not remoteActions[serverId] or remotePed == 0 or not IsTaskMoveNetworkActive(remotePed) then
                    m.AppliedRemoteActions[playerId] = nil
                end
            end

            if needed then
                lastNeededTime = GetGameTimer()

                if not loaded then
                    m.LoadAll()
                end
            elseif loaded and GetGameTimer() - lastNeededTime > RELEASE_DELAY then
                m.ReleaseAll()
            end

            Wait(250)
        end
    end
end)
