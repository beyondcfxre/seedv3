--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

S.Register('bandage', i18n('bandage'), {
    category = 'medic',
    icon = 'bandage',
    weight = 0.1,
    preset = m.ItemPresets.CONSUMABLE,
    statuses = {},
    healthCooldown = 0
})

local BANDAGE_COOLDOWN <const> = 10

m:OnNet('bandage:used', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return
    end

    local item = S.FindItem(player, nil, 'bandage')

    if not item then
        return
    end

    local now = os.time()
    local lastUse = player:GetSession('bandage:lastUse') or 0

    if now - lastUse < BANDAGE_COOLDOWN then
        return
    end

    if not S.Consume(player, item, 1) then
        return
    end

    player:SetSession('bandage:lastUse', now)

    local ped = player:GetPed()

    if ped and ped ~= 0 and GetEntityHealth(ped) > 0 then
        local maxHealth = GetEntityMaxHealth(ped)
        SetEntityHealth(ped, math.min(maxHealth, GetEntityHealth(ped) + 35))
    end

    S.Log(player, 'items.medicine.bandage', '${actor} a utilisé un bandage', {})
end)

S.Register('medkit', 'Trousse de soins', {
    category = 'medic',
    icon = 'medkit',
    weight = 1.5,
    canRemove = true
})
