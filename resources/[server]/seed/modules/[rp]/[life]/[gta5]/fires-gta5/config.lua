--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local FireEventType = FireEventType

MaxDurability = 3

DurabilityHealth = { [1] = 50, [2] = 75, [3] = 100 }
ViewerDistance = 250

EventExpiration = 15 * 60

Extinguisher = {
    damagePerTick = 2/3,
    range = 7.0,
    hitRadius = 1.5,
}

WaterCannon = {
    truckModels = { `firetruk` },
    maxConnectionsPerTruck = 2,
    maxDistance = 25.0,

    tankCapacity = 2000,
    drainPerTick = 5,

    range = 12.0,
    hitRadius = 2.5,
    damagePerTick = 1.0,

    propModel = 'prop_hose_nozzle',
    handOffset =  vec3(-0.134, 0.035, 0.045),
    handRotation = vec3(23.911, -44.855, -97.417),
    handBone = 0x8CBD,

    truckOutletOffset = vec3(0.9, 0.0, 0.2),

    animDict = 'weapons@first_person@aim_lt@p_m_zero@assault_rifle@shared@aim_trans@lt_to_idle',
    animName = 'aim_trans_low',

    refill = {
        duration = 15 * 1000,
        truckRadius = 8.0,
        hydrantModels = {
            `prop_fire_hydrant_1`,
            `prop_fire_hydrant_2`,
            `prop_fire_hydrant_3`,
        }
    }
}

Events = {
    [FireEventType.PROPERTY] = {
        rewardPerFire = 4000,
        minFirefighters = 3,
        maxSameTime = 3,
        autoSpawn = {
            enabled = false,
            intervalMin = 15 * 60,
            intervalMax = 30 * 60
        }
    },
    [FireEventType.CAR] = {
        rewardPerFire = 2000,
        minFirefighters = 3,
        maxSameTime = 3,
        maxFires = 5,
        fireSpreadRadius = 1.0,
        autoSpawn = {
            enabled = false,
            intervalMin = 15 * 60,
            intervalMax = 30 * 60
        },
        propModels = {
            'prop_rub_carwreck_8',
            'prop_rub_carwreck_9',
            'prop_rub_carwreck_3',
            'prop_rub_carwreck_5',
            'prop_rub_carwreck_7',
            'prop_rub_carwreck_17',
            'prop_rub_carwreck_11',
            'prop_rub_carwreck_14'
        },
        positions = {
            vec3(-1704.540, -903.828, 6.793),
            vec3(-1658.990, -843.190, 8.463),
            vec3(-2178.461, -421.684, 12.198),
            vec3(296.990, 2891.188, 42.608),
            vec3(1624.871, 3785.530, 33.714),
            vec3(1708.329, 3875.990, 33.802),
            vec3(2544.478, 4661.000, 33.077),
            vec3(2917.565, 4631.324, 47.545),
            vec3(1279.312, -672.484, 65.099),
            vec3(1247.279, -586.162, 68.146),
            vec3(1261.856, -493.595, 68.301),
            vec3(214.843, -1362.322, 29.587),
            vec3(-263.835, -2094.277, 26.620),
            vec3(-558.792, -1798.173, 21.610),
            vec3(-799.413, -1296.846, 4.000)
        }
    },
    [FireEventType.EXTERIOR] = {
        rewardPerFire = 3000,
        minFirefighters = 5,
        maxSameTime = 1,
        autoSpawn = {
            enabled = false,
            intervalMin = 45 * 60,
            intervalMax = 120 * 60
        },
        maxFires = 6,
        positions = {
            { coords = vec3(1378.986, 1163.711, 113.397), radius = 8.0 },
            { coords = vec3(2348.235, 2554.729, 45.668), radius = 8.0 },
        }
    }
}