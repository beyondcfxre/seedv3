--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'taxation'
:Label(i18n('jobsbuilder_schema_taxation'))
:Description 'Métier d\'agent des impôts'
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'taxation_not_enough_money',
    [0x3] = 'taxation_already_paid',
    [0x4] = 'taxation_no_society_account'
})
:Settings {
    icon = 'account_balance',
    description = 'editor_description_tax_amount_share_of_fines_and_alert_thresholds',
    page = 'economy.taxes',
    fields = {
        { name = 'TaxAmount', label = 'editor_label_tax_amount', type = 'number', min = 0, section = 'taxes' },
        { name = 'TaxInterval', label = 'editor_label_interval_between_two_payments_ms', type = 'number', min = 0, section = 'taxes', serverOnly = true },
        { name = 'FineTakePercentage', label = 'editor_label_company_share_of_fines_1_100_pct', type = 'number', min = 0, help = 'editor_help_share_of_fines_passed_on_to_the_company_between_0_and_1', section = 'fines', serverOnly = true },
        { name = 'MinTransactionAlertAmount', label = 'editor_label_minimum_amount_of_a_reported_transaction', type = 'number', min = 0, help = 'editor_help_transactions_above_this_amount_are_reported', section = 'alerts', serverOnly = true },
        { name = 'MinDepositAlertAmount', label = 'editor_label_minimum_amount_of_a_reported_deposit', type = 'number', min = 0, help = 'editor_help_deposits_above_this_amount_are_reported', section = 'alerts', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        return {
            TaxAmount = cfg.TaxAmount,
            TaxInterval = cfg.TaxInterval,
            FineTakePercentage = cfg.FineTakePercentage,
            MinTransactionAlertAmount = cfg.MinTransactionAlertAmount,
            MinDepositAlertAmount = cfg.MinDepositAlertAmount,
        }
    end,
}