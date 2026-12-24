--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local VEHICLE_MODEL_NAMES <const> = {
    [ujoaat(`flatbed`)] = 'flatbed',
    [ujoaat(`onx_tftowson`)] = 'onx_tftowson',
    [ujoaat(`onx_tftowson2`)] = 'onx_tftowson2',
    [ujoaat(`omnis`)] = 'omnis'
}

local function vehicleModelName(model)
    if type(model) == 'string' then
        return model
    end

    return VEHICLE_MODEL_NAMES[ujoaat(model)]
end

m.Schema 'mechanic'
:Label(i18n('jobsbuilder_schema_mechanic'))
:Description 'Métier de mécanicien'
:Set('LockersPermissionsGroup', 'COMPANY')
:AddonField { type = 'zone', name = 'CustomMenu', label = 'editor_label_customization_menu_1', helpPrompt = { textLabel = 'customize_veh', control = rageE.Controls.INPUT_THROW_GRENADE } }
:AddonField { type = 'zone', name = 'CustomMenu2', label = 'editor_label_customization_menu_2', helpPrompt = { textLabel = 'customize_veh', control = rageE.Controls.INPUT_THROW_GRENADE } }
:AddonField { type = 'zone', name = 'CustomMenu3', label = 'editor_label_customization_menu_3', helpPrompt = { textLabel = 'customize_veh', control = rageE.Controls.INPUT_THROW_GRENADE } }
:AddonField { type = 'zone', name = 'CustomMenu4', label = 'editor_label_customization_menu_4', helpPrompt = { textLabel = 'customize_veh', control = rageE.Controls.INPUT_THROW_GRENADE } }
:Set('Errors', {
    [0x1] = "generic_error"
})
:Set('RepairKitWeight', 3)
:Set('PlatesNames', { i18n('plate_name_1'), i18n('plate_name_2'), i18n('plate_name_3'), i18n('plate_name_4'), i18n('plate_name_5'), i18n('plate_name_6') })
:Set('HornNames', {
    "Truck Horn",
    "Cop Horn",
    "Clown Horn",
    "Musical Horn 1",
    "Musical Horn 2",
    "Musical Horn 3",
    "Musical Horn 4",
    "Musical Horn 5",
    "Sad Trombone",
    "Classical Horn 1",
    "Classical Horn 2",
    "Classical Horn 3",
    "Classical Horn 4",
    "Classical Horn 5",
    "Classical Horn 6",
    "Classical Horn 7",
    "Scale - Do",
    "Scale - Re",
    "Scale - Mi",
    "Scale - Fa",
    "Scale - Sol",
    "Scale - La",
    "Scale - Ti",
    "Scale - Do",
    "Jazz Horn 1",
    "Jazz Horn 2",
    "Jazz Horn 3",
    "Jazz Horn Loop",
    "Star Spangled Banner 1",
    "Star Spangled Banner 2",
    "Star Spangled Banner 3",
    "Star Spangled Banner 4",
    "Classical Horn 8 Loop",
    "Classical Horn 9 Loop",
    "Classical Horn 10 Loop",
    "Classical Horn 8",
    "Classical Horn 9",
    "Classical Horn 10",
    "Funeral Loop",
    "Funeral",
    "Spooky Loop",
    "Spooky",
    "San Andreas Loop",
    "San Andreas",
    "Liberty City Loop",
    "Liberty City",
    "Festive 1 Loop",
    "Festive 1",
    "Festive 2 Loop",
    "Festive 2",
    "Festive 3 Loop",
    "Festive 3"
})
:Settings {
    icon = 'car_repair',
    description = 'editor_description_repair_rates_and_durations_customization_catalog_and',
    page = 'jobs.mechanic.repairs',
    fields = {
        { name = 'CleaningDuration', label = 'editor_label_cleaning_duration_ms_2', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairEngineDuration', label = 'editor_label_engine_repair_duration_ms', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairAppearanceDuration', label = 'editor_label_bodywork_repair_duration_ms', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairTiresDuration', label = 'editor_label_tire_repair_duration_ms', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'ServiceDuration', label = 'editor_label_service_duration_ms', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairDuration', label = 'editor_label_repair_kit_duration_ms', help = 'editor_help_repair_kit_duration_ms', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairMinDistance', label = 'editor_label_maximum_repair_distance_m', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairEnginePrice', label = 'editor_label_engine_repair_price', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairAppearancePrice', label = 'editor_label_bodywork_repair_price', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'RepairTiresPrice', label = 'editor_label_tire_repair_price', type = 'number', min = 0, section = 'editor_section_repair' },
        { name = 'ServicePrice', label = 'editor_label_service_price', type = 'number', min = 0, section = 'editor_section_repair' },
        {
            name = 'BasicPrices',
            label = 'editor_label_base_option_prices',
            type = 'group',
            page = 'jobs.mechanic.custom',
            section = 'layouts.words.customization',
            fields = {
                { name = 'plateIndex', label = 'editor_label_plate_style', type = 'number', min = 0 },
                { name = 'plate', label = 'editor_label_plate_text', type = 'number', min = 0 },
                { name = 'customColor1', label = 'editor_label_custom_color_1', type = 'number', min = 0 },
                { name = 'customColor2', label = 'editor_label_custom_color_2', type = 'number', min = 0 },
                { name = 'modLivery', label = 'editor_label_livery', type = 'number', min = 0 },
                { name = 'tyreSmokeColor', label = 'editor_label_tire_smoke', type = 'number', min = 0 },
            },
        },
        { name = 'BiometricLockPrice', label = 'editor_label_biometric_lock_price', type = 'number', min = 0, page = 'jobs.mechanic.custom', section = 'layouts.words.customization' },
        { name = 'NeonsRemovalPrice', label = 'editor_label_neon_removal_price', type = 'number', min = 0, page = 'jobs.mechanic.custom', section = 'layouts.words.customization' },
        { name = 'ExtraPrice', label = 'editor_label_price_of_an_extra', type = 'number', min = 0, page = 'jobs.mechanic.custom', section = 'layouts.words.customization' },
        { name = 'EnableCustomPlateText', label = 'editor_label_custom_plate_text_allowed', type = 'boolean', page = 'jobs.mechanic.custom', section = 'layouts.words.customization' },
        {
            name = 'Colors',
            label = 'editor_label_body_colors',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'editor_section_colors',
            fields = {
                { name = 'category', label = 'category', type = 'string' },
                { name = 'index', label = 'editor_label_gta_index', type = 'number', min = 0 },
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        {
            name = 'Neons',
            label = 'editor_label_neon_colors',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'editor_section_colors',
            fields = {
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'r', label = 'layouts.words.red', type = 'number', min = 0, max = 255 },
                { name = 'g', label = 'layouts.words.green', type = 'number', min = 0, max = 255 },
                { name = 'b', label = 'layouts.words.blue', type = 'number', min = 0, max = 255 },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        {
            name = 'XenonColors',
            label = 'editor_label_xenon_colors_in_gta_index_order',
            help = 'editor_help_xenon_colors_in_gta_index_order',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'editor_section_colors',
            fields = {
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        {
            name = 'WindowTints',
            label = 'editor_label_window_tints_in_gta_index_order',
            help = 'editor_help_window_tints_in_gta_index_order',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'editor_section_colors',
            fields = {
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        {
            name = 'Wheels',
            label = 'editor_label_wheel_types',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'layouts.words.modifications',
            fields = {
                { name = 'wheelType', label = 'editor_label_gta_type', type = 'number', min = 0 },
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'pricePercentage', label = 'editor_label_price_pct_of_the_vehicle_value', type = 'number', min = 0 },
            },
        },
        {
            name = 'ModsPricePercentages',
            label = 'editor_label_mod_prices_per_level',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'layouts.words.modifications',
            fields = {
                { name = 'modType', label = 'editor_label_gta_mod_type', type = 'number', min = 0 },
                { name = 'percentages', label = 'editor_label_price_per_level_pct_of_the_vehicle_value', type = 'number', isArray = true },
            },
        },
        {
            name = 'ExtraMods',
            label = 'editor_label_fixed_price_mods',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'layouts.words.modifications',
            fields = {
                { name = 'modType', label = 'editor_label_gta_mod_type', type = 'number', min = 0 },
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'pricePercentage', label = 'editor_label_price_pct_of_the_vehicle_value', type = 'number', min = 0 },
                { name = 'doorsToOpen', label = 'editor_label_doors_open_in_the_preview', type = 'number', isArray = true },
            },
        },
        {
            name = 'VehicleModNeedsExtra',
            label = 'editor_label_mods_linked_to_a_vehicle_extra',
            type = 'group',
            isArray = true,
            page = 'jobs.mechanic.custom',
            section = 'layouts.words.modifications',
            fields = {
                { name = 'vehicleModel', label = 'vehicle', type = 'vehicleModel' },
                { name = 'modType', label = 'editor_label_gta_mod_type', type = 'number', min = 0 },
                { name = 'onValue', label = 'editor_label_mod_value_enabling_the_extra', type = 'number' },
                { name = 'toggleExtra', label = 'editor_label_extras_to_toggle', type = 'number', isArray = true },
                { name = 'needRespawnToApply', label = 'editor_label_requires_a_vehicle_respawn', help = 'editor_help_requires_a_vehicle_respawn', type = 'boolean' },
            },
        },
        { name = 'AntiLockpickPricePercentage', label = 'editor_label_percentage_of_the_vehicle_price', type = 'number', min = 0, section = 'anti_lockpicking' },
        {
            name = 'AntiLockpickUpgrades',
            label = 'editor_label_anti_lockpicking_levels',
            type = 'group',
            isArray = true,
            section = 'anti_lockpicking',
            fields = {
                { name = 'label', label = 'editor_label_display_name', type = 'string' },
                { name = 'price', label = 'editor_label_base_price', type = 'number', min = 0 },
            },
        },
        {
            name = 'FlatbedModels',
            label = 'editor_label_tow_trucks',
            type = 'group',
            isArray = true,
            section = 'editor_section_tow_truck',
            fields = {
                { name = 'model', label = 'vehicle', type = 'vehicleModel' },
                { name = 'attachBone', label = 'editor_label_attachment_bone', help = 'editor_help_attachment_bone', type = 'number', min = 0 },
                { name = 'attachOffset', label = 'editor_label_attachment_offset', type = 'vector3' },
                { name = 'allowedDistance', label = 'editor_label_maximum_loading_distance_m', type = 'number', min = 0 },
            },
        },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local colors = {}

        for category, categoryColors in pairs(cfg.Colors or {}) do
            for i = 1, #categoryColors do
                local color = categoryColors[i]
                colors[#colors + 1] = { category = category, index = color.index, label = color.label, price = color.price }
            end
        end

        table.sort(colors, function(a, b)
            if a.category ~= b.category then
                return a.category < b.category
            end

            return a.index < b.index
        end)

        local wheels = {}

        for wheelType, wheel in pairs(cfg.Wheels or {}) do
            wheels[#wheels + 1] = { wheelType = wheelType, label = wheel.label, pricePercentage = wheel.pricePercentage }
        end

        table.sort(wheels, function(a, b)
            return a.wheelType < b.wheelType
        end)

        local modsPricePercentages = {}

        for modType, percentages in pairs(cfg.ModsPricePercentages or {}) do
            modsPricePercentages[#modsPricePercentages + 1] = { modType = modType, percentages = percentages }
        end

        table.sort(modsPricePercentages, function(a, b)
            return a.modType < b.modType
        end)

        local extraMods = {}

        for modType, extraMod in pairs(cfg.ExtraMods or {}) do
            extraMods[#extraMods + 1] = {
                modType = modType,
                label = extraMod.label,
                pricePercentage = extraMod.pricePercentage,
                doorsToOpen = extraMod.doorsToOpen or {},
            }
        end

        table.sort(extraMods, function(a, b)
            return a.modType < b.modType
        end)

        local modsNeedingExtra = {}

        for vehicleModel, modTypes in pairs(cfg.VehicleModNeedsExtra or {}) do
            local modelName = vehicleModelName(vehicleModel)

            if not modelName then
                IO.Warn(('Mechanic settings migration: unknown vehicle model %s in VehicleModNeedsExtra, entry skipped'):format(tostring(vehicleModel)))
            else
                for modType, modCfg in pairs(modTypes) do
                    modsNeedingExtra[#modsNeedingExtra + 1] = {
                        vehicleModel = modelName,
                        modType = modType,
                        onValue = modCfg.onValue,
                        toggleExtra = modCfg.toggleExtra or {},
                        needRespawnToApply = modCfg.needRespawnToApply or false,
                    }
                end
            end
        end

        table.sort(modsNeedingExtra, function(a, b)
            if a.vehicleModel ~= b.vehicleModel then
                return tostring(a.vehicleModel) < tostring(b.vehicleModel)
            end

            return a.modType < b.modType
        end)

        local flatbeds = {}

        for model, flatbed in pairs(cfg.FlatbedModels or {}) do
            local modelName = vehicleModelName(model)

            if not modelName then
                IO.Warn(('Mechanic settings migration: unknown vehicle model %s in FlatbedModels, entry skipped'):format(tostring(model)))
            else
                flatbeds[#flatbeds + 1] = {
                    model = modelName,
                    attachBone = flatbed.attachBone,
                    attachOffset = flatbed.attachOffset,
                    allowedDistance = flatbed.allowedDistance,
                }
            end
        end

        table.sort(flatbeds, function(a, b)
            return tostring(a.model) < tostring(b.model)
        end)

        local basicPrices = cfg.BasicPrices or {}

        return {
            CleaningDuration = cfg.CleaningDuration,
            RepairEngineDuration = cfg.RepairEngineDuration,
            RepairAppearanceDuration = cfg.RepairAppearanceDuration,
            RepairTiresDuration = cfg.RepairTiresDuration,
            RepairDuration = cfg.RepairDuration,
            RepairMinDistance = cfg.RepairMinDistance,
            RepairEnginePrice = cfg.RepairEnginePrice,
            RepairAppearancePrice = cfg.RepairAppearancePrice,
            RepairTiresPrice = cfg.RepairTiresPrice,
            BasicPrices = {
                plateIndex = basicPrices.plateIndex,
                plate = basicPrices.plate,
                customColor1 = basicPrices.customColor1,
                customColor2 = basicPrices.customColor2,
                modLivery = basicPrices.modLivery,
                tyreSmokeColor = basicPrices.tyreSmokeColor,
            },
            BiometricLockPrice = cfg.BiometricLockPrice,
            NeonsRemovalPrice = cfg.NeonsRemovalPrice,
            ExtraPrice = cfg.ExtraPrice,
            EnableCustomPlateText = cfg.EnableCustomPlateText,
            Colors = colors,
            Neons = cfg.Neons,
            XenonColors = cfg.XenonColors,
            WindowTints = cfg.WindowTints,
            Wheels = wheels,
            ModsPricePercentages = modsPricePercentages,
            ExtraMods = extraMods,
            VehicleModNeedsExtra = modsNeedingExtra,
            AntiLockpickPricePercentage = cfg.AntiLockpickPricePercentage,
            AntiLockpickUpgrades = cfg.AntiLockpickUpgrades or {},
            FlatbedModels = flatbeds,
        }
    end,
}