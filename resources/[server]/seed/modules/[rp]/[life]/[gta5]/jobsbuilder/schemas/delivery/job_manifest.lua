--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'delivery'
:Label(i18n('delivery'))
:Description 'Métier de livraison'
:Set('LockersPermissionsGroup', 'COMPANY')
:AddonField { type = 'zone', name = 'BuyMenu', label = 'editor_label_purchase_menu', helpPrompt = { textLabel = 'access_delivery_shop' } }
:Set('Errors', {
    [0x0] = "generic_error",
    [0x1] = "error_no_space",
    [0x2] = "error_no_society_account",
    [0x3] = "error_no_society_money",
})
:Set('VisitCard', { name = 'visit-card', label = i18n('business_card'), icon = 'visit-card', description = "Une carte de visite. Pour faire bonne impression, ou laisser un numéro qu'on ne rappellera jamais." })
:Settings {
    icon = 'local_shipping',
    description = 'editor_description_business_card_price_and_phone_order_rules',
    page = 'jobs.delivery',
    fields = {
        { name = 'VisitCardPrice', label = 'editor_label_business_card_price', type = 'number', min = 0, section = 'business_card' },
        { name = 'FeeBase', label = 'editor_label_delivery_fee_fixed_part', type = 'number', min = 0, section = 'editor_section_commands', serverOnly = true },
        { name = 'FeePerKm', label = 'editor_label_delivery_fee_per_km_as_the_crow_flies', help = 'editor_help_delivery_fee_per_km_as_the_crow_flies', type = 'number', min = 0, section = 'editor_section_commands', serverOnly = true },
        { name = 'MaxLines', label = 'editor_label_parcels_per_order', type = 'number', min = 1, max = 20, section = 'editor_section_commands', serverOnly = true },
        { name = 'MaxQuantity', label = 'editor_label_maximum_quantity_per_parcel', type = 'number', min = 1, section = 'editor_section_commands', serverOnly = true },
        { name = 'MaxWeight', label = 'editor_label_maximum_weight_per_order_kg', help = 'editor_help_maximum_weight_per_order_kg', type = 'number', min = 1, section = 'editor_section_commands', serverOnly = true },
        { name = 'MaxActiveOrders', label = 'editor_label_active_orders_per_customer', type = 'number', min = 1, section = 'editor_section_commands', serverOnly = true },
        { name = 'MaxAssignedOrders', label = 'editor_label_orders_in_charge_per_agent', help = 'editor_help_orders_in_charge_per_agent', type = 'number', min = 1, section = 'editor_section_commands', serverOnly = true },
        { name = 'OrderTimeoutMinutes', label = 'editor_label_wait_for_a_delivery_driver_before_refund_min', help = 'editor_help_wait_for_a_delivery_driver_before_refund_min', type = 'number', min = 1, section = 'editor_section_delays', serverOnly = true },
        { name = 'CargoFloorHeight', label = 'editor_label_truck_floor_height_m', type = 'number', min = 0, section = 'delivery', serverOnly = false },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        return {
            VisitCardPrice = (cfg.VisitCard or {}).price,
        }
    end,
}
