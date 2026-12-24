--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = m:CFG()

local MAX_SPAWNED_ZOMBIES <const> = 12
local MAX_ZOMBIES_SPAWN_TRIES <const> = 10
local DELAY_BETWEEN_SPAWNS <const> = 1000
local DESPAWN_DISTANCE <const> = 160.0
local HATE_CLEAR_DISTANCE <const> = 60.0
local DELETED_AFTER_DEATH_DELAYS <const> = { 8000, 13000 }

local zombiesActive = false
local lastZombieSpawn = 0
local zombiesGroupHash = nil

local spawningZombie = false
local spawnedZombies = {}

local lastPostfxTimeout
local ZOMBIE_POSTFX_NAME = "MenuMGIslandHeistIn"
local ZOMBIE_POSTFX_DURATION = 10000

local function hitByZombieEffect()
    if lastPostfxTimeout then
        SEED.ClearTimeout(lastPostfxTimeout)
        lastPostfxTimeout = nil
    else
        AnimpostfxPlay(ZOMBIE_POSTFX_NAME, ZOMBIE_POSTFX_DURATION, true)
    end

    lastPostfxTimeout = SEED.SetTimeout(ZOMBIE_POSTFX_DURATION, function()
        AnimpostfxStop(ZOMBIE_POSTFX_NAME)
        lastPostfxTimeout = nil
    end)
end

local function tryGetZombieSpawnCoords()
    IO.Debug('Trying to get zombie spawn coords')
    for i = 1, MAX_ZOMBIES_SPAWN_TRIES do
        local PlayerCoords = CPlayer().Coords

        local negX, negY = math.random(0, 1), math.random(0, 1)
        local offX, offY = math.random(60, 100), math.random(60, 100)

        if negX == 1 then
            offX = offX * -1
        end

        if negY == 1 then
            offY = offY * -1
        end

        local foundCoords, coords = GetSafeCoordForPed(PlayerCoords.x + offX, PlayerCoords.y + offY, PlayerCoords.z, false, 4 | 8)
        if foundCoords then
            local PlayerID = CPlayer().ID
            local activePlayers = {}
            local otherPlayerNear = false

            for j = 1, #activePlayers do
                local targetPlayer = activePlayers[j]

                if targetPlayer ~= PlayerID then
                    local targetPed = GetPlayerPed(targetPlayer)

                    if #(GetEntityCoords(targetPed) - coords) < 20.0 then
                        IO.Debug('Player near spawn zombie coords', GetEntityCoords(targetPed), coords, #(GetEntityCoords(targetPed) - coords))
                        otherPlayerNear = true
                        break
                    end
                end
            end

            if not otherPlayerNear then
                return coords
            end
        end

        Wait(100)
    end

    return nil
end

local function trySpawnZombie()
    local zombieModel = m.ZOMBIE_PED_MODELS[math.random(1, #m.ZOMBIE_PED_MODELS)]

    local spawnCoords = tryGetZombieSpawnCoords()
    if not spawnCoords or not zombiesActive then
        return nil
    end

    IO.Debug('Spawning zombie at coords', spawnCoords)
    local zombiePed = GAME.SpawnPed(zombieModel, spawnCoords, math.random(0, 360) + 0.0, false)

    SetPedArmour(zombiePed, 100)
    SetPedAccuracy(zombiePed, 25)
    SetPedSeeingRange(zombiePed, 300.0)
    SetPedHearingRange(zombiePed, 300.0)

    local bigZombie = math.random(1, 100) <= 10
    if bigZombie then
        SetEntityMaxHealth(zombiePed, 250)
        SetEntityHealth(zombiePed, 250)
    end

    SetPedCombatAttributes(zombiePed, rageE.CombatAttribute.CAN_CAPTURE_ENEMY_PEDS, true)
    SetPedCombatAttributes(zombiePed, rageE.CombatAttribute.ALWAYS_FLEE, false)
    SetPedCombatAttributes(zombiePed, rageE.CombatAttribute.CAN_FIGHT_ARMED_PEDS_WHEN_NOT_ARMED, true)
    SetPedCombatAttributes(zombiePed, rageE.CombatAttribute.ALWAYS_FIGHT, true)
    SetPedCombatRange(zombiePed, rageE.CombatRange.FAR)
    SetPedAlertness(zombiePed, rageE.AlertnessState.MUST_GO_TO_COMBAT)
    SetAmbientVoiceName(zombiePed, 'ALIENS')
    SetPedEnableWeaponBlocking(zombiePed, true)
    SetPedRelationshipGroupHash(zombiePed, zombiesGroupHash)
    DisablePedPainAudio(zombiePed, true)
    SetPedDiesInWater(zombiePed, false)
    SetPedDiesWhenInjured(zombiePed, false)
    SetPedDiesInstantlyInWater(zombiePed, true)
    SetPedIsDrunk(zombiePed, true)
    SetPedConfigFlag(zombiePed, 100, true)

    local freeAnimSet = GAME.RequestAnimSet('move_m@drunk@verydrunk')
    SetPedMovementClipset(zombiePed, 'move_m@drunk@verydrunk', 1.0)
    freeAnimSet()

    ApplyPedDamagePack(zombiePed, 'BigHitByVehicle', 0.0, 9.0)
    ApplyPedDamagePack(zombiePed, 'SCR_Dumpster', 0.0, 9.0)
    ApplyPedDamagePack(zombiePed, 'SCR_Torture', 0.0, 9.0)
    StopPedSpeaking(zombiePed, true)

    TaskWanderStandard(zombiePed, 1.0, 10)

    return zombiePed
end

function m.StartZombies()
    if zombiesActive then
        return
    end

    zombiesActive = true
    m.Frame:SendMessage({ action = 'toggleZombieCounter', show = true })

    m:ThreadNow(function()
        while zombiesActive do
            local PlayerCoords = CPlayer().Coords
            local playerPed = CPlayer().Ped
            local timeNow = GetGameTimer()

            for i = #spawnedZombies, 1, -1 do
                local zombie = spawnedZombies[i]
                if not zombie then
                    goto continue
                end

                local zombiePed = zombie.ped

                local distance = #(GetEntityCoords(zombiePed) - PlayerCoords)

                if distance >= DESPAWN_DISTANCE or (zombie.deletedAt and timeNow > zombie.deletedAt) then
                    table.remove(spawnedZombies, i)
                    GAME.DeleteEntity(zombiePed)
                    goto continue
                end

                if not zombie.markedDeadAt and IsEntityDead(zombiePed) then
                    zombie.markedDeadAt = timeNow
                    zombie.deletedAt = timeNow + math.random(DELETED_AFTER_DEATH_DELAYS[1], DELETED_AFTER_DEATH_DELAYS[2])
                    goto continue
                end

                if distance >= HATE_CLEAR_DISTANCE then
                    if GetIsTaskActive(zombiePed, 128)
                        or GetIsTaskActive(zombiePed, 307)
                        or GetIsTaskActive(zombiePed, 308)
                        or GetIsTaskActive(zombiePed, 340)
                        or GetIsTaskActive(zombiePed, 342)
                        or GetIsTaskActive(zombiePed, 343)
                        or GetIsTaskActive(zombiePed, 344)
                        or GetIsTaskActive(zombiePed, 346)
                        or GetIsTaskActive(zombiePed, 352)
                    then
                        ClearPedTasks(zombiePed)
                    end
                else
                    if not IsPedInCombat(zombiePed, playerPed) then
                        TaskCombatPed(zombiePed, playerPed, 67108864 , 16 )
                    end
                end

                if IsPedRunning(zombiePed) then
                    local zombieSpeed = GetEntityVelocity(zombiePed)
                    zombieSpeed = zombieSpeed * 0.9
                    SetEntityVelocity(zombiePed, zombieSpeed.x, zombieSpeed.y, zombieSpeed.z)
                end

                :: continue ::
            end

            if not spawningZombie and #spawnedZombies < MAX_SPAWNED_ZOMBIES then
                if timeNow > lastZombieSpawn + DELAY_BETWEEN_SPAWNS then
                    spawningZombie = true

                    m:ThreadNow(function()
                        local zombiePed = trySpawnZombie()
                        if not zombiePed then
                            spawningZombie = false
                            return
                        end

                        spawnedZombies[#spawnedZombies + 1] = {
                            ped = zombiePed,
                            markedDeadAt = nil,
                            deletedAt = nil
                        }

                        lastZombieSpawn = timeNow

                        spawningZombie = false
                    end)
                end
            end

            SetAiMeleeWeaponDamageModifier(0.1)

            Wait(0)
        end
    end)
end

function m.StopZombies()
    if not zombiesActive then
        return
    end

    zombiesActive = false
    lastZombieSpawn = 0

    spawningZombie = false

    for i = #spawnedZombies, 1, -1 do
        local zombie = spawnedZombies[i]
        if zombie then
            GAME.DeleteEntity(zombie.ped)
        end
    end

    table.wipe(spawnedZombies)

    m.Frame:SendMessage({ action = 'toggleZombieCounter', show = false })
end

m:OnStart(function()
    local _, groupHash = AddRelationshipGroup('ZOMBIE')
    zombiesGroupHash = groupHash

    SetRelationshipBetweenGroups(5, groupHash, `PLAYER`)
    SetRelationshipBetweenGroups(5, `PLAYER`, groupHash)
end)

AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' or not zombiesActive then return end

    local victim, attacker, victimDied, weaponHash, isMelee = args[1], args[2], args[4], args[5], args[10]

    if GetPedRelationshipGroupHash(attacker) == zombiesGroupHash and victim == CPlayer().Ped then
        IO.Debug("CPlayer got hit by a zombie")
        hitByZombieEffect()
    end
end)

AddEventHandler('entityDamaged', function(victim, attacker)
    if not zombiesActive
        or attacker ~= CPlayer().Ped
        or GetPedRelationshipGroupHash(victim) ~= zombiesGroupHash
        or not IsEntityDead(victim) then
        return
    end

    IO.Debug("CPlayer killed a zombie")
    m.Frame:SendMessage({ action = 'incrementZombieCounter' })
end)