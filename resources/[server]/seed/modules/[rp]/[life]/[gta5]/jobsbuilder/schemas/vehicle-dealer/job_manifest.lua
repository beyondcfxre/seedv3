--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local govTerritories = Modules.Get('gov-territories')

m.Schema 'vehicle-dealer'
:Label(i18n('jobsbuilder_schema_vehicle_dealer'))
:Description 'Métier de concessionnaire'
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('managementMenuOptions', { vehicleSales = true })
:AddonField { type = 'zone', name = 'DealerMenu', label = 'editor_label_dealership_menu', helpPrompt = { textLabel = 'access_veh_dealer_menu' } }
:AddonField { type = 'coords', name = 'PublicCatalog', label = 'editor_label_public_catalog' }
:AddonField { type = 'entity_spawn', name = 'VehiclePreview', label = 'editor_label_display_vehicle' }
:AddonField { type = 'entity_spawn', name = 'VehicleSpawn', label = 'editor_label_vehicle_spawn_2' }
:AddonField {
    type = 'text_input',
    name = 'Categories',
    label = 'editor_label_vehicle_categories',
    default = 'planes',
    infoDesc = 'Les ID des catégories de véhicules à utiliser pour ce job. Séparées par des virgules.',
    maxLength = 200
}
:AddonField {
    type = 'list',
    name = 'Territory',
    label = 'territory',
    list = govTerritories.GovTerritoryLabels,
    listValues = govTerritories.GovTerritoryList
}