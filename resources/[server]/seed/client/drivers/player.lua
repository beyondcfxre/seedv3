--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.RevivePlayer(coords, heading, reviveSource)
    local playerPed = PlayerPedId()
    SEED.EmitSync('playerReviving')
    SEED.SpawnPlayer(nil, coords or GetEntityCoords(playerPed), heading or GetEntityHeading(playerPed), nil, reviveSource)
    SEED.Emit('playerRevived')
end

function SEED.HealPlayer(amount)
    local playerPed = PlayerPedId()
    local currentHealth = GetEntityHealth(playerPed)
    local maxHealth = GetEntityMaxHealth(playerPed)
    if not amount then
        amount = maxHealth
    else
        amount = math.min(currentHealth + amount, maxHealth)
    end

    SetEntityHealth(playerPed, amount)
end

function SEED.SetPlayerHealth(health)
    SetEntityHealth(PlayerPedId(), health)
end

function SEED.SetPlayerArmour(armour)
    SetPedArmour(PlayerPedId(), armour)
end
