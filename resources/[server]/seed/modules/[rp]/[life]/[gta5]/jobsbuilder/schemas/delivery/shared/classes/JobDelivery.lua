--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobDelivery = Class.Define('JobDelivery', { extends = m.WorldJob, manual = true })

JobDelivery.DEFAULT_REWARD_PERCENT = 20

function JobDelivery.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "buyZone",
            label = "editor_label_counter_business_cards",
            type = "vector3",
            optional = true,
            section = "business_card",
        },
        {
            name = "stockPoints",
            label = "editor_label_parcel_slots_warehouse",
            help = "editor_help_a_parcel_is_placed_on_each_slot_during_a_mission_the",
            type = "vector3",
            isArray = true,
            section = "delivery",
        },
        {
            name = "rewardPercent",
            label = "editor_label_delivery_driver_share_pct",
            help = "editor_help_share_of_the_order_total_paid_to_the_delivery_driver_by",
            type = "number",
            min = 0,
            max = 100,
            optional = true,
            default = JobDelivery.DEFAULT_REWARD_PERCENT,
            section = "delivery",
        },
    })
end

function JobDelivery.GetEditorProperties()
    return {
        label = i18n('node_type_delivery_label'),
        icon = 'shop',
        description = i18n('node_type_delivery_description')
    }
end

m.JobDelivery = JobDelivery
worldEditorMod.RegisterNodeType('delivery', JobDelivery)
