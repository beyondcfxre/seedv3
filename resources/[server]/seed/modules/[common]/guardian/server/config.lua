--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Guardian = {
    ReportWindowMs = 60 * 1000,
    ReportsBeforeAction = 5,

    Action = 'log',

    MovementSampleMs = 1000,
    MaxFootSpeed = 14.0,
    MaxVehicleSpeed = 95.0,
    MaxAirSpeed = 260.0,
    MaxTeleportDistance = 400.0,

    VitalSampleMs = 2000,
    MaxHealth = 200,
    MaxArmour = 100,

    MaxAmmoGainPerMinute = 500,

    CrashWindowMs = 30 * 1000,
    CrashWaveThreshold = 12,

    HeartbeatTimeoutMs = 3 * 60 * 1000,

    StaffPermission = 'guardian',
    NotifyStaff = true,
}
