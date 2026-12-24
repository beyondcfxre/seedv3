--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local JobRestaurant = Class.Define('JobRestaurant', { extends = m.WorldJob, manual = true })

function JobRestaurant.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "preset",
            label = "editor_label_recipe_preset",
            type = "restaurantPreset",
            section = "recipes",
        },
        {
            name = "centerCoords",
            label = "editor_label_mapping_center",
            type = "vector3",
            section = "editor_section_mapping",
        },
        {
            name = "steakZone",
            label = "editor_label_steak_cooking_zone",
            type = "vector4",
            section = "editor_section_kitchen",
        },
        {
            name = "fryerZone",
            label = "editor_label_fryer_zone",
            type = "vector4",
            section = "editor_section_kitchen",
        },
        {
            name = "fridge",
            label = "layouts.words.fridge",
            type = "vector3",
            section = "editor_section_kitchen",
        },
        {
            name = "burgerCoords",
            label = "editor_label_burger_assembly",
            type = "vector3",
            section = "editor_section_kitchen",
        },
        {
            name = "drinkMachineCoords",
            label = "editor_label_drink_machine",
            type = "vector4",
            section = "editor_section_service",
        },
        {
            name = "cupCoords",
            label = "editor_label_cup_positions",
            type = "vector3",
            isArray = true,
            section = "editor_section_service",
        },
        {
            name = "trayZone",
            label = "editor_label_tray_zone",
            type = "vector3",
            section = "editor_section_service",
        },
        {
            name = "trayDropCoords",
            label = "editor_label_tray_drop",
            type = "vector3",
            section = "editor_section_service",
        },
        {
            name = "trashCoords",
            label = "trash_can",
            type = "vector4",
            section = "editor_section_service",
        },
        {
            name = "offlineShop",
            label = "editor_label_offline_shop",
            type = "node",
            nodeType = "objects",
            section = "editor_section_customers",
        },
    })
end

function JobRestaurant.GetEditorProperties()
    return {
        label = i18n('node_type_restaurant_label'),
        icon = 'restaurant',
        description = i18n('node_type_restaurant_description')
    }
end

m.JobRestaurant = JobRestaurant
worldEditorMod.RegisterNodeType('restaurant', JobRestaurant)
