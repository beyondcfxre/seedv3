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

local samples = {}

local function samplePlayer(playerId, player)
    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return
    end

    local health = m.GetEntityNumber(ped, 'GetEntityHealth')
    local armour = m.GetEntityNumber(ped, 'GetPedArmour')

    if not health then
        return
    end

    armour = armour or 0

    local previous = samples[playerId]
    local suspicious = 0

    if health > MAX_HEALTH or armour > MAX_ARMOUR then
        suspicious = 2
        m.Report(playerId, 'godmode.maxVitals', ('health %d, armour %d'):format(health, armour), 2)
    elseif previous then
        local damage = m.GetLastDamage(playerId, 4000)

        if damage and health >= previous.health and health > 0 then
            suspicious = previous.suspicious + 1
        end
    end

    samples[playerId] = {
        health = health,
        armour = armour,
        suspicious = suspicious,
    }

    if suspicious >= 2 and previous and previous.suspicious < 2 then
        m.Report(playerId, 'godmode.noDamage', ('health stayed at %d after %s'):format(
            health,
            m.GetDamageCause(m.GetLastDamage(playerId, 4000) and m.GetLastDamage(playerId, 4000).weapon)
        ), 2)

        suspicious = 0
        samples[playerId].suspicious = 0
    end
end

CreateThread(function()
    while true do
        Wait(SCFG.VitalSampleMs or 2000)

        for playerId, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() and m.IsAlive(playerId) then
                samplePlayer(playerId, player)
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    samples[source] = nil
end)

function m.GetVitalSample(playerId)
    return samples[playerId]
end
