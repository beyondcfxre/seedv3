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

local CFG = m:CFG()

local SLOP <const> = 2000
local DEFAULT_PERCENT <const> = 25

S.Register('weapon_repair', i18n('items_preset_weapon_repair'), {
    category = 'tool',
    icon = 'weapon_repair',
    weight = 0.5,
    preset = m.ItemPresets.WEAPON_REPAIR,
    weaponRepair = DEFAULT_PERCENT
})

local function maxDurability(weaponName)
    local weapons = Modules.Get('weapons')

    if not weapons then
        return nil
    end

    local weapon = weapons.GetWeapon and weapons.GetWeapon(weaponName) or nil
    local parameters = weapon and weapon.parameters

    return parameters and parameters.durability or nil
end

local function pending(player)
    return player:GetSession('weaponRepair')
end

m:OnNet('weaponRepair:begin', function(playerId, kitInventoryId, kitUid, weaponUid)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) or pending(player) then
        return
    end

    local kit = S.FindItem(player, kitUid, 'weapon_repair')
    local weapon = S.FindItem(player, weaponUid)

    if not kit or not weapon then
        player:Notify(i18n('items_weapon_repair_no_weapon'))
        return
    end

    local definition = SEED.GetItem(weapon.name)

    if not definition or definition.category ~= 'weapon' then
        player:Notify(i18n('items_weapon_repair_no_weapon'))
        return
    end

    local maximum = maxDurability(weapon.name)

    if not maximum then
        player:Notify(i18n('items_weapon_repair_no_durability'))
        return
    end

    local current = tonumber(S.GetExtra(weapon, 'durability')) or maximum

    if current >= maximum then
        player:Notify(i18n('items_weapon_repair_full'))
        return
    end

    player:SetSession('weaponRepair', {
        kitUid = kitUid,
        weaponUid = weaponUid,
        maximum = maximum,
        percent = tonumber(S.GetExtra(kit, 'percent')) or tonumber(kit.weaponRepair) or DEFAULT_PERCENT,
        startedAt = GetGameTimer(),
    })

    m:EmitClient('weaponRepair:start', playerId, CFG.WeaponRepair.UseDuration or 8000)
end)

m:OnNet('weaponRepair:cancel', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('weaponRepair')
    end
end)

m:OnNet('weaponRepair:finish', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local work = player and pending(player)

    if not player or not work then
        return
    end

    player:ClearSession('weaponRepair')

    if GetGameTimer() - work.startedAt < (CFG.WeaponRepair.UseDuration or 8000) - SLOP then
        return
    end

    local kit = S.FindItem(player, work.kitUid, 'weapon_repair')
    local weapon = S.FindItem(player, work.weaponUid)

    if not kit or not weapon then
        return
    end

    local gain = math.ceil(work.maximum * (work.percent / 100.0))
    local current = tonumber(S.GetExtra(weapon, 'durability')) or work.maximum
    local newDurability = math.min(work.maximum, current + gain)

    S.Consume(player, kit, 1)
    S.SetExtra(weapon, 'durability', newDurability)
    player:SaveCharacter()

    player:Notify(i18n('items_weapon_repair_done', math.floor((newDurability / work.maximum) * 100)))

    SEED.Emit('weapon:repaired', player, weapon, newDurability)
    S.Log(player, 'items.weaponRepair.used', '${actor} a réparé une arme', {
        weapon = weapon.name,
    })
end)
