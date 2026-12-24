--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('head-displays')

local meTimeoutId = nil

local activesMe = {}
local activesTag = {}

local wakeDisplays

local adminTagTextColor = { 150, 0, 0, 255 }

local function getActivesTagFromState(activesTagState)
    local newActivesTag = {}

    for targetId, text in pairs(activesTagState) do
        if Utils.String.Trim(text) ~= '' and not text:find('[<>]') and not text:find('~.*~') then
            newActivesTag[targetId] = text
        end
    end

    return newActivesTag
end

m:OnStart(function()
    RegisterCommand('me', function(source, args, rawCommand)
        if CPlayer().Dead then
            return
        end

        local msg = SEED.SanitizeUiString(rawCommand:sub(4))
        if Utils.String.Trim(msg) == '' then
            return
        end

        if msg:find('.gg/') then
            return
        end

        LocalPlayer.state:set('me', msg, true)

        if meTimeoutId then
            SEED.ClearTimeout(meTimeoutId)
        end

        meTimeoutId = SEED.SetTimeout(7000, function()
            LocalPlayer.state:set('me', nil, true)
        end)
    end, false)

    AddStateBagChangeHandler('me', '', function(bagName, key, value, reserved, replicated)
        if replicated then
            return
        end

        local playerServerId = GAME.GetPlayerServerIdFromStateBagName(bagName)
        if playerServerId == 0 then
            return
        end

        if type(value) ~= 'string' then
            activesMe[playerServerId] = nil
            return
        end

        if Utils.String.Trim(value) == '' then
            return
        end

        if value:find('[<>]') or value:find('~.*~') or value:find('.gg/') then
            return
        end

        activesMe[playerServerId] = value
        wakeDisplays()
    end)

    AddStateBagChangeHandler('AdminTags', 'global', function(bagName, key, value)
        activesTag = value and getActivesTagFromState(value) or {}
        wakeDisplays()
    end)

    wakeDisplays = SEED.WakeThread(function()
        while next(activesMe) ~= nil or next(activesTag) ~= nil do
            Wait(0)

            local PlayerID = CPlayer().ID
            local PlayerServerID = CPlayer().ServerID
            local PlayerCoords = CPlayer().Coords

            for targetId, text in pairs(activesMe) do
                local target = GetPlayerFromServerId(targetId)

                if (target ~= PlayerID and target ~= -1) or PlayerServerID == targetId then
                    local targetPed = GetPlayerPed(target)
                    local targetCoords = GetEntityCoords(targetPed, false)

                    if #(targetCoords - PlayerCoords) < 25.0 and IsEntityVisible(targetPed) then
                        local renderCoords = IsPedInAnyVehicle(targetPed, false) and GetPedBoneCoords(targetPed, 0x796E, 0.3, 0.0, 0.0) or targetCoords + vec3(0.0, 0.0, 1.0)
                        GAME.DrawLabel3D(text, renderCoords)
                    end
                else
                    activesMe[targetId] = nil
                end
            end

            for targetId, text in pairs(activesTag) do
                local target = GetPlayerFromServerId(targetId)

                if (target ~= PlayerID and target ~= -1) or PlayerServerID == targetId then
                    local targetPed = GetPlayerPed(target)
                    local targetCoords = GetPedBoneCoords(targetPed, 0x796E, 0.5, 0.0, 0.0)

                    if #(targetCoords - PlayerCoords) < 25.0 and IsEntityVisible(targetPed) and not IsPedInAnyVehicle(targetPed, false) then
                        GAME.DrawText3D(text, targetCoords, 0.2, 4, adminTagTextColor, true, true)
                    end
                end
            end
        end
    end)

    local initialTags = GlobalState.AdminTags

    if initialTags then
        activesTag = getActivesTagFromState(initialTags)
        wakeDisplays()
    end
end)