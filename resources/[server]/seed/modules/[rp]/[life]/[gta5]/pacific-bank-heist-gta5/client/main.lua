--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pacific-bank-heist-gta5')
local CFG = m:CFG()

local settingsReady = false
local worldSpawned = false

AddStateBagChangeHandler('PacificDoorsStatus', 'global', function(bagName, key, value)
    m.SyncPacificDoors(value)
end)

AddStateBagChangeHandler('PacificUsedZones', 'global', function(bagName, key, value)
    m.RemoveUsedZones(value)
end)

AddStateBagChangeHandler('PacificVaultOpened', 'global', function(bagName, key, value)
    if value ~= true then return end

    m.CreateTrolleyZones()
    m.OpenVaultDoor()
end)

local function setupHeistWorld()
    if not settingsReady or not worldSpawned then
        return
    end

    m.LockDoors()

    if GlobalState.PacificVaultOpened then
        m.CreateTrolleyZones()
    end
end

m:On('settingsInit', function()
    settingsReady = true
    setupHeistWorld()
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    worldSpawned = true
    setupHeistWorld()
end)

m:OnNet('startParticles', function(spotIndex)
    local coords = CFG.UnlockSpots[spotIndex].particleCoords
    local distance = #(CPlayer().Coords - coords)

    if distance >= 100.0 then return end
    m.StartParticles(coords)
end)

m:OnStart(function()
    m.heist:on('heistStarted', function()
        m.ResetVaultDoor()
        m.CreateUnlockSpots()
        m.CreateHackSpot()
    end)

    m.heist:on('heistLocallyStarted', function()
        GAME.MissionText(i18n('pacific_heist_place_charge_door'), 5000)
    end)

    m.heist:on('shouldRegenerate', function()
        m.StopHacking()
        m.RemoveUnlockSpots()
        m.RemoveHackingSpot()
        m.RemoveTrolleyZones()

        m.ResetVaultDoor()
        m.LockDoors()
    end)

    while true do
        Wait(7500)

        local doorDistance = #(CPlayer().Coords - CFG.VaultCoords)

        if doorDistance <= 50.0 then
            m.ApplyDoorStates()

            local vaultDoor = m.GetVaultDoor()
            local doorExists = DoesEntityExist(vaultDoor)

            if doorExists and GlobalState.PacificVaultOpened and not Entity(vaultDoor).state.isOpening then
                m.OpenVaultDoor(true)
            end
        end
    end
end)