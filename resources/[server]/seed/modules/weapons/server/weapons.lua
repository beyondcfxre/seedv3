--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

m.Server = m.Server or {}

local S = m.Server

function S.FindItem(player, uid, name)
    if not player then
        return nil
    end

    local ok, items = pcall(function()
        return player:GetInventoryItems()
    end)

    if ok and type(items) == 'table' then
        for i = 1, #items do
            local item = items[i]
            local itemUid = item.uid or item.uniqueId or item.id

            if (uid and itemUid == uid and (not name or item.name == name)) or (not uid and name and item.name == name) then
                return item
            end
        end
    end

    local character = player.GetCharacter and player:GetCharacter() or nil
    local inventory = character and character.inventory

    if inventory and inventory.items then
        for i = 1, #inventory.items do
            local item = inventory.items[i]
            local itemUid = item.uid or item.uniqueId or item.id

            if (uid and itemUid == uid and (not name or item.name == name)) or (not uid and name and item.name == name) then
                return item
            end
        end
    end

    return nil
end

function S.GetExtra(item, key)
    if not item then
        return nil
    end

    if type(item.GetExtra) == 'function' then
        return item:GetExtra(key)
    end

    return item.extra and item.extra[key]
end

function S.SetExtra(item, key, value)
    if not item then
        return
    end

    if type(item.SetExtra) == 'function' then
        item:SetExtra(key, value)
        return
    end

    item.extra = item.extra or {}
    item.extra[key] = value
end

function S.Log(player, category, message, data)
    local logs = Modules.Get('logs')

    if not logs then
        return
    end

    data = data or {}
    data.actor = player

    logs.Write(category, message, data)
end

function S.GetMaxDurability(weaponName)
    local weapon = m.GetWeapon and m.GetWeapon(weaponName) or nil
    local parameters = weapon and weapon.parameters

    return parameters and parameters.durability or nil
end

local function matchesCurrentWeapon(player, invItem)
    local character = player:GetCharacter()
    local current = character and character.currentWeapon
    local uid = invItem.uid or invItem.uniqueId or invItem.id

    return current ~= nil and current.name == invItem.name and current.uid == uid
end

local function clearCurrentWeapon(player, invItem)
    if matchesCurrentWeapon(player, invItem) then
        player:GetCharacter().currentWeapon = nil
    end
end

m:OnNet('weaponStateUpdated', function(playerId, weaponName, weaponUniqueId, clipSize, durability)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, weaponUniqueId, weaponName)

    if not item then
        return
    end

    local definition = SEED.GetItem(weaponName)

    if not definition or definition.category ~= 'weapon' then
        return
    end

    if clipSize ~= nil then
        local ammo = math.tointeger(tonumber(clipSize)) or 0
        local storedAmmo = tonumber(S.GetExtra(item, 'ammo'))
        S.SetExtra(item, 'ammo', math.max(0, math.min(storedAmmo or 500, ammo, 500)))
    end

    local maximum = S.GetMaxDurability(weaponName)

    if durability ~= nil and maximum then
        local value = math.tointeger(tonumber(durability)) or 0
        local storedDurability = tonumber(S.GetExtra(item, 'durability'))
        S.SetExtra(item, 'durability', math.max(0, math.min(storedDurability or maximum, value, maximum)))
    end

    player:SaveCharacter()
end)

m:OnNet('isClipFull:result', function(playerId, weaponUniqueId, isFull)
    local player = SEED.GetPlayer(playerId)

    if player and type(isFull) == 'boolean' then
        local values = player:GetSession('weaponClips') or {}
        player:SetSession('weaponClips', values)
        values[tostring(weaponUniqueId)] = isFull
    end
end)

m:OnNet('unequipped', function(playerId, weaponName, weaponUniqueId, reason)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, weaponUniqueId, weaponName)

    if not item then
        return
    end

    clearCurrentWeapon(player, item)
    SEED.Emit('weapon:unequipped', player, item, reason)
end)

m:OnNet('carriedWeaponChoice', function(playerId, slot, weaponName, weaponUniqueId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    slot = math.tointeger(tonumber(slot))

    if not slot then
        return
    end

    local choices = player:GetSession('carriedWeaponChoices') or {}
    player:SetSession('carriedWeaponChoices', choices)

    if weaponName == nil then
        choices[slot] = nil
        return
    end

    local item = S.FindItem(player, weaponUniqueId, weaponName)

    if not item then
        return
    end

    choices[slot] = {
        name = weaponName,
        uniqueId = weaponUniqueId,
    }
end)

m:OnNet('refreshCarriedWeapons', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local choices = player:GetSession('carriedWeaponChoices') or {}
    m:EmitClient('carriedWeapons', playerId, choices)
end)

local function findClip(player, weaponItem)
    local weapon = m.GetWeapon and m.GetWeapon(weaponItem.name) or nil

    if not weapon then
        return nil, nil
    end

    local clips = GlobalCFG.WeaponsClips or {}

    for clipName, clip in pairs(clips) do
        if clip.group == weapon.group and (not clip.weapons or Utils.Table.Has(clip.weapons, weaponItem.name)) then
            local clipItem = S.FindItem(player, nil, clipName)

            if clipItem then
                return clipItem, clipName
            end
        end
    end

    return nil, nil
end

m:OnNet('reloadCurrentWeapon', function(playerId, weaponName, weaponUniqueId)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, weaponUniqueId, weaponName)

    if not item then
        return
    end

    local clipItem, clipName = findClip(player, item)

    if not clipItem then
        player:Notify(i18n('weapons_no_clip'))
        return
    end

    local clip = GlobalCFG.WeaponsClips[clipName]
    local size = math.tointeger(tonumber(clip.ammoSize or clip.size) or 0) or 30

    if type(clipItem.Remove) == 'function' then
        clipItem:Remove(1)
    elseif type(player.RemoveItem) == 'function' then
        player:RemoveItem(clipName, 1)
    end

    S.SetExtra(item, 'ammo', size)
    player:SaveCharacter()

    m:EmitClient('reload', playerId, weaponName, weaponUniqueId, clipName)
end)

m:OnNet('tryThrown', function(playerId, weaponName, weaponUniqueId)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, weaponUniqueId, weaponName)

    if not item then
        return
    end

    local definition = SEED.GetItem(weaponName)

    if definition and definition.category == 'weapon' and type(item.Remove) == 'function' then
        item:Remove(1)
    elseif definition and definition.category == 'weapon' and item.name then
        player:RemoveItem(item.name, 1)
    end

    clearCurrentWeapon(player, item)
    player:SaveCharacter()
end)

m:OnNetCb('canisterPoured', function(playerId, reply, weaponName, weaponUniqueId, vehicleNetId, vehicleFuelLevel, vehicleFuelCapacity, poured)
    local player = SEED.GetPlayer(playerId)

    if not player or weaponName ~= 'weapon_petrolcan' or type(weaponUniqueId) ~= 'string' then
        return reply(nil)
    end

    local inventory = Modules.Get('inventory')
    local I = inventory and inventory.Internal
    local inv = I and I.characterInventory(player)
    local record = inv and I.findRecord(inv, weaponUniqueId)

    if not record or record.name ~= 'weapon_petrolcan' then
        return reply(nil)
    end

    local held = math.max(0.0, tonumber(record.extra and record.extra.litters) or 0.0)

    poured = tonumber(poured) or 0.0

    if poured ~= poured then
        poured = 0.0
    end

    poured = math.max(0.0, math.min(poured, held))

    if poured <= 0 then
        return reply(held)
    end

    local netId = math.tointeger(tonumber(vehicleNetId)) or 0
    local vehicle = netId > 0 and NetworkGetEntityFromNetworkId(netId) or 0

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return reply(held)
    end

    local ped = GetPlayerPed(playerId)

    if not ped or ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(vehicle)) > 8.0 then
        return reply(held)
    end

    local capacity = math.max(0.0, math.min(100.0, tonumber(vehicleFuelCapacity) or 100.0))
    local stateLevel = Entity(vehicle).state.fuelLevel
    local level = type(stateLevel) == 'number' and stateLevel or (tonumber(vehicleFuelLevel) or 0.0)

    poured = math.min(poured, math.max(0.0, capacity - level))

    local vehicleMod = Modules.Get('vehicle')

    if vehicleMod and vehicleMod.SetVehicleFuelLevel then
        vehicleMod.SetVehicleFuelLevel(netId, math.min(capacity, level + poured))
    end

    I.syncExtraChanges(inv)
    record.extra = record.extra or {}
    record.extra.litters = math.floor((held - poured) * 10 + 0.5) / 10
    I.syncExtraChanges(inv)
    I.save(inv)

    reply(record.extra.litters)
end)

SEED.On('player:characterSelected', function(player, character)
    character.currentWeapon = nil
    character.weaponStyles = character.weaponStyles or {}
end)

SEED.On('player:itemRemoved', function(player, name)
    local character = player:GetCharacter()
    local current = character and character.currentWeapon

    if current and current.name == name and not S.FindItem(player, current.uid, name) then
        character.currentWeapon = nil
        m:EmitClient('unequip', player.source)
    end
end)
