--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('guardian')
local CFG = m:CFG()

local weaponsMod = Modules.Get('weapons')

local COMPLEMENTARY_WEAPONS_NAMES = IS_GTA5 and {
    [`weapon_unarmed`] = 'poings',
    [`weapon_remotesniper`] = 'remote sniper',
    [`weapon_grenadelauncher_smoke`] = 'lance grenade smoke',
    [`weapon_passenger_rocket`] = 'roquette',
    [`weapon_airstrike_rocket`] = 'roquette airstrike',
    [`object`] = 'objet',
    [`vehicle_weapon_tank`] = 'canon à eau',
    [`vehicle_weapon_space_rocket`] = 'roquette de véhicule',
    [`vehicle_weapon_player_laser`] = 'laser de véhicule',
    [`ammo_rpg`] = 'roquette',
    [`ammo_tank`] = 'tank',
    [`ammo_space_rocket`] = 'roquette',
    [`ammo_player_laser`] = 'laser',
    [`ammo_enemy_laser`] = 'laser',
    [`weapon_fire`] = 'feu',
    [`weapon_heli_crash`] = 'crash hélico',
    [`weapon_rammed_by_car`] = 'véhicule',
    [`weapon_run_over_by_car`] = 'véhicule',
    [`weapon_hit_by_water_cannon`] = 'canon à eau',
    [`weapon_exhaustion`] = 'épuisement',
    [`weapon_explosion`] = 'explosion',
    [`weapon_electric_fence`] = 'barrière électrique',
    [`weapon_bleeding`] = 'saignement',
    [`weapon_drowning_in_vehicle`] = 'manque d\'oxygène sous l\'eau dans un véhicule',
    [`weapon_drowning`] = 'manque d\'oxygène sous l\'eau',
    [`weapon_barbed_wire`] = 'barbelés',
    [`weapon_vehicle_rocket`] = 'roquette de véhicule',
    [`vehicle_weapon_rotors`] = 'hélices de véhicule',
    [`weapon_air_defence_gun`] = 'Air Defence Gun',
    [`weapon_animal`] = 'animal',
    [`weapon_cougar`] = 'jaguar',
    [`weapon_fall`] = 'chute'
} or {}

function m.AddUnsignedKeys(set)
    local keys = {}

    for k in pairs(set) do
        keys[#keys + 1] = k
    end

    for i = 1, #keys do
        set[ujoaat(keys[i])] = true
    end
end

m.AddUnsignedKeys(CFG.BlockedPopulationPeds)

local weaponNameCache <const> = {}

function m.GetWeaponName(weaponHash)
    local weaponName = COMPLEMENTARY_WEAPONS_NAMES[weaponHash] or weaponNameCache[weaponHash]
    if not weaponName then
        local weapon = weaponsMod.GetWeaponFromHash(weaponHash)
        weaponName = weapon and weapon:GetName() or string.format('inconnu (0x%x)', weaponHash)
        weaponNameCache[weaponHash] = weaponName
    end

    return weaponName
end

function m.TranslateDeathCause(weaponHash)
    local weaponName = weaponHash and m.GetWeaponName(weaponHash) or 'inconnu'
    return weaponName:gsub('^%l', string.upper)
end
