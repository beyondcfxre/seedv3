--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")

local MODEL_FLAG_BITS <const> = {
    { bit = 0x1, name = "MF_IS_VAN", help = "editor_help_handling_flag_mf_is_van" },
    { bit = 0x2, name = "MF_IS_BUS", help = "editor_help_handling_flag_mf_is_bus" },
    { bit = 0x4, name = "MF_IS_LOW", help = "editor_help_handling_flag_mf_is_low" },
    { bit = 0x8, name = "MF_IS_BIG", help = "editor_help_handling_flag_mf_is_big" },
    { bit = 0x10, name = "MF_ABS_STD", help = "editor_help_handling_flag_mf_abs_std" },
    { bit = 0x20, name = "MF_ABS_OPTION", help = "editor_help_handling_flag_mf_abs_option" },
    { bit = 0x40, name = "MF_ABS_ALT_STD", help = "editor_help_handling_flag_mf_abs_alt_std" },
    { bit = 0x80, name = "MF_ABS_ALT_OPTION", help = "editor_help_handling_flag_mf_abs_alt_option" },
    { bit = 0x100, name = "MF_NO_DOORS", unused = true },
    { bit = 0x200, name = "MF_TANDEM_SEATING", help = "editor_help_handling_flag_mf_tandem_seating" },
    { bit = 0x400, name = "MF_SIT_IN_BOAT", unused = true },
    { bit = 0x800, name = "MF_HAS_TRACKS", help = "editor_help_handling_flag_mf_has_tracks" },
    { bit = 0x1000, name = "MF_NO_EXHAUST", help = "editor_help_handling_flag_mf_no_exhaust" },
    { bit = 0x2000, name = "MF_DOUBLE_EXHAUST", unused = true },
    { bit = 0x4000, name = "MF_NO_1STPERSON_LOOKBEHIND", unused = true },
    { bit = 0x8000, name = "MF_CAN_ENTER_IF_NO_DOOR", unused = true },
    { bit = 0x10000, name = "MF_AXLE_F_TORSION", help = "editor_help_handling_flag_mf_axle_f_torsion" },
    { bit = 0x20000, name = "MF_AXLE_F_SOLID", help = "editor_help_handling_flag_mf_axle_f_solid" },
    { bit = 0x40000, name = "MF_AXLE_F_MCPHERSON", help = "editor_help_handling_flag_mf_axle_f_mcpherson" },
    { bit = 0x80000, name = "MF_ATTACH_PED_TO_BODYSHELL", unused = true },
    { bit = 0x100000, name = "MF_AXLE_R_TORSION", help = "editor_help_handling_flag_mf_axle_r_torsion" },
    { bit = 0x200000, name = "MF_AXLE_R_SOLID", help = "editor_help_handling_flag_mf_axle_r_solid" },
    { bit = 0x400000, name = "MF_AXLE_R_MCPHERSON", help = "editor_help_handling_flag_mf_axle_r_mcpherson" },
    { bit = 0x800000, name = "MF_DONT_FORCE_GRND_CLEARANCE", help = "editor_help_handling_flag_mf_dont_force_grnd_clearance" },
    { bit = 0x1000000, name = "MF_DONT_RENDER_STEER", help = "editor_help_handling_flag_mf_dont_render_steer" },
    { bit = 0x2000000, name = "MF_NO_WHEEL_BURST", help = "editor_help_handling_flag_mf_no_wheel_burst" },
    { bit = 0x4000000, name = "MF_INDESTRUCTIBLE", help = "editor_help_handling_flag_mf_indestructible" },
    { bit = 0x8000000, name = "MF_DOUBLE_FRONT_WHEELS", help = "editor_help_handling_flag_mf_double_front_wheels" },
    { bit = 0x10000000, name = "MF_IS_RC", help = "editor_help_handling_flag_mf_is_rc" },
    { bit = 0x20000000, name = "MF_DOUBLE_REAR_WHEELS", help = "editor_help_handling_flag_mf_double_rear_wheels" },
    { bit = 0x40000000, name = "MF_NO_WHEEL_BREAK", help = "editor_help_handling_flag_mf_no_wheel_break" },
    { bit = 0x80000000, name = "MF_EXTRA_CAMBER", help = "editor_help_handling_flag_mf_extra_camber" },
}

local HANDLING_FLAG_BITS <const> = {
    { bit = 0x1, name = "HF_SMOOTHED_COMPRESSION", help = "editor_help_handling_flag_hf_smoothed_compression" },
    { bit = 0x2, name = "HF_REDUCED_MOD_MASS", help = "editor_help_handling_flag_hf_reduced_mod_mass" },
    { bit = 0x4, name = "HF_HAS_KERS", help = "editor_help_handling_flag_hf_has_kers" },
    { bit = 0x8, name = "HF_HAS_RALLY_TYRES", help = "editor_help_handling_flag_hf_has_rally_tyres" },
    { bit = 0x10, name = "HF_NO_HANDBRAKE", help = "editor_help_handling_flag_hf_no_handbrake" },
    { bit = 0x20, name = "HF_STEER_REARWHEELS", help = "editor_help_handling_flag_hf_steer_rearwheels" },
    { bit = 0x40, name = "HF_HANDBRAKE_REARWHEELSTEER", help = "editor_help_handling_flag_hf_handbrake_rearwheelsteer" },
    { bit = 0x80, name = "HF_STEER_ALL_WHEELS", help = "editor_help_handling_flag_hf_steer_all_wheels" },
    { bit = 0x100, name = "HF_FREEWHEEL_NO_GAS", help = "editor_help_handling_flag_hf_freewheel_no_gas" },
    { bit = 0x200, name = "HF_NO_REVERSE", help = "editor_help_handling_flag_hf_no_reverse" },
    { bit = 0x400, name = "HF_REDUCED_RIGHTING_FORCE", help = "editor_help_handling_flag_hf_reduced_righting_force" },
    { bit = 0x800, name = "HF_STEER_NO_WHEELS", help = "editor_help_handling_flag_hf_steer_no_wheels" },
    { bit = 0x1000, name = "HF_CVT", help = "editor_help_handling_flag_hf_cvt" },
    { bit = 0x2000, name = "HF_ALT_EXT_WHEEL_BOUNDS_BEH", help = "editor_help_handling_flag_hf_alt_ext_wheel_bounds_beh" },
    { bit = 0x4000, name = "HF_DONT_RAISE_BOUNDS_AT_SPEED", help = "editor_help_handling_flag_hf_dont_raise_bounds_at_speed" },
    { bit = 0x8000, name = "HF_EXT_WHEEL_BOUNDS_COL", help = "editor_help_handling_flag_hf_ext_wheel_bounds_col" },
    { bit = 0x10000, name = "HF_LESS_SNOW_SINK", help = "editor_help_handling_flag_hf_less_snow_sink" },
    { bit = 0x20000, name = "HF_TYRES_CAN_CLIP", help = "editor_help_handling_flag_hf_tyres_can_clip" },
    { bit = 0x40000, name = "HF_REDUCED_DRIVE_OVER_DAMAGE", help = "editor_help_handling_flag_hf_reduced_drive_over_damage" },
    { bit = 0x80000, name = "HF_ALT_EXT_WHEEL_BOUNDS_SHRINK", help = "editor_help_handling_flag_hf_alt_ext_wheel_bounds_shrink" },
    { bit = 0x100000, name = "HF_OFFROAD_ABILITIES", help = "editor_help_handling_flag_hf_offroad_abilities" },
    { bit = 0x200000, name = "HF_OFFROAD_ABILITIES_X2", help = "editor_help_handling_flag_hf_offroad_abilities_x2" },
    { bit = 0x400000, name = "HF_TYRES_RAISE_SIDE_IMPACT_THRESHOLD", help = "editor_help_handling_flag_hf_tyres_raise_side_impact_threshold" },
    { bit = 0x800000, name = "HF_OFFROAD_INCREASED_GRAVITY_NO_FOLIAGE_DRAG", help = "editor_help_handling_flag_hf_offroad_increased_gravity_no_foliage_drag" },
    { bit = 0x1000000, name = "HF_ENABLE_LEAN", help = "editor_help_handling_flag_hf_enable_lean" },
    { bit = 0x2000000, name = "HF_FORCE_NO_TC_OR_SC", help = "editor_help_handling_flag_hf_force_no_tc_or_sc" },
    { bit = 0x4000000, name = "HF_HEAVYARMOUR", help = "editor_help_handling_flag_hf_heavyarmour" },
    { bit = 0x8000000, name = "HF_ARMOURED", help = "editor_help_handling_flag_hf_armoured" },
    { bit = 0x10000000, name = "HF_SELF_RIGHTING_IN_WATER", help = "editor_help_handling_flag_hf_self_righting_in_water" },
    { bit = 0x20000000, name = "HF_IMPROVED_RIGHTING_FORCE", help = "editor_help_handling_flag_hf_improved_righting_force" },
    { bit = 0x40000000, name = "HF_LOW_SPEED_WHEELIES", help = "editor_help_handling_flag_hf_low_speed_wheelies" },
    { bit = 0x80000000, name = "HF_LAST_AVAILABLE_FLAG", unused = true },
}

local DAMAGE_FLAG_BITS <const> = {
    { bit = 0x1, name = "DF_DRIVER_SIDE_FRONT_DOOR", help = "editor_help_handling_flag_df_driver_side_front_door" },
    { bit = 0x2, name = "DF_DRIVER_SIDE_REAR_DOOR", help = "editor_help_handling_flag_df_driver_side_rear_door" },
    { bit = 0x4, name = "DF_DRIVER_PASSENGER_SIDE_FRONT_DOOR", help = "editor_help_handling_flag_df_driver_passenger_side_front_door" },
    { bit = 0x8, name = "DF_DRIVER_PASSENGER_SIDE_REAR_DOOR", help = "editor_help_handling_flag_df_driver_passenger_side_rear_door" },
    { bit = 0x10, name = "DF_BONNET", help = "editor_help_handling_flag_df_bonnet" },
    { bit = 0x20, name = "DF_BOOT", help = "editor_help_handling_flag_df_boot" },
}

local ADVANCED_FLAG_BITS <const> = {
    { bit = 0x1, name = "CF_DIFF_FRONT", help = "editor_help_handling_flag_cf_diff_front" },
    { bit = 0x2, name = "CF_DIFF_REAR", help = "editor_help_handling_flag_cf_diff_rear" },
    { bit = 0x4, name = "CF_DIFF_CENTRE", help = "editor_help_handling_flag_cf_diff_centre" },
    { bit = 0x8, name = "CF_DIFF_LIMITED_FRONT", help = "editor_help_handling_flag_cf_diff_limited_front" },
    { bit = 0x10, name = "CF_DIFF_LIMITED_REAR", help = "editor_help_handling_flag_cf_diff_limited_rear" },
    { bit = 0x20, name = "CF_DIFF_LIMITED_CENTRE", help = "editor_help_handling_flag_cf_diff_limited_centre" },
    { bit = 0x40, name = "CF_DIFF_LOCKING_FRONT", help = "editor_help_handling_flag_cf_diff_locking_front" },
    { bit = 0x80, name = "CF_DIFF_LOCKING_REAR", help = "editor_help_handling_flag_cf_diff_locking_rear" },
    { bit = 0x100, name = "CF_DIFF_LOCKING_CENTRE", unused = true },
    { bit = 0x200, name = "CF_GEARBOX_FULL_AUTO", unused = true },
    { bit = 0x400, name = "CF_GEARBOX_MANUAL", help = "editor_help_handling_flag_cf_gearbox_manual" },
    { bit = 0x800, name = "CF_GEARBOX_DIRECT_SHIFT", unused = true },
    { bit = 0x1000, name = "CF_GEARBOX_ELECTRIC", unused = true },
    { bit = 0x2000, name = "CF_ASSIST_TRACTION_CONTROL", unused = true },
    { bit = 0x4000, name = "CF_ASSIST_STABILITY_CONTROL", unused = true },
    { bit = 0x8000, name = "CF_ALLOW_REDUCED_SUSPENSION_FORCE", help = "editor_help_handling_flag_cf_allow_reduced_suspension_force" },
    { bit = 0x10000, name = "CF_HARD_REV_LIMIT", help = "editor_help_handling_flag_cf_hard_rev_limit" },
    { bit = 0x20000, name = "CF_HOLD_GEAR_WITH_WHEELSPIN", help = "editor_help_handling_flag_cf_hold_gear_with_wheelspin" },
    { bit = 0x40000, name = "CF_INCREASE_SUSPENSION_FORCE_WITH_SPEED", help = "editor_help_handling_flag_cf_increase_suspension_force_with_speed" },
    { bit = 0x80000, name = "CF_BLOCK_INCREASED_ROT_VELOCITY_WITH_DRIVE_FORCE", help = "editor_help_handling_flag_cf_block_increased_rot_velocity_with_drive_force" },
    { bit = 0x100000, name = "CF_REDUCED_SELF_RIGHTING_SPEED", help = "editor_help_handling_flag_cf_reduced_self_righting_speed" },
    { bit = 0x200000, name = "CF_CLOSE_RATIO_GEARBOX", help = "editor_help_handling_flag_cf_close_ratio_gearbox" },
    { bit = 0x400000, name = "CF_FORCE_SMOOTH_RPM", help = "editor_help_handling_flag_cf_force_smooth_rpm" },
    { bit = 0x800000, name = "CF_ALLOW_TURN_ON_SPOT", help = "editor_help_handling_flag_cf_allow_turn_on_spot" },
    { bit = 0x1000000, name = "CF_CAN_WHEELIE", help = "editor_help_handling_flag_cf_can_wheelie" },
    { bit = 0x2000000, name = "CF_ENABLE_WHEEL_BLOCKER_SIDE_IMPACTS", help = "editor_help_handling_flag_cf_enable_wheel_blocker_side_impacts" },
    { bit = 0x4000000, name = "CF_FIX_OLD_BUGS", help = "editor_help_handling_flag_cf_fix_old_bugs" },
    { bit = 0x8000000, name = "CF_USE_DOWNFORCE_BIAS", help = "editor_help_handling_flag_cf_use_downforce_bias" },
    { bit = 0x10000000, name = "CF_REDUCE_BODY_ROLL_WITH_SUSPENSION_MODS", help = "editor_help_handling_flag_cf_reduce_body_roll_with_suspension_mods" },
    { bit = 0x20000000, name = "CF_ALLOWS_EXTENDED_MODS", help = "editor_help_handling_flag_cf_allows_extended_mods" },
}

local SPECIAL_FLIGHT_FLAG_BITS <const> = {
    { bit = 0x1, name = "SF_WORKS_UPSIDE_DOWN", help = "editor_help_handling_flag_sf_works_upside_down" },
    { bit = 0x2, name = "SF_DONT_RETRACT_WHEELS", unused = true },
    { bit = 0x4, name = "SF_REDUCE_DRAG_WITH_SPEED", help = "editor_help_handling_flag_sf_reduce_drag_with_speed" },
    { bit = 0x8, name = "SF_MAINTAIN_HOVER_HEIGHT", help = "editor_help_handling_flag_sf_maintain_hover_height" },
    { bit = 0x10, name = "SF_STEER_TOWARDS_VELOCITY", help = "editor_help_handling_flag_sf_steer_towards_velocity" },
    { bit = 0x20, name = "SF_FORCE_MIN_THROTTLE_WHEN_TURNING", help = "editor_help_handling_flag_sf_force_min_throttle_when_turning" },
    { bit = 0x40, name = "SF_LIMIT_FORCE_DELTA", help = "editor_help_handling_flag_sf_limit_force_delta" },
    { bit = 0x80, name = "SF_FORCE_SPECIAL_FLIGHT_WHEN_DRIVEN", help = "editor_help_handling_flag_sf_force_special_flight_when_driven" },
}

m.HANDLING_GROUPS = {
    {
        name = "essentials",
        label = "editor_section_handling_essentials",
        fields = {
            { name = "fInitialDriveMaxFlatVel", label = "editor_label_handling_max_speed", help = "editor_help_handling_max_speed", min = 0, max = 500 },
            { name = "fInitialDriveForce", label = "editor_label_handling_drive_force", help = "editor_help_handling_drive_force", min = 0, max = 5 },
            { name = "fBrakeForce", label = "editor_label_handling_brake_force", help = "editor_help_handling_brake_force", min = 0, max = 5 },
            { name = "fTractionCurveMax", label = "editor_label_handling_grip", help = "editor_help_handling_grip", min = 0, max = 5 },
            { name = "fMass", label = "editor_label_handling_mass", help = "editor_help_handling_mass", min = 1, max = 100000 },
            { name = "fSteeringLock", label = "editor_label_handling_steering_lock", help = "editor_help_handling_steering_lock", min = 1, max = 90 },
        },
    },
    {
        name = "engine",
        label = "editor_section_handling_engine",
        folded = true,
        fields = {
            { name = "nInitialDriveGears", label = "editor_label_handling_gears", help = "editor_help_handling_gears", min = 1, max = 7, int = true },
            { name = "fDriveBiasFront", label = "editor_label_handling_drive_bias", help = "editor_help_handling_drive_bias", min = 0, max = 1 },
            { name = "fDriveInertia", label = "editor_label_handling_drive_inertia", help = "editor_help_handling_drive_inertia", min = 0, max = 5 },
            { name = "fClutchChangeRateScaleUpShift", label = "editor_label_handling_upshift", help = "editor_help_handling_upshift", min = 0, max = 20 },
            { name = "fClutchChangeRateScaleDownShift", label = "editor_label_handling_downshift", help = "editor_help_handling_downshift", min = 0, max = 20 },
            { name = "fInitialDragCoeff", label = "editor_label_handling_drag", help = "editor_help_handling_drag", min = 0, max = 200 },
            { name = "fDownforceModifier", label = "editor_label_handling_downforce", help = "editor_help_handling_downforce", min = 0, max = 100 },
            { name = "fRocketBoostCapacity", label = "editor_label_handling_boost_capacity", help = "editor_help_handling_boost_capacity", min = 0, max = 100 },
            { name = "fBoostMaxSpeed", label = "editor_label_handling_boost_max_speed", help = "editor_help_handling_boost_max_speed", min = 0, max = 150 },
        },
    },
    {
        name = "brakes",
        label = "editor_section_handling_brakes",
        folded = true,
        fields = {
            { name = "fBrakeBiasFront", label = "editor_label_handling_brake_bias", help = "editor_help_handling_brake_bias", min = 0, max = 1 },
            { name = "fHandBrakeForce", label = "editor_label_handling_handbrake_force", help = "editor_help_handling_handbrake_force", min = 0, max = 5 },
        },
    },
    {
        name = "traction",
        label = "editor_section_handling_traction",
        folded = true,
        fields = {
            { name = "fTractionCurveMin", label = "editor_label_handling_grip_sliding", help = "editor_help_handling_grip_sliding", min = 0, max = 5 },
            { name = "fTractionCurveLateral", label = "editor_label_handling_grip_angle", help = "editor_help_handling_grip_angle", min = 1, max = 90 },
            { name = "fTractionSpringDeltaMax", label = "editor_label_handling_tyre_spring", help = "editor_help_handling_tyre_spring", min = 0.01, max = 1 },
            { name = "fLowSpeedTractionLossMult", label = "editor_label_handling_burnout", help = "editor_help_handling_burnout", min = 0, max = 5 },
            { name = "fCamberStiffnesss", label = "editor_label_handling_camber", help = "editor_help_handling_camber", min = -5, max = 5 },
            { name = "fTractionBiasFront", label = "editor_label_handling_grip_bias", help = "editor_help_handling_grip_bias", min = 0.01, max = 0.99 },
            { name = "fTractionLossMult", label = "editor_label_handling_offroad_grip_loss", help = "editor_help_handling_offroad_grip_loss", min = 0, max = 5 },
        },
    },
    {
        name = "suspension",
        label = "editor_section_handling_suspension",
        folded = true,
        fields = {
            { name = "fSuspensionForce", label = "editor_label_handling_suspension_force", help = "editor_help_handling_suspension_force", min = 0, max = 10 },
            { name = "fSuspensionCompDamp", label = "editor_label_handling_suspension_comp", help = "editor_help_handling_suspension_comp", min = 0, max = 10 },
            { name = "fSuspensionReboundDamp", label = "editor_label_handling_suspension_rebound", help = "editor_help_handling_suspension_rebound", min = 0, max = 10 },
            { name = "fSuspensionUpperLimit", label = "editor_label_handling_suspension_upper", help = "editor_help_handling_suspension_upper", min = -1, max = 1 },
            { name = "fSuspensionLowerLimit", label = "editor_label_handling_suspension_lower", help = "editor_help_handling_suspension_lower", min = -1, max = 1 },
            { name = "fSuspensionRaise", label = "editor_label_handling_suspension_raise", help = "editor_help_handling_suspension_raise", min = -1, max = 1 },
            { name = "fSuspensionBiasFront", label = "editor_label_handling_suspension_bias", help = "editor_help_handling_suspension_bias", min = 0, max = 1 },
            { name = "fAntiRollBarForce", label = "editor_label_handling_anti_roll", help = "editor_help_handling_anti_roll", min = 0, max = 10 },
            { name = "fAntiRollBarBiasFront", label = "editor_label_handling_anti_roll_bias", help = "editor_help_handling_anti_roll_bias", min = 0, max = 1 },
            { name = "fRollCentreHeightFront", label = "editor_label_handling_roll_centre_front", help = "editor_help_handling_roll_centre_front", min = -1, max = 1 },
            { name = "fRollCentreHeightRear", label = "editor_label_handling_roll_centre_rear", help = "editor_help_handling_roll_centre_rear", min = -1, max = 1 },
        },
    },
    {
        name = "damage",
        label = "editor_section_handling_damage",
        folded = true,
        fields = {
            { name = "fCollisionDamageMult", label = "editor_label_handling_collision_damage", help = "editor_help_handling_collision_damage", min = 0, max = 10 },
            { name = "fWeaponDamageMult", label = "editor_label_handling_weapon_damage", help = "editor_help_handling_weapon_damage", min = 0, max = 10 },
            { name = "fDeformationDamageMult", label = "editor_label_handling_deformation", help = "editor_help_handling_deformation", min = 0, max = 10 },
            { name = "fEngineDamageMult", label = "editor_label_handling_engine_damage", help = "editor_help_handling_engine_damage", min = 0, max = 10 },
            { name = "fWeaponDamageScaledToVehHealthMult", label = "editor_label_handling_weapon_damage_health", help = "editor_help_handling_weapon_damage_health", min = 0, max = 10 },
        },
    },
    {
        name = "body",
        label = "editor_section_handling_body",
        folded = true,
        fields = {
            { name = "vecCentreOfMassOffsetX", vector = "vecCentreOfMassOffset", axis = "x", label = "editor_label_handling_centre_of_mass_x", help = "editor_help_handling_centre_of_mass", min = -5, max = 5 },
            { name = "vecCentreOfMassOffsetY", vector = "vecCentreOfMassOffset", axis = "y", label = "editor_label_handling_centre_of_mass_y", help = "editor_help_handling_centre_of_mass", min = -5, max = 5 },
            { name = "vecCentreOfMassOffsetZ", vector = "vecCentreOfMassOffset", axis = "z", label = "editor_label_handling_centre_of_mass_z", help = "editor_help_handling_centre_of_mass", min = -5, max = 5 },
            { name = "vecInertiaMultiplierX", vector = "vecInertiaMultiplier", axis = "x", label = "editor_label_handling_inertia_x", help = "editor_help_handling_inertia", min = 0, max = 10 },
            { name = "vecInertiaMultiplierY", vector = "vecInertiaMultiplier", axis = "y", label = "editor_label_handling_inertia_y", help = "editor_help_handling_inertia", min = 0, max = 10 },
            { name = "vecInertiaMultiplierZ", vector = "vecInertiaMultiplier", axis = "z", label = "editor_label_handling_inertia_z", help = "editor_help_handling_inertia", min = 0, max = 10 },
            { name = "fPercentSubmerged", label = "editor_label_handling_submerged", help = "editor_help_handling_submerged", min = 1, max = 100 },
            { name = "fPetrolTankVolume", label = "editor_label_handling_tank_volume", help = "editor_help_handling_tank_volume", min = 0, max = 1000 },
            { name = "fPetrolConsumptionRate", label = "editor_label_handling_consumption", help = "editor_help_handling_consumption", min = 0, max = 10 },
            { name = "fOilVolume", label = "editor_label_handling_oil_volume", help = "editor_help_handling_oil_volume", min = 0, max = 100 },
            { name = "fSeatOffsetDistX", label = "editor_label_handling_seat_offset_x", help = "editor_help_handling_seat_offset", min = -1, max = 1 },
            { name = "fSeatOffsetDistY", label = "editor_label_handling_seat_offset_y", help = "editor_help_handling_seat_offset", min = -1, max = 1 },
            { name = "fSeatOffsetDistZ", label = "editor_label_handling_seat_offset_z", help = "editor_help_handling_seat_offset", min = -1, max = 1 },
            { name = "fPopUpLightRotation", label = "editor_label_handling_popup_lights", help = "editor_help_handling_popup_lights", min = -90, max = 90 },
            { name = "nMonetaryValue", label = "editor_label_handling_monetary_value", help = "editor_help_handling_monetary_value", min = 0, max = 10000000, int = true },
        },
    },
    {
        name = "flags",
        label = "editor_section_handling_flags",
        folded = true,
        fields = {
            { name = "strModelFlags", min = 0, max = 4294967295, int = true, flags = true, bits = MODEL_FLAG_BITS },
            { name = "strHandlingFlags", min = 0, max = 4294967295, int = true, flags = true, bits = HANDLING_FLAG_BITS },
            { name = "strDamageFlags", min = 0, max = 4294967295, int = true, flags = true, bits = DAMAGE_FLAG_BITS },
        },
    },
    {
        name = "car",
        label = "editor_section_handling_car",
        class = "CCarHandlingData",
        folded = true,
        fields = {
            { name = "CCarHandlingData.fBackEndPopUpCarImpulseMult", class = "CCarHandlingData", field = "fBackEndPopUpCarImpulseMult", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fBackEndPopUpBuildingImpulseMult", class = "CCarHandlingData", field = "fBackEndPopUpBuildingImpulseMult", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fBackEndPopUpMaxDeltaSpeed", class = "CCarHandlingData", field = "fBackEndPopUpMaxDeltaSpeed", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fToeFront", class = "CCarHandlingData", field = "fToeFront", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fToeRear", class = "CCarHandlingData", field = "fToeRear", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fCamberFront", class = "CCarHandlingData", field = "fCamberFront", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fCamberRear", class = "CCarHandlingData", field = "fCamberRear", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fCastor", class = "CCarHandlingData", field = "fCastor", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fEngineResistance", class = "CCarHandlingData", field = "fEngineResistance", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fMaxDriveBiasTransfer", class = "CCarHandlingData", field = "fMaxDriveBiasTransfer", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fJumpForceScale", class = "CCarHandlingData", field = "fJumpForceScale", min = -100000, max = 100000 },
            { name = "CCarHandlingData.fIncreasedRammingForceScale", class = "CCarHandlingData", field = "fIncreasedRammingForceScale", min = -100000, max = 100000 },
            { name = "CCarHandlingData.strAdvancedFlags", class = "CCarHandlingData", field = "strAdvancedFlags", min = 0, max = 4294967295, int = true, flags = true, bits = ADVANCED_FLAG_BITS },
        },
    },
    {
        name = "bike",
        label = "editor_section_handling_bike",
        class = "CBikeHandlingData",
        folded = true,
        fields = {
            { name = "CBikeHandlingData.fLeanFwdCOMMult", class = "CBikeHandlingData", field = "fLeanFwdCOMMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fLeanFwdForceMult", class = "CBikeHandlingData", field = "fLeanFwdForceMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fLeanBakCOMMult", class = "CBikeHandlingData", field = "fLeanBakCOMMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fLeanBakForceMult", class = "CBikeHandlingData", field = "fLeanBakForceMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fMaxBankAngle", class = "CBikeHandlingData", field = "fMaxBankAngle", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fFullAnimAngle", class = "CBikeHandlingData", field = "fFullAnimAngle", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fDesLeanReturnFrac", class = "CBikeHandlingData", field = "fDesLeanReturnFrac", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fStickLeanMult", class = "CBikeHandlingData", field = "fStickLeanMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fBrakingStabilityMult", class = "CBikeHandlingData", field = "fBrakingStabilityMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fInAirSteerMult", class = "CBikeHandlingData", field = "fInAirSteerMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fWheelieBalancePoint", class = "CBikeHandlingData", field = "fWheelieBalancePoint", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fStoppieBalancePoint", class = "CBikeHandlingData", field = "fStoppieBalancePoint", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fWheelieSteerMult", class = "CBikeHandlingData", field = "fWheelieSteerMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fRearBalanceMult", class = "CBikeHandlingData", field = "fRearBalanceMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fFrontBalanceMult", class = "CBikeHandlingData", field = "fFrontBalanceMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fBikeGroundSideFrictionMult", class = "CBikeHandlingData", field = "fBikeGroundSideFrictionMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fBikeWheelGroundSideFrictionMult", class = "CBikeHandlingData", field = "fBikeWheelGroundSideFrictionMult", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fBikeOnStandLeanAngle", class = "CBikeHandlingData", field = "fBikeOnStandLeanAngle", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fBikeOnStandSteerAngle", class = "CBikeHandlingData", field = "fBikeOnStandSteerAngle", min = -100000, max = 100000 },
            { name = "CBikeHandlingData.fJumpForce", class = "CBikeHandlingData", field = "fJumpForce", min = -100000, max = 100000 },
        },
    },
    {
        name = "flying",
        label = "editor_section_handling_flying",
        class = "CFlyingHandlingData",
        folded = true,
        fields = {
            { name = "CFlyingHandlingData.fThrust", class = "CFlyingHandlingData", field = "fThrust", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInitialThrust", class = "CFlyingHandlingData", field = "fInitialThrust", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fThrustFallOff", class = "CFlyingHandlingData", field = "fThrustFallOff", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInitialThrustFallOff", class = "CFlyingHandlingData", field = "fInitialThrustFallOff", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fThrustVectoring", class = "CFlyingHandlingData", field = "fThrustVectoring", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fYawMult", class = "CFlyingHandlingData", field = "fYawMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInitialYawMult", class = "CFlyingHandlingData", field = "fInitialYawMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fYawStabilise", class = "CFlyingHandlingData", field = "fYawStabilise", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fSideSlipMult", class = "CFlyingHandlingData", field = "fSideSlipMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fRollMult", class = "CFlyingHandlingData", field = "fRollMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInitialRollMult", class = "CFlyingHandlingData", field = "fInitialRollMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fRollStabilise", class = "CFlyingHandlingData", field = "fRollStabilise", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fPitchMult", class = "CFlyingHandlingData", field = "fPitchMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInitialPitchMult", class = "CFlyingHandlingData", field = "fInitialPitchMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fPitchStabilise", class = "CFlyingHandlingData", field = "fPitchStabilise", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fFormLiftMult", class = "CFlyingHandlingData", field = "fFormLiftMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fAttackLiftMult", class = "CFlyingHandlingData", field = "fAttackLiftMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fAttackDiveMult", class = "CFlyingHandlingData", field = "fAttackDiveMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDownDragV", class = "CFlyingHandlingData", field = "fGearDownDragV", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDownLiftMult", class = "CFlyingHandlingData", field = "fGearDownLiftMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fWindMult", class = "CFlyingHandlingData", field = "fWindMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fMoveRes", class = "CFlyingHandlingData", field = "fMoveRes", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecTurnResX", class = "CFlyingHandlingData", vector = "vecTurnRes", axis = "x", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecTurnResY", class = "CFlyingHandlingData", vector = "vecTurnRes", axis = "y", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecTurnResZ", class = "CFlyingHandlingData", vector = "vecTurnRes", axis = "z", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecSpeedResX", class = "CFlyingHandlingData", vector = "vecSpeedRes", axis = "x", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecSpeedResY", class = "CFlyingHandlingData", vector = "vecSpeedRes", axis = "y", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.vecSpeedResZ", class = "CFlyingHandlingData", vector = "vecSpeedRes", axis = "z", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDoorFrontOpen", class = "CFlyingHandlingData", field = "fGearDoorFrontOpen", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDoorRearOpen", class = "CFlyingHandlingData", field = "fGearDoorRearOpen", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDoorRearOpen2", class = "CFlyingHandlingData", field = "fGearDoorRearOpen2", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fGearDoorRearMOpen", class = "CFlyingHandlingData", field = "fGearDoorRearMOpen", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fTurublenceMagnitudeMax", class = "CFlyingHandlingData", field = "fTurublenceMagnitudeMax", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fTurublenceForceMulti", class = "CFlyingHandlingData", field = "fTurublenceForceMulti", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fTurublenceRollTorqueMulti", class = "CFlyingHandlingData", field = "fTurublenceRollTorqueMulti", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fTurublencePitchTorqueMulti", class = "CFlyingHandlingData", field = "fTurublencePitchTorqueMulti", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fBodyDamageControlEffectMult", class = "CFlyingHandlingData", field = "fBodyDamageControlEffectMult", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fInputSensitivityForDifficulty", class = "CFlyingHandlingData", field = "fInputSensitivityForDifficulty", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fOnGroundYawBoostSpeedPeak", class = "CFlyingHandlingData", field = "fOnGroundYawBoostSpeedPeak", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fOnGroundYawBoostSpeedCap", class = "CFlyingHandlingData", field = "fOnGroundYawBoostSpeedCap", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fEngineOffGlideMulti", class = "CFlyingHandlingData", field = "fEngineOffGlideMulti", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fAfterburnerEffectRadius", class = "CFlyingHandlingData", field = "fAfterburnerEffectRadius", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fAfterburnerEffectDistance", class = "CFlyingHandlingData", field = "fAfterburnerEffectDistance", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fAfterburnerEffectForceMulti", class = "CFlyingHandlingData", field = "fAfterburnerEffectForceMulti", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fSubmergeLevelToPullHeliUnderwater", class = "CFlyingHandlingData", field = "fSubmergeLevelToPullHeliUnderwater", min = -100000, max = 100000 },
            { name = "CFlyingHandlingData.fExtraLiftWithRoll", class = "CFlyingHandlingData", field = "fExtraLiftWithRoll", min = -100000, max = 100000 },
        },
    },
    {
        name = "special_flight",
        label = "editor_section_handling_special_flight",
        class = "CSpecialFlightHandlingData",
        folded = true,
        fields = {
            { name = "CSpecialFlightHandlingData.vecAngularDampingX", class = "CSpecialFlightHandlingData", vector = "vecAngularDamping", axis = "x", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecAngularDampingY", class = "CSpecialFlightHandlingData", vector = "vecAngularDamping", axis = "y", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecAngularDampingZ", class = "CSpecialFlightHandlingData", vector = "vecAngularDamping", axis = "z", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecAngularDampingMinX", class = "CSpecialFlightHandlingData", vector = "vecAngularDampingMin", axis = "x", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecAngularDampingMinY", class = "CSpecialFlightHandlingData", vector = "vecAngularDampingMin", axis = "y", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecAngularDampingMinZ", class = "CSpecialFlightHandlingData", vector = "vecAngularDampingMin", axis = "z", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingX", class = "CSpecialFlightHandlingData", vector = "vecLinearDamping", axis = "x", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingY", class = "CSpecialFlightHandlingData", vector = "vecLinearDamping", axis = "y", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingZ", class = "CSpecialFlightHandlingData", vector = "vecLinearDamping", axis = "z", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingMinX", class = "CSpecialFlightHandlingData", vector = "vecLinearDampingMin", axis = "x", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingMinY", class = "CSpecialFlightHandlingData", vector = "vecLinearDampingMin", axis = "y", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.vecLinearDampingMinZ", class = "CSpecialFlightHandlingData", vector = "vecLinearDampingMin", axis = "z", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fLiftCoefficient", class = "CSpecialFlightHandlingData", field = "fLiftCoefficient", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fCriticalLiftAngle", class = "CSpecialFlightHandlingData", field = "fCriticalLiftAngle", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fInitialLiftAngle", class = "CSpecialFlightHandlingData", field = "fInitialLiftAngle", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxLiftAngle", class = "CSpecialFlightHandlingData", field = "fMaxLiftAngle", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fDragCoefficient", class = "CSpecialFlightHandlingData", field = "fDragCoefficient", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fBrakingDrag", class = "CSpecialFlightHandlingData", field = "fBrakingDrag", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxLiftVelocity", class = "CSpecialFlightHandlingData", field = "fMaxLiftVelocity", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMinLiftVelocity", class = "CSpecialFlightHandlingData", field = "fMinLiftVelocity", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fRollTorqueScale", class = "CSpecialFlightHandlingData", field = "fRollTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxTorqueVelocity", class = "CSpecialFlightHandlingData", field = "fMaxTorqueVelocity", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMinTorqueVelocity", class = "CSpecialFlightHandlingData", field = "fMinTorqueVelocity", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fYawTorqueScale", class = "CSpecialFlightHandlingData", field = "fYawTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fSelfLevelingPitchTorqueScale", class = "CSpecialFlightHandlingData", field = "fSelfLevelingPitchTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fSelfLevelingRollTorqueScale", class = "CSpecialFlightHandlingData", field = "fSelfLevelingRollTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxPitchTorque", class = "CSpecialFlightHandlingData", field = "fMaxPitchTorque", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxSteeringRollTorque", class = "CSpecialFlightHandlingData", field = "fMaxSteeringRollTorque", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fPitchTorqueScale", class = "CSpecialFlightHandlingData", field = "fPitchTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fSteeringTorqueScale", class = "CSpecialFlightHandlingData", field = "fSteeringTorqueScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMaxThrust", class = "CSpecialFlightHandlingData", field = "fMaxThrust", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fTransitionDuration", class = "CSpecialFlightHandlingData", field = "fTransitionDuration", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fHoverVelocityScale", class = "CSpecialFlightHandlingData", field = "fHoverVelocityScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fStabilityAssist", class = "CSpecialFlightHandlingData", field = "fStabilityAssist", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fMinSpeedForThrustFalloff", class = "CSpecialFlightHandlingData", field = "fMinSpeedForThrustFalloff", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.fBrakingThrustScale", class = "CSpecialFlightHandlingData", field = "fBrakingThrustScale", min = -100000, max = 100000 },
            { name = "CSpecialFlightHandlingData.mode", class = "CSpecialFlightHandlingData", field = "mode", min = -1000, max = 1000, int = true },
            { name = "CSpecialFlightHandlingData.strFlags", class = "CSpecialFlightHandlingData", field = "strFlags", min = 0, max = 4294967295, int = true, flags = true, bits = SPECIAL_FLIGHT_FLAG_BITS },
        },
    },
    {
        name = "boat",
        label = "editor_section_handling_boat",
        class = "CBoatHandlingData",
        folded = true,
        fields = {
            { name = "CBoatHandlingData.fBoxFrontMult", class = "CBoatHandlingData", field = "fBoxFrontMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fBoxRearMult", class = "CBoatHandlingData", field = "fBoxRearMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fBoxSideMult", class = "CBoatHandlingData", field = "fBoxSideMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fSampleTop", class = "CBoatHandlingData", field = "fSampleTop", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fSampleBottom", class = "CBoatHandlingData", field = "fSampleBottom", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fSampleBottomTestCorrection", class = "CBoatHandlingData", field = "fSampleBottomTestCorrection", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fAquaplaneForce", class = "CBoatHandlingData", field = "fAquaplaneForce", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fAquaplanePushWaterMult", class = "CBoatHandlingData", field = "fAquaplanePushWaterMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fAquaplanePushWaterCap", class = "CBoatHandlingData", field = "fAquaplanePushWaterCap", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fAquaplanePushWaterApply", class = "CBoatHandlingData", field = "fAquaplanePushWaterApply", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fRudderForce", class = "CBoatHandlingData", field = "fRudderForce", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fRudderOffsetSubmerge", class = "CBoatHandlingData", field = "fRudderOffsetSubmerge", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fRudderOffsetForce", class = "CBoatHandlingData", field = "fRudderOffsetForce", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fRudderOffsetForceZMult", class = "CBoatHandlingData", field = "fRudderOffsetForceZMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fWaveAudioMult", class = "CBoatHandlingData", field = "fWaveAudioMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecMoveResistanceX", class = "CBoatHandlingData", vector = "vecMoveResistance", axis = "x", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecMoveResistanceY", class = "CBoatHandlingData", vector = "vecMoveResistance", axis = "y", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecMoveResistanceZ", class = "CBoatHandlingData", vector = "vecMoveResistance", axis = "z", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecTurnResistanceX", class = "CBoatHandlingData", vector = "vecTurnResistance", axis = "x", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecTurnResistanceY", class = "CBoatHandlingData", vector = "vecTurnResistance", axis = "y", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.vecTurnResistanceZ", class = "CBoatHandlingData", vector = "vecTurnResistance", axis = "z", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fLook_L_R_CamHeight", class = "CBoatHandlingData", field = "fLook_L_R_CamHeight", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fDragCoefficient", class = "CBoatHandlingData", field = "fDragCoefficient", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fKeelSphereSize", class = "CBoatHandlingData", field = "fKeelSphereSize", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fPropRadius", class = "CBoatHandlingData", field = "fPropRadius", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fLowLodAngOffset", class = "CBoatHandlingData", field = "fLowLodAngOffset", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fLowLodDraughtOffset", class = "CBoatHandlingData", field = "fLowLodDraughtOffset", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fImpellerOffset", class = "CBoatHandlingData", field = "fImpellerOffset", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fImpellerForceMult", class = "CBoatHandlingData", field = "fImpellerForceMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fDinghySphereBuoyConst", class = "CBoatHandlingData", field = "fDinghySphereBuoyConst", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fProwRaiseMult", class = "CBoatHandlingData", field = "fProwRaiseMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fDeepWaterSampleBuoyancyMult", class = "CBoatHandlingData", field = "fDeepWaterSampleBuoyancyMult", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fTransmissionMultiplier", class = "CBoatHandlingData", field = "fTransmissionMultiplier", min = -100000, max = 100000 },
            { name = "CBoatHandlingData.fTractionMultiplier", class = "CBoatHandlingData", field = "fTractionMultiplier", min = -100000, max = 100000 },
        },
    },
    {
        name = "submarine",
        label = "editor_section_handling_submarine",
        class = "CSubmarineHandlingData",
        folded = true,
        fields = {
            { name = "CSubmarineHandlingData.fPitchMult", class = "CSubmarineHandlingData", field = "fPitchMult", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fPitchAngle", class = "CSubmarineHandlingData", field = "fPitchAngle", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fYawMult", class = "CSubmarineHandlingData", field = "fYawMult", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fDiveSpeed", class = "CSubmarineHandlingData", field = "fDiveSpeed", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fRollMult", class = "CSubmarineHandlingData", field = "fRollMult", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fRollStab", class = "CSubmarineHandlingData", field = "fRollStab", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.vTurnResX", class = "CSubmarineHandlingData", vector = "vTurnRes", axis = "x", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.vTurnResY", class = "CSubmarineHandlingData", vector = "vTurnRes", axis = "y", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.vTurnResZ", class = "CSubmarineHandlingData", vector = "vTurnRes", axis = "z", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fMoveResXY", class = "CSubmarineHandlingData", field = "fMoveResXY", min = -100000, max = 100000 },
            { name = "CSubmarineHandlingData.fMoveResZ", class = "CSubmarineHandlingData", field = "fMoveResZ", min = -100000, max = 100000 },
        },
    },
    {
        name = "seaplane",
        label = "editor_section_handling_seaplane",
        class = "CSeaPlaneHandlingData",
        folded = true,
        fields = {
            { name = "CSeaPlaneHandlingData.fLeftPontoonComponentId", class = "CSeaPlaneHandlingData", field = "fLeftPontoonComponentId", min = -1000, max = 1000, int = true },
            { name = "CSeaPlaneHandlingData.fRightPontoonComponentId", class = "CSeaPlaneHandlingData", field = "fRightPontoonComponentId", min = -1000, max = 1000, int = true },
            { name = "CSeaPlaneHandlingData.fPontoonBuoyConst", class = "CSeaPlaneHandlingData", field = "fPontoonBuoyConst", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonSampleSizeFront", class = "CSeaPlaneHandlingData", field = "fPontoonSampleSizeFront", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonSampleSizeMiddle", class = "CSeaPlaneHandlingData", field = "fPontoonSampleSizeMiddle", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonSampleSizeRear", class = "CSeaPlaneHandlingData", field = "fPontoonSampleSizeRear", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonLengthFractionForSamples", class = "CSeaPlaneHandlingData", field = "fPontoonLengthFractionForSamples", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonDragCoefficient", class = "CSeaPlaneHandlingData", field = "fPontoonDragCoefficient", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonVerticalDampingCoefficientUp", class = "CSeaPlaneHandlingData", field = "fPontoonVerticalDampingCoefficientUp", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fPontoonVerticalDampingCoefficientDown", class = "CSeaPlaneHandlingData", field = "fPontoonVerticalDampingCoefficientDown", min = -100000, max = 100000 },
            { name = "CSeaPlaneHandlingData.fKeelSphereSize", class = "CSeaPlaneHandlingData", field = "fKeelSphereSize", min = -100000, max = 100000 },
        },
    },
    {
        name = "trailer",
        label = "editor_section_handling_trailer",
        class = "CTrailerHandlingData",
        folded = true,
        fields = {
            { name = "CTrailerHandlingData.fAttachLimitPitch", class = "CTrailerHandlingData", field = "fAttachLimitPitch", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fAttachLimitRoll", class = "CTrailerHandlingData", field = "fAttachLimitRoll", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fAttachLimitYaw", class = "CTrailerHandlingData", field = "fAttachLimitYaw", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fUprightSpringConstant", class = "CTrailerHandlingData", field = "fUprightSpringConstant", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fUprightDampingConstant", class = "CTrailerHandlingData", field = "fUprightDampingConstant", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fAttachedMaxDistance", class = "CTrailerHandlingData", field = "fAttachedMaxDistance", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fAttachedMaxPenetration", class = "CTrailerHandlingData", field = "fAttachedMaxPenetration", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fAttachRaiseZ", class = "CTrailerHandlingData", field = "fAttachRaiseZ", min = -100000, max = 100000 },
            { name = "CTrailerHandlingData.fPosConstraintMassRatio", class = "CTrailerHandlingData", field = "fPosConstraintMassRatio", min = -100000, max = 100000 },
        },
    },
    {
        name = "weapon",
        label = "editor_section_handling_weapon",
        class = "CVehicleWeaponHandlingData",
        folded = true,
        fields = {
            { name = "CVehicleWeaponHandlingData.fUvAnimationMult", class = "CVehicleWeaponHandlingData", field = "fUvAnimationMult", min = -100000, max = 100000 },
            { name = "CVehicleWeaponHandlingData.fMiscGadgetVar", class = "CVehicleWeaponHandlingData", field = "fMiscGadgetVar", min = -100000, max = 100000 },
            { name = "CVehicleWeaponHandlingData.fWheelImpactOffset", class = "CVehicleWeaponHandlingData", field = "fWheelImpactOffset", min = -100000, max = 100000 },
        },
    },
}

m.HANDLING_FIELDS = {}

for _, group in ipairs(m.HANDLING_GROUPS) do
    for _, handling in ipairs(group.fields) do
        m.HANDLING_FIELDS[handling.name] = handling
    end
end

m.HANDLING_TUNE_PREFIX = "tune."
m.HANDLING_TUNE_RANGE = 1000

m.HANDLING_TUNES = {
    { name = "top_speed", scale = { min = 0, max = 185 }, label = "editor_label_handling_tune_top_speed", help = "editor_help_handling_tune_top_speed", fields = { { name = "fInitialDriveMaxFlatVel", weight = 1 }, { name = "fInitialDragCoeff", weight = -2 } } },
    { name = "acceleration", scale = { min = 0, max = 0.85 }, label = "editor_label_handling_tune_acceleration", help = "editor_help_handling_tune_acceleration", fields = { { name = "fInitialDriveForce", weight = 1 }, { name = "fClutchChangeRateScaleUpShift", weight = 1 }, { name = "fClutchChangeRateScaleDownShift", weight = 0.5 }, { name = "fDriveInertia", weight = 0.5 } } },
    { name = "braking", scale = { min = 0, max = 2.5 }, label = "editor_label_handling_tune_braking", help = "editor_help_handling_tune_braking", fields = { { name = "fBrakeForce", weight = 1 }, { name = "fHandBrakeForce", weight = 0.5 } } },
    { name = "grip", scale = { min = 0, max = 3 }, label = "editor_label_handling_tune_grip", help = "editor_help_handling_tune_grip", fields = { { name = "fTractionCurveMax", weight = 1 }, { name = "fTractionCurveMin", weight = 1 }, { name = "fLowSpeedTractionLossMult", weight = -1 }, { name = "fTractionLossMult", weight = -0.5 } } },
    { name = "suspension", scale = { min = 0, max = 7.5 }, label = "editor_label_handling_tune_suspension", help = "editor_help_handling_tune_suspension", fields = { { name = "fSuspensionForce", weight = 1 }, { name = "fSuspensionCompDamp", weight = 0.5 }, { name = "fSuspensionReboundDamp", weight = 0.5 }, { name = "fAntiRollBarForce", weight = 0.5 } } },
    { name = "ride_height", scale = { min = -0.1, max = 0.15 }, label = "editor_label_handling_tune_ride_height", help = "editor_help_handling_tune_ride_height", fields = { { name = "fSuspensionRaise", add = 0.1 }, { name = "fRollCentreHeightFront", add = -0.1 }, { name = "fRollCentreHeightRear", add = -0.1 } } },
    { name = "toughness", scale = { min = 1.1, max = 0 }, label = "editor_label_handling_tune_toughness", help = "editor_help_handling_tune_toughness", fields = { { name = "fCollisionDamageMult", weight = -1 }, { name = "fDeformationDamageMult", weight = -1 }, { name = "fEngineDamageMult", weight = -1 }, { name = "fWeaponDamageMult", weight = -1 }, { name = "fWeaponDamageScaledToVehHealthMult", weight = -0.5 } } },
}

local tuneKeys = {}

for _, tune in ipairs(m.HANDLING_TUNES) do
    tuneKeys[m.HANDLING_TUNE_PREFIX .. tune.name] = true
end

function m.NormalizeHandlingValues(rawValues)
    if type(rawValues) ~= "table" then
        return nil
    end

    local values = {}
    local hasValue = false

    for name, value in pairs(rawValues) do
        local handling = m.HANDLING_FIELDS[name]

        if handling and type(value) == "number" then
            value = math.min(math.max(value, handling.min), handling.max)
            values[name] = handling.int and math.floor(value) or value
            hasValue = true
        elseif tuneKeys[name] and type(value) == "number" and value ~= 0 then
            values[name] = math.min(math.max(math.floor(value * 100 + 0.5) / 100, -m.HANDLING_TUNE_RANGE), m.HANDLING_TUNE_RANGE)
            hasValue = true
        end
    end

    return hasValue and values or nil
end

local worldEditorMod = Modules.Get("world-editor")

local VehicleHandling = Class.Define("VehicleHandling", { extends = worldEditorMod.WorldNode, manual = true })

function VehicleHandling.GetEditorFields()
    return {
        { name = "model", label = "model", type = "vehicleModel" },
        {
            name = "values",
            label = "editor_label_handling_values",
            type = "group",
            isArray = true,
            optional = true,
            fields = {
                { name = "name", label = "editor_label_handling_value_name", type = "string" },
                { name = "value", label = "editor_label_handling_value", type = "number" },
            },
        },
    }
end

function VehicleHandling.GetEditorProperties()
    return {
        label = i18n("vehicle_handling"),
        icon = "tune",
        description = i18n("node_type_vehicle_handlings_description"),
    }
end

function VehicleHandling:GetValues()
    local values = {}

    for _, entry in ipairs(self.values) do
        values[entry.name] = entry.value
    end

    return values
end

m.VehicleHandling = VehicleHandling
worldEditorMod.RegisterNodeType("vehicle-handlings", VehicleHandling)
