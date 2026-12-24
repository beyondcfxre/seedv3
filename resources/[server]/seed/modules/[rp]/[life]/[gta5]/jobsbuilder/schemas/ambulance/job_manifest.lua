--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local WHEELCHAIR_MODEL <const> = `prop_wheelchair_01`
local STRETCHER_MODEL <const> = `loweredstrykergurney`

m.Schema 'ambulance'
:Label(i18n('hospital'))
:Description 'Métier d\'ambulancier'
:AddonField { type = 'coords', name = 'HospitalInside', label = 'editor_label_hospital_interior' }
:AddonField { type = 'coords', name = 'HospitalOutside', label = 'editor_label_hospital_exterior' }
:AddonField { type = 'zone', name = 'HelicopterSpawner', label = 'editor_label_helicopter_spawn_activation', markerType = -1 }
:AddonField { type = 'entity_spawn', name = 'HelicopterSpawn', label = 'editor_label_helicopter_spawn_2' }
:AddonField { type = 'zone', name = 'HelicopterDeleter', label = 'editor_label_helicopter_storage', helpText = 'store_vehicle_with_control', markerType = 1, markerScale = vec3(4.0, 4.0, 1.5), markerOnlyInVehicle = true }
:Set('managementMenuOptions', { wash = false })
:Set('LockersPermissionsGroup', 'AMBULANCE')
:Set('Errors', {
    [0x1] = "generic_error",
    [0x2] = "error_material_amount",
    [0x3] = "error_no_players_nearby",
    [0x4] = "error_no_money",
    [0x5] = "entity_already_taken",
    [0x6] = "entity_already_present",
    [0x7] = "need_to_be_in_duty",
    [0x8] = "hospital_equipment_limit",
    [0x9] = "hospital_equipment_not_from_here",
    [0xA] = "hospital_equipment_nothing_to_store",
    [0xB] = "hospital_equipment_occupied",
    [0xC] = "hospital_healer_medic_on_duty",
    [0xD] = "illegal_doctor_already_full_health",
    [0xE] = "not_enough_money_for_operation",
    [0xF] = "bag_full",
    [0x10] = "illegal_doctor_cannot_be_healed",
    [0x11] = "ambulance_bandage_needs_doctor"
})
:Set('WheelchairModel', WHEELCHAIR_MODEL)
:Set('StretcherModel', STRETCHER_MODEL)
:Set('Offsets', {
    [WHEELCHAIR_MODEL] = {
        vector3(0.0, -0.3, -0.6),
        vector3(0.0, 0.0, 0.0)
    },
    [STRETCHER_MODEL] = {
        vector3(0.0, -1.0, -1.0),
        vector3(0.0, 10.0, 270.0)
    }
})
:Set('PushedOffsets', {
    [WHEELCHAIR_MODEL] = {
        vector3(0.0, -0.3, -0.6),
        vector3(0.0, 0.0, 180.0)
    },
    [STRETCHER_MODEL] = {
        vector3(0.0, -1.0, 0.8),
        vector3(0.0, 0.0, 0.0)
    }
})
:Set('VehicleOffsets', {
    [`gbemsbisonstx`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.7),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.5, 0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`AMBULANCE`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -3.4, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -1.7, 0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`roxv450ambu`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -3.4, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -1.7, 0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`AMOCEAN`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.0, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`AMSANDY`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.0, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`amb_rox_ambu`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.4, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`AMPALETO`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.2, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`AMPILLBOX`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.0, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`gbemsesperta`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.0, 0.0),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.0, -0.6),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`onx_ambking`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -2.5, 0.8),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -2.5, 0.2),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`onx_ambjog3`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -1.4, 0.3),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -1.4, -0.3),
            vector3(0.0, 0.0, 270.0)
        }
    },
    [`onx_ambjog`] = {
        [WHEELCHAIR_MODEL] = {
             vector3(0.0, -1.8, 0.4),
             vector3(0.0, 0.0, 0.0)
        },
        [STRETCHER_MODEL] = {
            vector3(0.0, -1.8, -0.2),
            vector3(0.0, 0.0, 270.0)
        }
    }
})
:Set('VehiclePushedOffsets', {
    [`gbemsbisonstx`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.7),
        [STRETCHER_MODEL] = vector3(0.0, -2.5, 1.9)
    },
    [`AMBULANCE`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -3.4, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -1.7, 1.9)
    },
    [`roxv450ambu`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -3.4, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -1.7, 1.9)
    },
    [`AMOCEAN`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -2.0, 1.5)
    },
    [`AMSANDY`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -2.0, 1.5)
    },
    [`amb_rox_ambu`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -2.4, 1.5)
    },
    [`AMPALETO`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -2.2, 1.5)
    },
    [`AMPILLBOX`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -2.0, 1.5)
    },
    [`gbemsesperta`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.0, 0.0),
        [STRETCHER_MODEL] = vector3(0.0, -2.0, 1.1)
    },
    [`onx_ambking`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -2.5, 0.8),
        [STRETCHER_MODEL] = vector3(0.0, -2.5, 1.9)
    },
    [`onx_ambjog3`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -1.4, 0.3),
        [STRETCHER_MODEL] = vector3(0.0, -1.4, 1.4)
    },
    [`onx_ambjog`] = {
        [WHEELCHAIR_MODEL] = vector3(0.0, -1.8, 0.4),
        [STRETCHER_MODEL] = vector3(0.0, -1.8, 1.5)
    }
})
:Set('VehicleCameraOffsets', {
    [`gbemsbisonstx`] = vector3(0.0, 0.2, 0.0),
    [`AMBULANCE`] = vector3(0.0, 0.6, -0.1),
    [`roxv450ambu`] = vector3(0.0, 0.8, -0.1),
    [`AMOCEAN`] = vector3(0.0, 0.5, -0.2),
    [`AMSANDY`] = vector3(0.0, 0.5, -0.2),
    [`amb_rox_ambu`] = vector3(0.0, 0.5, -0.1),
    [`AMPALETO`] = vector3(0.0, 0.6, -0.2),
    [`AMPILLBOX`] = vector3(0.0, 0.6, -0.2),
    [`gbemsesperta`] = vector3(0.0, 0.6, -0.6),
    [`onx_ambking`] = vector3(0.0, 0.6, -0.2),
    [`onx_ambjog3`] = vector3(0.0, 0.6, -0.2),
    [`onx_ambjog`] = vector3(0.0, 0.6, -0.2)
})
:Settings {
    icon = 'local_hospital',
    description = 'editor_description_treatment_rates_revival_delays_and_restocking',
    page = 'jobs.ems',
    fields = {
        {
            name = 'Bills',
            label = 'editor_label_service_rates',
            type = 'group',
            section = 'editor_section_invoices',
            fields = {
                { name = 'small_heal', label = 'editor_label_minor_treatments', type = 'number', min = 0 },
                { name = 'big_heal', label = 'editor_label_major_treatments', type = 'number', min = 0 },
                { name = 'revive', label = 'revival', type = 'number', min = 0 },
            },
        },
        { name = 'HealerPrice', label = 'editor_label_hospital_healer_price', help = 'editor_help_hospital_healer_price', type = 'number', min = 0, section = 'editor_section_hospital_desk' },
        { name = 'HealerMedicRange', label = 'editor_label_hospital_healer_medic_range', help = 'editor_help_hospital_healer_medic_range', type = 'number', min = 0, default = 100, section = 'editor_section_hospital_desk', serverOnly = true },
        {
            name = 'PharmacyItems',
            label = 'editor_label_hospital_pharmacy_items',
            type = 'group',
            isArray = true,
            section = 'editor_section_hospital_desk',
            fields = {
                { name = 'name', label = 'editor_label_item', type = 'item' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        { name = 'WeaponLicensePrice', label = 'editor_label_weapon_permit_price', type = 'number', min = 0, page = 'combat.weapons', section = 'editor_section_weapon_permit' },
        { name = 'ReviveReward', label = 'editor_label_revival_bonus', type = 'number', min = 0, help = 'editor_help_amount_earned_by_the_paramedic_for_each_revival', section = 'revival' },
        { name = 'TimeOfAnimation', label = 'editor_label_treatment_animation_duration_ms', type = 'number', min = 0, section = 'revival' },
        { name = 'PermanentDamageRatio', label = 'editor_label_permanent_damage_share_0_to_1', help = 'editor_help_permanent_damage_share_0_to_1', type = 'number', min = 0, max = 1, section = 'editor_section_permanent_damage', serverOnly = true },
        { name = 'ScreenEffectAfterRevive', label = 'editor_label_screen_effect_after_revival', type = 'string', page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'ScreenEffectAfterReviveDuration', label = 'editor_label_screen_effect_duration_ms', type = 'number', min = 0, page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'InjuredWalkStyleAfterReviveDuration', label = 'editor_label_injured_walk_duration_ms', help = 'editor_help_injured_walk_duration_ms', type = 'number', min = 0, page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'WeaponDisabledAfterReviveDuration', label = 'editor_label_time_without_a_weapon_ms', type = 'number', min = 0, page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'JumpingDisabledAfterReviveDuration', label = 'editor_label_time_without_jumping_ms', type = 'number', min = 0, page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'SprintingDisabledAfterReviveDuration', label = 'editor_label_time_without_sprinting_ms', type = 'number', min = 0, page = 'players.death', section = 'editor_section_after_effects' },
        { name = 'RespawnDelay', label = 'editor_label_delay_before_automatic_respawn_ms', type = 'number', min = 0, page = 'players.death', help = 'editor_help_if_nobody_comes_to_heal_them_the_player_respawns', section = 'death' },
        { name = 'AllowRespawn', label = 'editor_label_delay_before_respawn_is_allowed_ms', type = 'number', min = 0, page = 'players.death', help = 'editor_help_time_to_wait_before_being_able_to_choose_to_respawn_at', section = 'death' },
        { name = 'PurgeAllowRespawn', label = 'editor_label_delay_before_respawn_is_allowed_during_a_purge_ms', help = 'editor_help_delay_before_respawn_is_allowed_during_a_purge_ms', type = 'number', min = 0, page = 'players.death', section = 'death' },
        { name = 'AutoRespawnAfterReconnect', label = 'editor_label_automatic_respawn_on_reconnection', type = 'boolean', page = 'players.death', section = 'death' },
        { name = 'MemoryLossMinutes', label = 'editor_label_minutes_of_memory_lost', type = 'number', min = 0, default = 30, page = 'players.death', help = 'editor_help_after_a_death_the_player_must_forget_what_happened', section = 'death' },
        { name = 'RemoveWeaponsAfterRPDeath', label = 'editor_label_remove_weapons_after_an_rp_death', type = 'boolean', page = 'players.death', help = 'editor_help_if_enabled_the_player_loses_their_weapons_after_an_rp', section = 'death', serverOnly = true },
        { name = 'DontRemoveWeaponsGroupsWithLicense', label = 'editor_label_weapon_groups_kept_with_a_permit', type = 'string', isArray = true, page = 'players.death', help = 'editor_help_weapon_groups_the_player_keeps_if_they_have_a_weapon', section = 'death', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
        {
            name = 'RestockItems',
            label = 'editor_label_restockable_items',
            type = 'group',
            isArray = true,
            section = 'editor_section_restocking',
            fields = {
                { name = 'value', label = 'editor_label_item', type = 'string' },
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
            },
        },
    },
    migrate = function(cfg)
        local bills = cfg.Bills or {}
        local weaponsGroups = {}

        for weaponGroup in pairs(cfg.DontRemoveWeaponsGroupsWithLicense or {}) do
            weaponsGroups[#weaponsGroups + 1] = weaponGroup
        end

        table.sort(weaponsGroups)

        local restockItems = {}

        for i = 1, #(cfg.RestockItems or {}) do
            local restockItem = cfg.RestockItems[i]
            restockItems[i] = { value = restockItem.value, label = restockItem.label }
        end

        return {
            Bills = { small_heal = bills.small_heal, big_heal = bills.big_heal, revive = bills.revive },
            WeaponLicensePrice = cfg.WeaponLicensePrice,
            ReviveReward = cfg.ReviveReward,
            TimeOfAnimation = cfg.TimeOfAnimation,
            ScreenEffectAfterRevive = cfg.ScreenEffectAfterRevive,
            ScreenEffectAfterReviveDuration = cfg.ScreenEffectAfterReviveDuration,
            InjuredWalkStyleAfterReviveDuration = cfg.InjuredWalkStyleAfterReviveDuration,
            WeaponDisabledAfterReviveDuration = cfg.WeaponDisabledAfterReviveDuration,
            JumpingDisabledAfterReviveDuration = cfg.JumpingDisabledAfterReviveDuration,
            SprintingDisabledAfterReviveDuration = cfg.SprintingDisabledAfterReviveDuration,
            RespawnDelay = cfg.RespawnDelay,
            AllowRespawn = cfg.AllowRespawn,
            PurgeAllowRespawn = cfg.PurgeAllowRespawn,
            AutoRespawnAfterReconnect = cfg.AutoRespawnAfterReconnect,
            MemoryLossMinutes = cfg.MemoryLossMinutes or 30,
            RemoveWeaponsAfterRPDeath = cfg.RemoveWeaponsAfterRPDeath,
            DontRemoveWeaponsGroupsWithLicense = weaponsGroups,
            LockerMaxWeight = cfg.LockerMaxWeight or 300,
            LockerSlots = cfg.LockerSlots or 60,
            RestockItems = restockItems,
            PermanentDamageRatio = cfg.PermanentDamageRatio,
        }
    end,
}