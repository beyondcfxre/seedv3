--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("hunting-gta5")
local CFG = m:CFG()

local ui <const> = Modules.Get("ui")

local inventory = Modules.Get("inventory")

m.currentZoneId = nil

local function cutUpAnimal(entity)
    if not IsEntityDead(entity) then
        return
    end

    if not m.HasKnife() then
        GAME.Notification("Vous devez ~b~avoir un couteau~s~ sur vous.")
        return
    end

    if not m.CanCut(GetEntityModel(entity)) then
        GAME.Notification("Vous ne ~r~pouvez pas~s~ dépecer cet animal.")
        return
    end

    local animalNetId = NetworkGetNetworkIdFromEntity(entity)
    m:EmitServer('startedCutup', m.currentZoneId, animalNetId)

    local playerPed = CPlayer().Ped
    local freeAnimDict1 = GAME.RequestAnimDict('amb@medic@standing@tendtodead@idle_a')
    local freeAnimDict2 = GAME.RequestAnimDict('anim@gangops@facility@servers@bodysearch@')
    inventory.ClearHand()

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskTurnPedToFaceEntity(sequenceId, entity, 2000)
        TaskPlayAnim(sequenceId, 'amb@medic@standing@tendtodead@idle_a', 'idle_a', 1.0, 0.3, -1, 1, 0.0, false, false, false)
        TaskPlayAnim(sequenceId, 'anim@gangops@facility@servers@bodysearch@', 'player_search', 1.0, 0.3, -1, 48, 0.0, false, false, false)
    end)

    freeAnimDict1()
    freeAnimDict2()

    Wait(7000)
    ClearPedTasks(playerPed)

    m:EmitServer("cutFinish", m.currentZoneId, animalNetId)
end

if DEV then
    m:OnNet('animalCreated', function(animalNet)
        local entity = GAME.GetEntityFromNetworkId(animalNet)
        local blip = GAME.RegisterBlip(entity)

        blip:SetSprite(373)
        blip:SetName('Animal à chasser')
        blip:SetScale(0.5)
        blip:SetColour(1)
        blip:Init()
    end)
end

local huntingAnimals = {}

AddStateBagChangeHandler('huntingAnimal', nil, function(bagName, _, value)
    local netId = tonumber(bagName:match('^entity:(%d+)$'))
    if not netId then
        local entity = GetEntityFromStateBagName(bagName)
        if entity ~= 0 and NetworkGetEntityIsNetworked(entity) then
            netId = NetworkGetNetworkIdFromEntity(entity)
        end
    end

    if netId then
        huntingAnimals[netId] = value and true or nil
    end
end)

m:Thread(function()
    local initialPeds = GAME.GetPeds()
    for i = 1, #initialPeds do
        local ped = initialPeds[i]
        if NetworkGetEntityIsNetworked(ped) and Entity(ped).state['huntingAnimal'] then
            huntingAnimals[NetworkGetNetworkIdFromEntity(ped)] = true
        end
    end

    while true do
        if next(huntingAnimals) then
            for netId in next, huntingAnimals do
                if not NetworkDoesEntityExistWithNetworkId(netId) then
                    huntingAnimals[netId] = nil
                else
                    local ped = NetToPed(netId)
                    if ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped)
                        and NetworkHasControlOfEntity(ped)
                        and not GetIsTaskActive(ped, rageE.TaskTypes.WanderInArea)
                    then
                        local coords = GetEntityCoords(ped)
                        TaskWanderInArea(ped, coords.x, coords.y, coords.z, 10.0, 0.0, 0.0)
                        SetPedKeepTask(ped, true)
                    end
                end
            end
        end

        Wait(2000)
    end
end)

local CUT_DISTANCE <const> = 2.0
local SCAN_INTERVAL <const> = 250

local function canCutUp(animal, playerCoords, distance)
    if not DoesEntityExist(animal) or not IsEntityDead(animal) or #(GetEntityCoords(animal) - playerCoords) > distance then
        return false
    end

    local state <const> = Entity(animal).state

    return state['huntingAnimal'] and not state['isCutupActive']
end

local function findAnimalToCut()
    if not next(huntingAnimals) then
        return nil
    end

    local player <const> = CPlayer()

    if player.Dead or not player.OnFoot then
        return nil
    end

    local playerCoords <const> = player.Coords

    for netId in next, huntingAnimals do
        if NetworkDoesEntityExistWithNetworkId(netId) then
            local ped = NetToPed(netId)
            if ped ~= 0 and canCutUp(ped, playerCoords, CUT_DISTANCE) then
                return ped
            end
        end
    end

    return nil
end

local hints <const> = ui.Hints.New():Set({ { 'Dépecer', 'context_primary' } })
local animal, nextScan, cutting = nil, 0, false

GAME.GetControl('context_primary'):on('pressed', function()
    if not animal or cutting or IsNuiFocused() then
        return
    end

    cutting = true
    hints:Hide()
    cutUpAnimal(animal)
    animal, nextScan, cutting = nil, 0, false
end)

m:Thread(function()
    while true do
        local timeNow <const> = GetGameTimer()
        local player <const> = CPlayer()

        if animal and (player.Dead or not player.OnFoot or not canCutUp(animal, player.Coords, CUT_DISTANCE + 0.5)) then
            animal = nil
            nextScan = 0
        end

        if not animal and not cutting and timeNow >= nextScan then
            animal = findAnimalToCut()
            nextScan = timeNow + SCAN_INTERVAL
        end

        hints:Show(animal ~= nil and not cutting and not IsNuiFocused())

        Wait(animal and 0 or SCAN_INTERVAL)
    end
end)
