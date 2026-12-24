--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local RIGHT_HAND_BONE <const> = 28422

local enabled = false

local function drawFlashlight(ped)
    local coords <const> = GetPedBoneCoords(ped, RIGHT_HAND_BONE, 0.5, 0.0, 0.0)
    local forward <const> = GetEntityForwardVector(ped)

    DrawSpotLightWithShadow(coords.x, coords.y, coords.z, forward.x, forward.y, forward.z,
        255, 255, 255, 15.0, 3.0, 0.0, 50.0, 100.0, 1)
    DrawSpotLightWithShadow(coords.x, coords.y, coords.z, forward.x, forward.y, forward.z,
        255, 255, 255, 30.0, 10.0, 0.0, 20.0, 25.0, 1)
end

local function toggle(on)
    local was <const> = enabled

    enabled = on == true

    if enabled == was then
        return
    end

    if m:CFG().SyncFlash then
        m:EmitServer('phone:toggleFlashlight', enabled)
    end

    if not enabled then
        return
    end

    Citizen.CreateThreadNow(function()
        while enabled do
            if m.phoneState.open then
                drawFlashlight(PlayerPedId())
            else
                Wait(500)
            end

            Wait(0)
        end
    end)
end

function m.impl.ToggleFlashlight(on)
    if on and not m.phoneState.open then
        return
    end

    toggle(on)
    m.UI.Send('toggleFlashlight', enabled)
end

m.UI.On('toggleFlashlight', function(data, cb)
    toggle(type(data) == 'table' and data.toggled)

    SetTimeout(100, function()
        cb(enabled)
    end)
end)

if not m:CFG().SyncFlash then
    return
end

local others = {}

local drawOthers <const> = m.interval.new(function()
    for serverId in pairs(others) do
        local player <const> = GetPlayerFromServerId(serverId)

        if player ~= -1 then
            drawFlashlight(GetPlayerPed(player))
        end
    end
end, 0, false)

AddStateBagChangeHandler('flashlight', nil, function(bagName, _, value)
    local player <const> = GetPlayerFromStateBagName(bagName)

    if player == 0 or player == PlayerId() then
        return
    end

    others[GetPlayerServerId(player)] = value and true or nil
    drawOthers:toggle(next(others) ~= nil)
end)

AddEventHandler('onPlayerDropped', function(serverId)
    others[serverId] = nil
    drawOthers:toggle(next(others) ~= nil)
end)
