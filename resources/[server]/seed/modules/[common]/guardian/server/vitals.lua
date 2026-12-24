--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local SCFG = m.ServerConfig or {}
local MAX_HEALTH <const> = SCFG.MaxHealth or 200
local MAX_ARMOUR <const> = SCFG.MaxArmour or 100

local vitals = {}

function m.GetVitals(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return nil
    end

    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return vitals[playerId]
    end

    local previous = vitals[playerId]
    local health = m.GetEntityNumber(ped, 'GetEntityHealth')
    local armour = m.GetEntityNumber(ped, 'GetPedArmour')

    local entry = {
        health = health or (previous and previous.health) or 0,
        armour = armour or (previous and previous.armour) or 0,
        dead = m.IsPedDead(ped),
        updatedAt = GetGameTimer(),
    }

    vitals[playerId] = entry
    return entry
end

function m.SetVitals(playerId, health, armour)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return false
    end

    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return false
    end

    if health and SetEntityHealth then
        SetEntityHealth(ped, math.max(0, math.min(MAX_HEALTH, math.floor(health))))
    end

    if armour and SetPedArmour then
        SetPedArmour(ped, math.max(0, math.min(MAX_ARMOUR, math.floor(armour))))
    end

    m.GetVitals(playerId)
    return true
end

function m.IsDead(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return false
    end

    local ped = player:GetPed()
    return ped ~= 0 and DoesEntityExist(ped) and m.IsPedDead(ped) or false
end

CreateThread(function()
    local wasDead = {}

    while true do
        Wait(2000)

        for playerId, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                local dead = m.IsDead(playerId)

                if dead and not wasDead[playerId] then
                    local damage = m.GetLastDamage(playerId, 15000)

                    SEED.Emit('guardian:death', player, damage and damage.weapon or nil, damage and damage.attackerId or nil)
                end

                wasDead[playerId] = dead
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    vitals[source] = nil
end)
