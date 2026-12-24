--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local CFG = m:CFG()

local RECONNECT <const> = CFG.ReconnectInVehicle or {}

local function getSeat(ped)
    if not GetVehiclePedIsIn then
        return nil
    end

    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 or not GetPedInVehicleSeat or not GetVehicleMaxNumberOfPassengers then
        return nil
    end

    for seat = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if GetPedInVehicleSeat(vehicle, seat) == ped then
            return seat
        end
    end

    return nil
end

SEED.On('player:dropped', function(player)
    if not RECONNECT.Enabled then
        return
    end

    local character = player:GetCharacter()

    if not character then
        return
    end

    local trunkSession = player:GetSession('trunk')
    local ped = player:GetPed()
    local vehicle = GetVehiclePedIsIn and GetVehiclePedIsIn(ped, false) or 0

    if vehicle == 0 and not trunkSession then
        return
    end

    local netId = vehicle ~= 0 and NetworkGetNetworkIdFromEntity(vehicle) or trunkSession.netId
    local coords = vehicle ~= 0 and GetEntityCoords(vehicle) or player:GetCoords()

    character.vehicleReturn = {
        netId = tonumber(netId) or nil,
        seat = vehicle ~= 0 and getSeat(ped) or nil,
        trunk = trunkSession ~= nil or nil,
        trunkForced = trunkSession and trunkSession.forced or nil,
        cuffed = player:GetSession('cuffed') == true or nil,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        heading = GetEntityHeading(vehicle ~= 0 and vehicle or ped),
        at = os.time(),
    }

    player:SaveCharacter()
end)

SEED.On('player:characterSelected', function(player, character)
    local returnData = character.vehicleReturn

    if not returnData then
        return
    end

    local age = os.time() - (returnData.at or 0)
    local delay = (RECONNECT.Delay or 300000) / 1000

    if age > delay then
        character.vehicleReturn = nil
        player:SaveCharacter()
        m:EmitClient('reconnectInVehicle:start', player.source, false)
        return
    end

    m:EmitClient('reconnectInVehicle:start', player.source, true)
end)

m:OnNet('reconnectInVehicle:result', function(playerId, seated)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local character = player:GetCharacter()
    local returnData = character and character.vehicleReturn

    if not returnData then
        return
    end

    if seated then
        character.vehicleReturn = nil
        player:SaveCharacter()
        return
    end

    local coords = returnData.coords
    local ped = player:GetPed()

    if coords and ped ~= 0 then
        SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
        SetEntityHeading(ped, returnData.heading or 0.0)
    end

    character.vehicleReturn = nil
    player:SaveCharacter()
end)
