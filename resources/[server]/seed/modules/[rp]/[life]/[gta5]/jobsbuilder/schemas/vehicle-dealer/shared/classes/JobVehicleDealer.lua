--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local govTerritories = Modules.Get('gov-territories')
local vehicleMod = Modules.Get('vehicle')

local function getCategoryOptions()
    local options = {}

    for categoryName, data in pairs(vehicleMod.VehicleCategories) do
        options[#options + 1] = { label = data.label, value = categoryName }
    end

    return options
end

local function getTerritoryOptions()
    local options = {}

    for i = 1, #govTerritories.GovTerritoryList do
        options[i] = { label = govTerritories.GovTerritoryLabels[i], value = govTerritories.GovTerritoryList[i] }
    end

    return options
end

local JobVehicleDealer = Class.Define('JobVehicleDealer', { extends = m.WorldJob, manual = true })

function JobVehicleDealer.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "categories",
            label = "editor_label_vehicle_categories",
            type = "string",
            isArray = true,
            options = getCategoryOptions(),
            section = "editor_section_catalog",
        },
        {
            name = "publicCatalog",
            label = "editor_label_public_catalog",
            type = "vector3",
            optional = true,
            section = "editor_section_catalog",
        },
        {
            name = "salePoints",
            label = "editor_label_dealership_sale_points",
            help = "editor_help_dealership_sale_points",
            type = "vector3",
            isArray = true,
            optional = true,
            section = "editor_section_sales",
        },
        {
            name = "vehicleExits",
            label = "editor_label_vehicle_exit_points",
            help = "editor_help_dealership_vehicle_exits",
            type = "vector4",
            isArray = true,
            minItems = 1,
            section = "editor_section_sales",
        },
        {
            name = "vehiclePreview",
            label = "editor_label_display_vehicle",
            type = "vector4",
            optional = true,
            section = "editor_section_display",
        },
        {
            name = "turntables",
            label = "editor_label_dealership_turntables",
            help = "editor_help_dealership_turntables",
            type = "group",
            isArray = true,
            optional = true,
            fields = {
                { name = "coords", label = "editor_label_position", type = "vector4" },
                { name = "model", label = "vehicle_model", type = "vehicleModel", optional = true },
            },
            section = "editor_section_display",
        },
        {
            name = "territory",
            label = "territory",
            type = "number",
            options = getTerritoryOptions(),
            section = "editor_section_jurisdiction",
        },
    })
end

function JobVehicleDealer.GetEditorProperties()
    return {
        label = i18n('node_type_vehicle_dealer_label'),
        icon = 'directions_car',
        description = i18n('node_type_vehicle_dealer_description')
    }
end

m.JobVehicleDealer = JobVehicleDealer
worldEditorMod.RegisterNodeType('vehicle-dealer', JobVehicleDealer)
