--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local CFG = m:CFG()
m.Schema 'firefighter'
:Label(i18n('firefighters'))
:Description 'Métier de pompier'
:AddonField {
    type = 'list',
    name = 'EmployeeBillDistributionPercentage',
    label = 'editor_label_employee_share_on_invoices',
    list = CFG.EmployeeDistributionPercentageList,
    listValues = CFG.EmployeeDistributionPercentageListValues
}
:Set('managementMenuOptions', { wash = false })
:Set('LockersPermissionsGroup', 'FIREFIGHTER')
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'error_material_amount',
    [0x3] = 'error_no_players_nearby',
    [0x4] = 'error_no_money',
    [0x5] = 'entity_already_taken',
    [0x6] = 'entity_already_present',
    [0x7] = 'need_to_be_in_duty',
    [0x11] = 'ambulance_bandage_needs_doctor'
})
:Set('RestockItems', {
    { value = 'water_cannon' },
    { value = 'weapon_fireextinguisher' },
    { value = 'scba' },
    { value = 'police_ram' }
})
:Settings {
    icon = 'local_fire_department',
    description = 'editor_description_intervention_rates_treatment_animation_and_fire_station',
    page = 'jobs.firefighters',
    fields = {
        {
            name = 'Bills',
            label = 'editor_label_service_rates',
            type = 'group',
            section = 'editor_section_fire_station',
            fields = {
                { name = 'small_heal', label = 'editor_label_minor_treatments', type = 'number', min = 0 },
                { name = 'big_heal', label = 'editor_label_major_treatments', type = 'number', min = 0 },
            },
        },
        { name = 'TimeOfAnimation', label = 'editor_label_treatment_animation_duration_ms', type = 'number', min = 0, section = 'editor_section_fire_station' },
        {
            name = 'Alarm',
            label = 'editor_label_fire_station_alarm',
            type = 'group',
            section = 'editor_section_fire_station',
            fields = {
                { name = 'duration', label = 'editor_label_alarm_duration_ms', type = 'number', min = 0 },
            },
        },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local bills = cfg.Bills or {}
        local alarm = cfg.Alarm or {}

        return {
            Bills = { small_heal = bills.small_heal, big_heal = bills.big_heal },
            TimeOfAnimation = cfg.TimeOfAnimation,
            Alarm = { duration = alarm.duration },
            LockerMaxWeight = cfg.LockerMaxWeight or 300,
            LockerSlots = cfg.LockerSlots or 60,
        }
    end,
}