--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local GAME_BUILD = nil

if IS_SERVER then
    local defaultBuildNumbers = {
        ['gta5'] = '3258',
        ['rdr3'] = '1491',
        ['gta5g9'] = '3889'
    }

    GAME_BUILD = tonumber(GetConvar('sv_enforceGameBuild', defaultBuildNumbers[FULL_GAMENAME]))
else
    GAME_BUILD = GetGameBuildNumber()
end

function SEED.GetGameBuildNumber()
    return GAME_BUILD
end

function SEED.GetPlayerServerIdFromStateBagName(bagName)
    local playerStrLen = ('player:'):len()
    if bagName:sub(1, playerStrLen) ~= 'player:' then
        return 0
    end
    return tonumber(bagName:sub(playerStrLen + 1))
end

function SEED.GetEntityNetIdFromStateBagName(bagName)
    local entityStrLen = ('entity:'):len()
    if bagName:sub(1, entityStrLen) ~= 'entity:' then
        return 0
    end
    return tonumber(bagName:sub(entityStrLen + 1))
end

function SEED.GetEntityFromNetworkId(netId, timeout)
    timeout = timeout or 10000
    local started = GetGameTimer()

    if not IS_SERVER then
        while not NetworkDoesNetworkIdExist(netId) do
            if (GetGameTimer() - started) > timeout then
                return 0
            end

            Wait(0)
        end

        return NetworkGetEntityFromNetworkId(netId)
    else
        local entity = NetworkGetEntityFromNetworkId(netId)

        while not DoesEntityExist(entity) do
            if (GetGameTimer() - started) > timeout then
                return 0
            end

            Wait(250)
            entity = NetworkGetEntityFromNetworkId(netId)
        end

        return entity
    end
end

function SEED.GetPlayerPedFromPlayerId(playerId, timeout)
    timeout = timeout or 10000
    local failTimer = GetGameTimer() + timeout

    while true do
        local ped = GetPlayerPed(playerId)

        if ped ~= 0 then
            return ped
        end

        if GetGameTimer() > failTimer then
            return 0
        end

        Wait(0)

        if not NetworkIsPlayerActive(playerId) then
            return 0
        end
    end
end

function SEED.SanitizeUiString(str)
    if type(str) ~= 'string' then
        return ''
    end

    local res = str:gsub('[<>]', '')
       :gsub('~[^~]*~', '')
       :gsub('~', '')

    if res:len() < str:len() then
        local trimmedRes = res:gsub("%s", "")

        if trimmedRes == "" then
            return trimmedRes
        end
    end

    return res
end
