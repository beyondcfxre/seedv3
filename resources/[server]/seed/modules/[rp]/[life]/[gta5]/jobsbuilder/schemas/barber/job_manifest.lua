--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'barber'
:Label(i18n('barber_shop'))
:Description 'Métier de coiffeur'
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_money_for_operation'
})
:Settings {
    icon = 'content_cut',
    description = 'editor_description_collection_of_hairdressing_services',
    page = 'appearance.barbers',
    fields = {
        { name = 'UseAutomaticPaymentSystem', label = 'editor_label_automatic_payment', type = 'boolean', help = 'editor_help_if_enabled_the_customer_pays_automatically_at_the_end', section = 'editor_section_salons_run_by_players' },
        { name = 'BasketSocietyPercentage', label = 'editor_label_company_share_of_a_service_pct', type = 'number', min = 0, max = 100, help = 'editor_help_share_of_each_service_passed_on_to_the_company_20_20_pct', section = 'editor_section_salons_run_by_players', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        return {
            UseAutomaticPaymentSystem = cfg.UseAutomaticPaymentSystem,
            BasketSocietyPercentage = cfg.BasketSocietyPercentage,
        }
    end,
}