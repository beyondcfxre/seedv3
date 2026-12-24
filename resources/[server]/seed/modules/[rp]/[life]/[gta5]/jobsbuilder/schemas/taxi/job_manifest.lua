--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'taxi'
:Label(i18n('taxi'))
:Description 'Métier de taxi'
:Set('LockersPermissionsGroup', 'COMPANY')
:Settings {
    icon = 'local_taxi',
    description = 'editor_description_rewards_and_destinations_of_customer_rides',
    page = 'jobs.taxi',
    fields = {
        {
            name = 'Reward',
            label = 'editor_label_ride_reward',
            type = 'group',
            section = 'editor_section_rides',
            serverOnly = true,
            fields = {
                { name = 'Min', label = 'editor_label_minimum', type = 'number', min = 0 },
                { name = 'Max', label = 'editor_label_maximum', type = 'number', min = 0 },
            },
        },
        { name = 'CustomerDestinations', label = 'editor_label_customer_destinations', type = 'vector3', isArray = true, section = 'editor_section_rides' },
        { name = 'NpcGetInTimeout', label = 'editor_label_wait_before_the_customer_gives_up_ms', help = 'editor_help_wait_before_the_customer_gives_up_ms', type = 'number', min = 0, section = 'editor_section_customers', serverOnly = false },
        {
            name = 'CustomerSearch',
            label = 'editor_label_customer_search',
            type = 'group',
            help = 'editor_help_customer_search_delay_before_finding_one_distances_and',
            section = 'editor_section_customers',
            serverOnly = true,
            fields = {
                { name = 'DelayMin', label = 'editor_label_minimum_delay_ms', type = 'number', min = 0 },
                { name = 'DelayMax', label = 'editor_label_maximum_delay_ms', type = 'number', min = 0 },
                { name = 'MinDistanceFromDriver', label = 'editor_label_minimum_driver_distance', type = 'number', min = 0 },
                { name = 'MinRideDistance', label = 'editor_label_minimum_ride_length', type = 'number', min = 0 },
                { name = 'SpawnClearRadius', label = 'editor_label_clear_radius_at_spawn', type = 'number', min = 0 },
                { name = 'PickupTimeout', label = 'editor_label_pickup_expiration_ms', type = 'number', min = 0 },
                { name = 'PickupRadius', label = 'editor_label_pickup_radius', type = 'number', min = 0 },
            },
        },
        { name = 'CustomerModels', label = 'editor_label_customer_models', type = 'pedModel', isArray = true, section = 'editor_section_customers', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local reward = cfg.Reward or {}
        local search = cfg.CustomerSearch or {}

        local adminMod = Modules.Get('admin')
        local customerModels = {}

        for i = 1, #(cfg.CustomerModels or {}) do
            local model = cfg.CustomerModels[i]
            customerModels[i] = (adminMod and adminMod.GetPedNameFromHash and adminMod.GetPedNameFromHash(model)) or model
        end

        return {
            Reward = { Min = reward.Min, Max = reward.Max },
            CustomerDestinations = cfg.CustomerDestinations,
            NpcGetInTimeout = cfg.NpcGetInTimeout,
            CustomerSearch = {
                DelayMin = search.DelayMin,
                DelayMax = search.DelayMax,
                MinDistanceFromDriver = search.MinDistanceFromDriver,
                MinRideDistance = search.MinRideDistance,
                SpawnClearRadius = search.SpawnClearRadius,
                PickupTimeout = search.PickupTimeout,
                PickupRadius = search.PickupRadius,
            },
            CustomerModels = customerModels,
        }
    end,
}