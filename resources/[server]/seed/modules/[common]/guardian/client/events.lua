--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("guardian")
local CFG = m:CFG()

local function addClientBlacklistedEvent(eventName)
    RegisterNetEvent(eventName, function(...)
        TriggerServerEvent('blev', eventName, ...)
    end)
end

local blockedEvents = {
    'UnJP',
    'esx-qalle-jail:openJailMenu',
    'ambulancier:selfRespawn',
    'sendProximityMessage',
    'sendProximityMessageMe',
    'sendProximityMessageDo'
}

for i = 1, #blockedEvents do
    addClientBlacklistedEvent(blockedEvents[i])
end

AddEventHandler("onClientResourceStart", function(resourceName)
    addClientBlacklistedEvent(("%s.verify"):format(resourceName))
    addClientBlacklistedEvent(("%s.getEvents"):format(resourceName))
    addClientBlacklistedEvent(("%s.getServerEvents"):format(resourceName))
end)

AddEventHandler("onClientResourceStop", function(resourceName)
    addClientBlacklistedEvent(("%s.verify"):format(resourceName))
    addClientBlacklistedEvent(("%s.getEvents"):format(resourceName))
    addClientBlacklistedEvent(("%s.getServerEvents"):format(resourceName))
end)

m:Thread(function()
    Wait(10000)

    for resIdx = 0, GetNumResources() - 1 do
        local resourceName = GetResourceByFindIndex(resIdx)
        addClientBlacklistedEvent(("%s.verify"):format(resourceName))
        addClientBlacklistedEvent(("%s.getEvents"):format(resourceName))
        addClientBlacklistedEvent(("%s.getServerEvents"):format(resourceName))
    end
end)

m:Thread(function()
    while GlobalState.PopulationDisabled == nil do
        Wait(0)
    end

    local populationDisabled = GlobalState.PopulationDisabled
    local math_abs = math.abs

    local THEORETICAL_MAX_VELOCITY = 30.0
    local TIME_BEFORE_IMPACT_THRESHOLD = 3.0

    local function onPopulationPedCreating(x, y, z, model, setters)
        if model == 0 then
            return
        end

        if populationDisabled then
            CancelEvent()
            return
        end

        if CFG.BlockedPopulationPeds[model] then
            CancelEvent()
            return
        end

        local Player = CPlayer()
        if not Player.InVehicle then
            return
        end

        local playerCoords = Player.Coords

        local vertDist = math_abs(playerCoords.z - z)
        if vertDist > 5.0 or vertDist < -3.5 then
            CancelEvent()
            return
        end

        local velocity = GetEntityVelocity(Player.Vehicle)
        local vehSpeed = #velocity

        if vehSpeed > 3.0 then
            local direction = vector3(x, y, z) - playerCoords
            local dist = #direction

            if dist < 10.0 then
                CancelEvent()
                return
            end

            if vehSpeed > 30.0 then
                local normDir = direction / dist
                local closingSpeed = velocity.x * normDir.x + velocity.y * normDir.y + velocity.z * normDir.z - THEORETICAL_MAX_VELOCITY

                if closingSpeed > 0.0 and (dist / closingSpeed) < TIME_BEFORE_IMPACT_THRESHOLD then
                    CancelEvent()
                    return
                end
            end
        end
    end

    for model in pairs(CFG.BlockedPopulationPeds) do
        if math.type(model) == 'integer' then
            SetPedModelIsSuppressed(model, true)
        end
    end

    local handlerRef = nil

    local function setHandlerRegistered(registered)
        if registered == (handlerRef ~= nil) then
            return
        end

        if registered then
            handlerRef = AddEventHandler('populationPedCreating', onPopulationPedCreating)
        else
            RemoveEventHandler(handlerRef)
            handlerRef = nil
        end
    end

    local function needsHandler()
        return populationDisabled or CPlayer().InVehicle
    end

    setHandlerRegistered(needsHandler())

    SEED.On('playerEnteredVehicle', function()
        setHandlerRegistered(true)
    end)

    SEED.On('playerExitedVehicle', function()
        setHandlerRegistered(needsHandler())
    end)

    while true do
        Wait(2000)
        setHandlerRegistered(needsHandler())
    end
end)

local lastVehicleDamageValidationAt = 0
local lastVehicleDamaged = nil

AddEventHandler("entityDamaged", function(victim, culprit, weapon, baseDamage)
    local player = PlayerPedId()
    local lastVehicle = GetVehiclePedIsIn(player, true)

    if lastVehicle ~= victim then
        return
    end

    lastVehicleDamageValidationAt = GetGameTimer() + 3000
    lastVehicleDamaged = lastVehicle
end)

SEED.On("playerExitedVehicle", function(lastVehicle, seat)
    local player = CPlayer()
    local timeNow = GetGameTimer()

    local invalid = player.Dead or
                    player.IsExitingVehicle or
                    player.GetFlag(E.PlayerFlags.SeatSwapInProgress) or
                    (player.LastVehicleExit + 400) > timeNow

    if invalid then
        return
    end

    local timeNow = GetGameTimer()
    if timeNow < lastVehicleDamageValidationAt and lastVehicleDamaged ~= nil then
        local modelHash = GetEntityModel(lastVehicleDamaged)
        if IsThisModelABike(modelHash) then
            lastVehicleDamageValidationAt = 0
            lastVehicleDamaged = nil
            return
        end
    end

    SEED.ThreadNow(function()
        while GetGameTimer() - timeNow < 3000 and DoesEntityExist(lastVehicle) do
            local pedInLastVehSeat = GetPedInVehicleSeat(lastVehicle, seat)

            if pedInLastVehSeat > 0 and pedInLastVehSeat ~= player.Ped then
                local targetPlayer = NetworkGetPlayerIndexFromPed(pedInLastVehSeat)
                if targetPlayer <= 0 then
                    break
                end

                local targetServerId = GetPlayerServerId(targetPlayer)
                local lastVehicleNetId = NetworkGetNetworkIdFromEntity(lastVehicle)

                TriggerServerEvent("sect", lastVehicleNetId, seat, targetServerId)
                break
            end

            Wait(0)
        end

        lastVehicleDamageValidationAt = 0
        lastVehicleDamaged = nil
    end)
end)
