--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('properties-gta5')

local worldEditorMod = Modules.Get('world-editor')

local CFG = m:CFG()

local propertyTypeOptions = {}
for name, value in pairs(m.PropertyType) do
    propertyTypeOptions[#propertyTypeOptions + 1] = { label = m.PropertyTypeLabels[value] or name, value = value }
end

local PublicPropertyInterior = Class.Define('PublicPropertyInterior', {
    extends = worldEditorMod.WorldNode,
    manual = true,
    metatable = IS_SERVER and {
        __index = function(self, key)
            return m.PublicPropertyInterior.Index(self, key)
        end
    } or nil
})

function PublicPropertyInterior.GetEditorFields()
    return {
        { name = 'interiorId', label = 'identifier', help = 'editor_help_legacy_identifier_do_not_change_it_on_an_interior', type = 'string' },
        { name = 'label', label = 'layouts.words.name', type = 'string' },
        { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
        { name = 'rentPrice', label = 'editor_label_rent_price_per_day', help = 'editor_help_rent_price_per_day', type = 'number', optional = true, min = 0 },
        { name = 'linkedToInterior', label = 'editor_label_native_interior_mlo', type = 'boolean', optional = true },
        { name = 'useCustomBounds', label = 'editor_label_custom_bounds', type = 'boolean', optional = true },
        { name = 'dimensionsMin', label = 'editor_label_bounds_min', type = 'vector3', optional = true, relative = true },
        { name = 'dimensionsMax', label = 'editor_label_bounds_max', type = 'vector3', optional = true, relative = true },
        { name = 'eligibleTypes', label = 'editor_label_eligible_property_types', type = 'number', isArray = true, optional = true, options = propertyTypeOptions },
        { name = 'maxPlants', label = 'editor_label_max_plants', type = 'number', optional = true, min = 0 },
        { name = 'canBeAttacked', label = 'editor_label_attackable', type = 'boolean', optional = true },
        { name = 'shell', label = 'editor_label_shell', type = 'boolean', optional = true },

        { name = 'doorCoords', label = 'editor_label_zone_door', type = 'vector4', optional = true },
        { name = 'stashCoords', label = 'editor_label_zone_chest', type = 'vector3', optional = true },
        { name = 'clothesCoords', label = 'editor_label_zone_locker_room', type = 'vector3', optional = true },
        { name = 'manageCoords', label = 'editor_label_zone_management', type = 'vector3', optional = true },

        { name = 'previewCoords', label = 'editor_label_preview_position', type = 'vector4', optional = true },
        { name = 'previewRot', label = 'editor_label_preview_rotation', type = 'vector3', optional = true, relative = true },
        { name = 'tvCoords', label = 'editor_label_tv_position', type = 'vector3', optional = true },
        { name = 'searchSpots', label = 'editor_label_burglary_searches', help = 'editor_help_slots_to_search_during_a_burglary', type = 'vector4', isArray = true, optional = true, previewModel = 'prop_tool_box_04' },
        { name = 'stashCapacity', label = 'editor_label_public_chest_capacity', type = 'number', optional = true, min = 0 },
        { name = 'stashSlots', label = 'editor_label_chest_slots', type = 'number', optional = true, min = 0 },
        { name = 'privateStashSlots', label = 'editor_label_private_chest_slots', type = 'number', optional = true, min = 0 },
        { name = 'illegalSlots', label = 'editor_label_illegal_slots', help = 'editor_help_illegal_slots_of_the_interior', type = 'number', optional = true, min = 0 },
        { name = 'loader', label = 'editor_label_loader_scripted_mlo_loader', type = 'string', optional = true },
        { name = 'ipls', label = 'editor_label_ipls', type = 'string', isArray = true, optional = true },
        { name = 'maxVehicles', label = 'editor_label_max_vehicles_garage', type = 'number', optional = true, min = 0 },
        { name = 'allowedVehicleTypes', label = 'editor_label_garage_allowed_types', help = 'editor_help_vehicle_types_allowed_in_the_garage', type = 'number', isArray = true, optional = true },
        { name = 'allowedVehicleModels', label = 'editor_label_garage_allowed_models', help = 'editor_help_vehicle_models_allowed_in_the_garage_model_hash', type = 'number', isArray = true, optional = true },

        {
            name = 'objects',
            label = 'editor_label_objects_scenery_shell',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'model', label = 'model', type = 'string' },
                {
                    name = 'coords',
                    label = 'editor_label_position',
                    type = 'vector3',
                    placement = { type = 'object', modelField = 'model', rotationField = 'rot', noOffsetField = 'noOffset' },
                },
                { name = 'rot', label = 'rotation', type = 'vector3', optional = true, relative = true },
                { name = 'lodDist', label = 'editor_label_lod_distance', type = 'number', optional = true },
                { name = 'shell', label = 'editor_label_is_the_shell', type = 'boolean', optional = true },
                { name = 'noOffset', label = 'editor_label_no_offset', type = 'boolean', optional = true },
            },
        },
        {
            name = 'floors',
            label = 'editor_label_floors_garage',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'name', label = 'layouts.words.name', type = 'string' },
                { name = 'coords', label = 'editor_label_interior_position', type = 'vector4' },
                { name = 'fromOutCoords', label = 'editor_label_entrance_from_outside', type = 'vector4', optional = true },
                { name = 'doorCoords', label = 'editor_label_door_position', type = 'vector4', optional = true },
                { name = 'toOutCoords', label = 'editor_label_exit_to_the_outside', type = 'vector4', optional = true },
                { name = 'exitZoneRadius', label = 'editor_label_exit_zone_radius_m', type = 'number', optional = true, min = 0 },
                { name = 'subInstance', label = 'editor_label_sub_instance', type = 'boolean', optional = true },
                { name = 'loader', label = 'editor_label_loader', type = 'string', optional = true },
            },
        },
    }
end

function PublicPropertyInterior.GetEditorProperties()
    return {
        label = i18n('node_type_property_interiors_label'),
        icon = 'meeting_room',
        description = i18n('node_type_property_interiors_description')
    }
end

m.PublicPropertyInterior = PublicPropertyInterior
worldEditorMod.RegisterNodeType('property-interiors', PublicPropertyInterior)
