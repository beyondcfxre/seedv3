--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local adminMod = Modules.Get('admin')

local CUSTOM_MODEL_NAMES <const> = {
    [`bzzz_police_prop_radar_c`] = 'bzzz_police_prop_radar_c'
}

local function objectModelName(model)
    if type(model) == 'string' then
        return model
    end

    return CUSTOM_MODEL_NAMES[model] or adminMod.GetObjectNameFromHash(model)
end

local AMMOS_CASING <const> = {
    ['AMMO_PISTOL'] = `w_pi_singleshoth4_shell`,
    ['AMMO_SMG'] = `w_pi_singleshoth4_shell`,
    ['AMMO_SHOTGUN'] = `prop_sgun_casing`,
    ['AMMO_RIFLE'] = `w_pi_singleshot_shell`,
    ['AMMO_MG'] = `w_pi_singleshot_shell`,
    ['AMMO_SNIPER'] = `w_pi_singleshot_shell`,
}

local CASING_MODE_OPTIONS <const> = {
    { label = 'editor_label_keep_the_oldest', value = 'older' },
    { label = 'editor_label_keep_the_most_recent', value = 'most_recent' }
}

local schema = m.Schema 'police'
schema:Label(i18n('police'))
schema:Description 'Métier de policier'
schema:AddonField { type = 'zone', name = 'HelicopterSpawner', label = 'editor_label_helicopter_spawn_activation', markerType = -1 }
schema:AddonField { type = 'entity_spawn', name = 'HelicopterSpawn', label = 'editor_label_helicopter_spawn_2' }
schema:AddonField { type = 'zone', name = 'HelicopterDeleter', label = 'editor_label_helicopter_storage', helpText = 'store_vehicle_with_control', markerType = 1, markerScale = vec3(4.0, 4.0, 1.5), markerOnlyInVehicle = true }
schema:AddonField { type = 'zone', name = 'CasingsAnalyzeLab', label = 'editor_label_evidence_analysis', helpPrompt = { textLabel = 'analyze_evidences' } }

if MAP == 'london' then
    schema:AddonField {
        type = 'list',
        name = 'ParentSociety',
        label = 'editor_label_parent_company',
        list = { 'MTP' },
        listValues = { 'mtp' }
    }
else
    schema:AddonField {
        type = 'list',
        name = 'ParentSociety',
        label = 'editor_label_parent_company',
        list = { 'LSPD', 'BCSO', 'FIB', 'DEFENSE', 'SECURITY', 'CAYO_ARMY', 'PRISON', 'SABP' },
        listValues = { 'lspd', 'bcso', 'fib', 'defense', 'security', 'cayo_army', 'prison', 'sabp' }
    }
end

schema:Set('canConfiscate', true)
schema:Set('LockersPermissionsGroup', 'POLICE')
schema:Set('managementMenuOptions', { wash = false })
schema:Set('grades', {
    { label = i18n('police_grade_recruit'), flags = E.SGFlags.NONE },
    { type = 'officer', label = i18n('officer'), flags = E.SGFlags.NONE },
    { type = 'sergeant', label = i18n('corporal'), flags = E.SGFlags.NONE },
    { type = 'chef', label = i18n('sergeant'), flags = E.SGFlags.NONE },
    { type = 'lieutenant', label = i18n('lieutenant'), flags = E.SGFlags.NONE },
    { type = 'intendent', label = i18n('captain'), flags = E.SGFlags.NONE },
    { label = i18n('police_grade_chief'), flags = E.SGFlags.NONE }
})

schema:Set('Errors', {
    [0x1] = "generic_error",
    [0x2] = "not_cuffed",
    [0x3] = "invalid_label",
    [0x4] = "error_no_players_nearby",
    [0x5] = "error_have_license",
    [0x6] = "player_not_masked",
    [0x7] = "not_enough_space",
    [0x8] = "boss_action_only",
    [0x9] = 'too_far',
    [0xA] = "police_evidence_bag_required",
    [0xB] = "police_no_powder_test",
    [0xC] = "mobile_radar_owner",
    [0xD] = "error_no_society_account",
    [0xE] = "error_no_society_money",
    [0xF] = "not_enough_perms",
    [0x10] = "weapon_license_cooldown_active",
    [0x13] = "img_link",
    [0x14] = "police_alert_cooldown",
    [0x15] = "police_bodycam_no_access",
    [0x16] = "police_bodycam_unavailable",
    [0x17] = "police_bodycam_busy",
})

schema:Set('EvidenceBagItemName', 'evidence_bag')
schema:Set('EvidenceBagItemLabel', 'Sachet de preuves')
schema:Set('EvidenceBagItemDescription', "Un sachet à scellés pour les preuves. Interdit d'y glisser votre casse-croûte.")
schema:Set('PowderTestItemName', 'powder_test')
schema:Set('PowderTestItemLabel', 'Test de poudre')
schema:Set('PowderTestItemDescription', "Un test de poudre. Dit si c'est de la farine ou une très mauvaise idée.")

schema:Set('WeaponToDiscoverCasing', `weapon_flashlight`)
schema:Set('AmmosCasing', AMMOS_CASING)
schema:Set('DefaultAmmoCasing', AMMOS_CASING['AMMO_PISTOL'])

schema:Set('ExcludeDamageType', {
    [0] = true,
    [1] = true,
    [2] = true,
    [3] = false,
    [4] = true,
    [5] = true,
    [6] = true,
    [8] = true,
    [10] = true,
    [11] = true,
    [12] = true,
    [13] = true,
    [14] = true
})

schema:Settings {
    icon = 'local_police',
    description = 'editor_description_casings_powder_tests_gunshot_alerts_and_speed_cameras',
    page = 'jobs.police',
    fields = {
        { name = 'VehicleInfoTabletDuration', label = 'editor_label_vehicle_info_lookup_duration_ms', help = 'editor_help_vehicle_info_lookup_duration_ms', type = 'number', min = 0, section = 'editor_section_interventions' },
        { name = 'WeaponLicenseCooldownDuration', label = 'editor_label_delay_between_two_weapon_permits_s', type = 'number', min = 0, page = 'combat.weapons', section = 'editor_section_weapon_permit', serverOnly = true },
        { name = 'EmergencyAlertDuration', label = 'editor_label_announcement_display_duration_ms', type = 'number', min = 0, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertTitleMaxChars', label = 'editor_label_maximum_announcement_title_length', type = 'number', min = 1, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertTextMaxChars', label = 'editor_label_maximum_announcement_length', type = 'number', min = 1, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertCooldown', label = 'editor_label_police_alert_cooldown_s', type = 'number', min = 0, section = 'editor_section_emergency_alert' },
        { name = 'BallisticEnabled', label = 'editor_label_ballistics_enabled', type = 'boolean', section = 'editor_section_ballistics' },
        {
            name = 'CasingDispersion',
            label = 'editor_label_shell_casing_spread_m',
            type = 'group',
            section = 'editor_section_ballistics',
            fields = {
                { name = 'min', label = 'editor_label_minimum', type = 'number' },
                { name = 'max', label = 'editor_label_maximum', type = 'number' },
            },
        },
        { name = 'AnalysisTime', label = 'editor_label_evidence_bag_analysis_duration_ms', help = 'editor_help_evidence_bag_analysis_duration_ms', type = 'number', min = 0, section = 'editor_section_ballistics' },
        { name = 'GlobalCasingLimit', label = 'editor_label_maximum_casings_on_the_map', type = 'number', min = 0, section = 'editor_section_ballistics', serverOnly = true },
        { name = 'MaxCasingsPerZone', label = 'editor_label_maximum_casings_per_zone', type = 'number', min = 0, section = 'editor_section_ballistics', serverOnly = true },
        { name = 'CasingZoneRadius', label = 'editor_label_casing_zone_radius_m', type = 'number', min = 0, section = 'editor_section_ballistics', serverOnly = true },
        { name = 'CasingMode', label = 'editor_label_casings_kept_when_the_limit_is_reached', type = 'string', options = CASING_MODE_OPTIONS, help = 'editor_help_when_there_are_too_many_casings_on_the_map_which_ones', section = 'editor_section_ballistics', serverOnly = true },
        { name = 'PowderPlayerAnalyzeDuration', label = 'editor_label_powder_test_duration_ms', type = 'number', min = 0, section = 'editor_section_powder_test' },
        { name = 'PowderPlayerPositiveDuration', label = 'editor_label_positive_test_duration_seconds', type = 'number', min = 0, help = 'editor_help_after_firing_how_long_a_player_stays_positive_on_the', section = 'editor_section_powder_test', serverOnly = true },
        { name = 'GunShotAlertDuration', label = 'editor_label_alert_display_duration_ms', type = 'number', min = 0, section = 'editor_section_gunshot_alerts' },
        { name = 'GunShotAlertBlipColour', label = 'editor_label_alert_blip_color', type = 'number', min = 0, section = 'editor_section_gunshot_alerts' },
        { name = 'GunShotAlertChance', label = 'editor_label_chance_of_triggering_an_alert_out_of_10', type = 'number', min = 0, max = 10, help = 'editor_help_chance_that_a_gunshot_alerts_the_police_out_of_10_3_3', section = 'editor_section_gunshot_alerts', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
        { name = 'RadarModel', label = 'editor_label_speed_camera_model', type = 'string', page = 'vehicles.speedcams', section = 'editor_section_mobile_speed_cameras_police' },
        { name = 'RadarMaxDistance', label = 'editor_label_speed_camera_range_m', type = 'number', min = 0, page = 'vehicles.speedcams', section = 'editor_section_mobile_speed_cameras_police' },
        { name = 'RadarFlashOffset', label = 'editor_label_speed_camera_flash_offset', type = 'vector3', page = 'vehicles.speedcams', section = 'editor_section_mobile_speed_cameras_police' },
        { name = 'RadarWhitelistedSchemas', label = 'editor_label_jobs_not_flashed', type = 'jobSchema', isArray = true, page = 'vehicles.speedcams', help = 'editor_help_vehicles_of_these_jobs_are_never_flashed_by_mobile', section = 'editor_section_mobile_speed_cameras_police' },
        { name = 'RadarFineAmount', label = 'editor_label_speed_camera_fine_amount', type = 'number', min = 0, page = 'vehicles.speedcams', section = 'editor_section_mobile_speed_cameras_police', serverOnly = true },
        {
            name = 'SpawnableObjects',
            label = 'placeable_objects',
            type = 'group',
            isArray = true,
            section = 'placeable_objects',
            fields = {
                { name = 'model', label = 'editor_label_object_model_2', type = 'objectModel' },
                { name = 'labelKey', label = 'editor_label_translation_key', type = 'string' },
                { name = 'fromMenu', label = 'editor_label_placeable_from_the_menu', type = 'boolean' },
                { name = 'realPolice', label = 'editor_label_reserved_for_law_enforcement', type = 'boolean' },
                { name = 'everyoneCanDelete', label = 'editor_label_can_be_picked_up_by_anyone', type = 'boolean' },
                { name = 'stinger', label = 'editor_label_spike_strip', type = 'boolean' },
                { name = 'itemName', label = 'editor_label_item_returned_on_pickup', type = 'string', optional = true },
            },
        },
    },
    migrate = function(cfg)
        local dispersion = cfg.CasingDispersion or {}
        local spawnableObjects = {}

        for i = 1, #(cfg.SpawnableObjects or {}) do
            local spawnableObject = cfg.SpawnableObjects[i]
            local model = objectModelName(spawnableObject.model)

            if not model then
                IO.Warn(('Police settings migration: unknown object model %s in SpawnableObjects, entry skipped'):format(tostring(spawnableObject.model)))
            else
                spawnableObjects[#spawnableObjects + 1] = {
                    model = model,
                    labelKey = spawnableObject.labelKey,
                    fromMenu = spawnableObject.fromMenu or false,
                    realPolice = spawnableObject.realPolice or false,
                    everyoneCanDelete = spawnableObject.everyoneCanDelete or false,
                    stinger = spawnableObject.stinger or false,
                    itemName = spawnableObject.itemName,
                }
            end
        end

        local whitelistedSchemas = {}

        for schemaName in pairs(cfg.RadarWhitelistedSchemas or {}) do
            whitelistedSchemas[#whitelistedSchemas + 1] = schemaName
        end

        table.sort(whitelistedSchemas)

        return {
            VehicleInfoTabletDuration = cfg.VehicleInfoTabletDuration,
            WeaponLicenseCooldownDuration = cfg.WeaponLicenseCooldownDuration,
            EmergencyAlertDuration = cfg.EmergencyAlertDuration,
            EmergencyAlertTitleMaxChars = cfg.EmergencyAlertTitleMaxChars,
            EmergencyAlertTextMaxChars = cfg.EmergencyAlertTextMaxChars,
            EmergencyAlertCooldown = cfg.EmergencyAlertCooldown,
            BallisticEnabled = cfg.BallisticEnabled,
            CasingDispersion = { min = dispersion[1], max = dispersion[2] },
            AnalysisTime = cfg.AnalysisTime,
            GlobalCasingLimit = cfg.GlobalCasingLimit,
            MaxCasingsPerZone = cfg.MaxCasingsPerZone,
            CasingZoneRadius = cfg.CasingZoneRadius,
            CasingMode = cfg.CasingMode,
            PowderPlayerAnalyzeDuration = cfg.PowderPlayerAnalyzeDuration,
            PowderPlayerPositiveDuration = cfg.PowderPlayerPositiveDuration,
            GunShotAlertDuration = cfg.GunShotAlertDuration,
            GunShotAlertBlipColour = cfg.GunShotAlertBlipColour,
            GunShotAlertChance = cfg.GunShotAlertChance,
            LockerMaxWeight = cfg.LockerMaxWeight or 300,
            LockerSlots = cfg.LockerSlots or 60,
            RadarModel = objectModelName(cfg.RadarModel),
            RadarMaxDistance = cfg.RadarMaxDistance,
            RadarFlashOffset = cfg.RadarFlashOffset,
            RadarWhitelistedSchemas = whitelistedSchemas,
            RadarFineAmount = cfg.RadarFineAmount,
            SpawnableObjects = spawnableObjects,
        }
    end,
}