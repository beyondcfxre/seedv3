--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('peds')

local weaponsMod = Modules.Get('weapons')

local FORCED_EXIT_DICT <const> = 'veh@jacking@0h@p_m_two@'
local FORCED_EXIT_DOOR_CLIP <const> = 'd_open_out'
local FORCED_EXIT_REACH_CLIP <const> = 'd_force_entry'

m.ForcedExitScenes = {}

local forcedExitSceneIds <const> = {}

local function getSceneKey(kind, variant, side, rear)
    return kind .. ':' .. variant .. ':' .. side .. ':' .. (rear and 1 or 0)
end

local function addScene(scene)
    scene.doorLeadMs = scene.door and scene.door.duration or 0

    local id <const> = #m.ForcedExitScenes + 1

    m.ForcedExitScenes[id] = scene
    forcedExitSceneIds[getSceneKey(scene.kind, scene.variant, scene.side, scene.rear)] = id
end

local FORCED_EXIT_CAR_VARIANTS <const> = {
    std = { dict = FORCED_EXIT_DICT, cop = 'std_perp_%s', crim = 'std_victim_%s', doorDict = 'veh@std@%s@enter_exit' },
    low = { dict = FORCED_EXIT_DICT, cop = 'low_perp_%s_a', crim = 'low_victim_%s_a', doorDict = 'veh@low@front_%s@enter_exit' },
    van = { dict = FORCED_EXIT_DICT, cop = 'van_perp_%s_a', crim = 'van_victim_%s_a', doorDict = 'veh@van@%s@enter_exit' },
    truck = { dict = 'veh@truck@%s@enter_exit', cop = 'jack_base_perp', crim = 'jack_base_victim', doorDict = 'veh@truck@%s@enter_exit' }
}

local FORCED_EXIT_CARS <const> = {
    {
        variant = 'std',
        side = -1,
        seat = { x = -0.418, y = 0.129 },
        copStart = { x = -1.287, y = -0.493 },
        copStopPhase = 0.685,
        commitPhase = 0.5,
        door = { start = { x = -1.29, y = -0.5 }, duration = 633, openAt = 233, reach = { from = 0.34, to = 0.52 } }
    },
    {
        variant = 'low',
        side = -1,
        seat = { x = -0.431, y = -0.118 },
        copStart = { x = -1.412, y = -0.871 },
        copStopPhase = 0.625,
        commitPhase = 0.48,
        door = { start = { x = -1.41, y = -0.87 }, duration = 567, openAt = 208, reach = { from = 0.345, to = 0.56 } }
    },
    {
        variant = 'van',
        side = -1,
        seat = { x = -0.634, y = 0.855 },
        copStart = { x = -1.883, y = 0.408 },
        copStopPhase = 0.477,
        commitPhase = 0.44,
        door = { start = { x = -1.88, y = 0.41 }, duration = 1167, openAt = 300, reach = { from = 0.27, to = 0.55 } }
    },
    {
        variant = 'std',
        side = 1,
        seat = { x = 0.445, y = 0.053 },
        copStart = { x = 1.287, y = -0.493 },
        copStopPhase = 0.685,
        commitPhase = 0.5,
        door = { start = { x = 1.29, y = -0.5 }, duration = 633, openAt = 233, reach = { from = 0.34, to = 0.52 } }
    },
    {
        variant = 'low',
        side = 1,
        seat = { x = 0.431, y = -0.118 },
        copStart = { x = 1.412, y = -0.871 },
        copStopPhase = 0.62,
        commitPhase = 0.48,
        door = { start = { x = 1.3, y = -0.9 }, duration = 767, openAt = 409, reach = { from = 0.345, to = 0.56 } }
    },
    {
        variant = 'van',
        side = 1,
        seat = { x = 0.634, y = 0.855 },
        copStart = { x = 1.787, y = 0.361 },
        copStopPhase = 0.428,
        commitPhase = 0.44,
        door = { start = { x = 1.86, y = 0.35 }, duration = 1167, openAt = 467, reach = { from = 0.34, to = 0.6 } }
    },
    {
        variant = 'truck',
        side = -1,
        seat = { x = -0.585, y = 1.791 },
        copStart = { x = -1.955, y = 1.493 },
        copStopPhase = 0.45,
        commitPhase = 0.2,
        crimCommitPhase = 0.31,
        tall = true,
        door = { start = { x = -1.955, y = 1.493 }, duration = 1400, openAt = 633 }
    },
    {
        variant = 'truck',
        side = 1,
        seat = { x = 0.584, y = 1.791 },
        copStart = { x = 1.829, y = 1.972 },
        copStopPhase = 0.45,
        commitPhase = 0.2,
        crimCommitPhase = 0.3,
        tall = true,
        door = { start = { x = 2.09, y = 1.419 }, duration = 1333, openAt = 533 }
    }
}

local function addCarScene(spec)
    local variant <const> = FORCED_EXIT_CAR_VARIANTS[spec.variant]
    local suffix <const> = spec.side < 0 and 'ds' or 'ps'
    local door <const> = spec.door

    addScene({
        kind = 'car',
        variant = spec.variant,
        side = spec.side,
        rear = false,
        dict = variant.dict:format(suffix),
        cop = variant.cop:format(suffix),
        crim = variant.crim:format(suffix),
        seat = spec.seat,
        copStart = { x = spec.copStart.x, y = spec.copStart.y, heading = 0.0 },
        copStopPhase = spec.copStopPhase,
        commitPhase = spec.commitPhase,
        crimCommitPhase = spec.crimCommitPhase,
        tall = spec.tall,
        door = {
            dict = variant.doorDict:format(suffix),
            clip = FORCED_EXIT_DOOR_CLIP,
            start = { x = door.start.x, y = door.start.y, heading = spec.side * 90.0 },
            duration = door.duration,
            openAt = door.openAt,
            reach = door.reach and { clip = FORCED_EXIT_REACH_CLIP, from = door.reach.from, to = door.reach.to }
        }
    })
end

for _, spec in ipairs(FORCED_EXIT_CARS) do
    addCarScene(spec)
end

local FORCED_EXIT_BIKES <const> = {
    {
        family = 'sport',
        front = {
            ds = { copStart = { x = -0.708, y = -0.165 }, seat = { x = -0.021, y = -0.354 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 0.83, y = -0.11 }, seat = { x = -0.02, y = -0.35 }, copStopPhase = 0.44, commitPhase = 0.3, crimCommitPhase = 0.5 }
        },
        rear = {
            ds = { copStart = { x = -0.71, y = -1.1 }, seat = { x = -0.04, y = -0.8 }, copStopPhase = 0.448, commitPhase = 0.31, crimCommitPhase = 0.51 },
            ps = { copStart = { x = 0.83, y = -1.1 }, seat = { x = -0.04, y = -0.8 }, copStopPhase = 0.424, commitPhase = 0.28, crimCommitPhase = 0.47 }
        }
    },
    {
        family = 'chopper',
        front = {
            ds = { copStart = { x = -1.03, y = -0.2 }, seat = { x = -0.19, y = -0.33 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 1.03, y = -0.2 }, seat = { x = -0.19, y = -0.33 }, copStopPhase = 0.429, commitPhase = 0.29, crimCommitPhase = 0.47 }
        },
        rear = {
            ds = { copStart = { x = -1.03, y = -0.99 }, seat = { x = -0.2, y = -0.77 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 1.03, y = -1.01 }, seat = { x = -0.2, y = -0.77 }, copStopPhase = 0.432, commitPhase = 0.29, crimCommitPhase = 0.49 }
        }
    },
    {
        family = 'dirt',
        front = {
            ds = { copStart = { x = -0.77, y = -0.1 }, seat = { x = 0.09, y = -0.21 }, copStopPhase = 0.475, commitPhase = 0.37, crimCommitPhase = 0.54 },
            ps = { copStart = { x = 1.09, y = -0.17 }, seat = { x = 0.04, y = -0.22 }, copStopPhase = 0.357, commitPhase = 0.26, crimCommitPhase = 0.45 }
        },
        rear = {
            ds = { copStart = { x = -1.02, y = -0.74 }, seat = { x = -0.12, y = -0.65 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 0.88, y = -0.78 }, seat = { x = -0.12, y = -0.65 }, copStopPhase = 0.448, commitPhase = 0.31, crimCommitPhase = 0.51 }
        }
    },
    {
        family = 'scooter',
        front = {
            ds = { copStart = { x = -0.71, y = -0.16 }, seat = { x = -0.21, y = -0.31 }, copStopPhase = 0.387, commitPhase = 0.27, crimCommitPhase = 0.54 },
            ps = { copStart = { x = 0.83, y = -0.11 }, seat = { x = -0.21, y = -0.31 }, copStopPhase = 0.393, commitPhase = 0.26, crimCommitPhase = 0.47 }
        },
        rear = {
            ds = { copStart = { x = -0.71, y = -0.91 }, seat = { x = -0.2, y = -0.57 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 0.83, y = -0.91 }, seat = { x = -0.2, y = -0.6 }, copStopPhase = 0.432, commitPhase = 0.29, crimCommitPhase = 0.49 }
        }
    },
    {
        family = 'police',
        front = {
            ds = { copStart = { x = 0.91, y = -0.41 }, seat = { x = 0.07, y = -0.21 }, copStopPhase = 0.331, commitPhase = 0.23, crimCommitPhase = 0.41 },
            ps = { copStart = { x = -0.88, y = -0.34 }, seat = { x = 0.09, y = -0.22 }, copStopPhase = 0.303, commitPhase = 0.21, crimCommitPhase = 0.36 }
        },
        rear = {
            ds = { copStart = { x = -1.03, y = -0.99 }, seat = { x = -0.19, y = -0.77 }, copStopPhase = 0.456, commitPhase = 0.32, crimCommitPhase = 0.53 },
            ps = { copStart = { x = 0.84, y = -0.84 }, seat = { x = -0.19, y = -0.77 }, copStopPhase = 0.432, commitPhase = 0.29, crimCommitPhase = 0.49 }
        }
    },
    {
        family = 'quad',
        front = {
            ds = { copStart = { x = -0.82, y = 0.0 }, seat = { x = 0.0, y = -0.36 }, copStopPhase = 0.4, commitPhase = 0.28, crimCommitPhase = 0.28 },
            ps = { copStart = { x = 0.82, y = -0.01 }, seat = { x = 0.0, y = -0.36 }, copStopPhase = 0.4, commitPhase = 0.28, crimCommitPhase = 0.28 }
        }
    }
}

local function addBikeScene(family, part, dictSide, spec)
    local side <const> = spec.copStart.x < 0 and -1 or 1

    addScene({
        kind = 'bike',
        variant = family,
        side = side,
        rear = part == 'rear',
        dict = ('veh@bike@%s@%s@%s'):format(family, part, dictSide),
        cop = 'jack_base_perp',
        crim = 'jack_base_victim',
        seat = spec.seat,
        copStart = { x = spec.copStart.x, y = spec.copStart.y, heading = side * 90.0 },
        copStopPhase = spec.copStopPhase,
        commitPhase = spec.commitPhase,
        crimCommitPhase = spec.crimCommitPhase
    })
end

for _, bike in ipairs(FORCED_EXIT_BIKES) do
    for _, part in ipairs({ 'front', 'rear' }) do
        for _, dictSide in ipairs({ 'ds', 'ps' }) do
            local spec <const> = bike[part] and bike[part][dictSide]

            if spec then
                addBikeScene(bike.family, part, dictSide, spec)
            end
        end
    end
end

local FORCED_EXIT_BIKE_FAMILIES <const> = {
    [`daemon`] = 'chopper', [`daemon2`] = 'chopper', [`zombiea`] = 'chopper', [`zombieb`] = 'chopper',
    [`avarus`] = 'chopper', [`bagger`] = 'chopper', [`cliffhanger`] = 'chopper', [`deathbike`] = 'chopper', [`deathbike2`] = 'chopper', [`deathbike3`] = 'chopper',
    [`diablous`] = 'chopper', [`gargoyle`] = 'chopper', [`hexer`] = 'chopper', [`innovation`] = 'chopper', [`nightblade`] = 'chopper', [`sanctus`] = 'chopper',
    [`thrust`] = 'chopper', [`vindicator`] = 'chopper', [`chimera`] = 'chopper', [`ratbike`] = 'chopper', [`wolfsbane`] = 'chopper', [`rrocket`] = 'chopper',
    [`bf400`] = 'dirt', [`enduro`] = 'dirt', [`esskey`] = 'dirt', [`manchez`] = 'dirt', [`manchez2`] = 'dirt', [`manchez3`] = 'dirt', [`sanchez`] = 'dirt', [`sanchez2`] = 'dirt',
    [`faggio`] = 'scooter', [`faggio2`] = 'scooter', [`faggio3`] = 'scooter', [`pizzaboy`] = 'scooter',
    [`policeb`] = 'police', [`sovereign`] = 'police',
    [`oppressor`] = false, [`oppressor2`] = false
}

local UNSUPPORTED_VEHICLE_CLASSES <const> = { [rageE.VehicleClass.CYCLE] = true, [rageE.VehicleClass.BOAT] = true, [rageE.VehicleClass.HELICOPTER] = true, [rageE.VehicleClass.PLANE] = true, [rageE.VehicleClass.RAIL] = true }

m.RussianRouletteWeaponItemName = 'weapon_revolver'
m.RussianRouletteWeaponHash = `WEAPON_REVOLVER`

m.RussianRouletteSounds = {
    EMPTY_GUN = 1,
    BARREL_ROLL = 2,
    SHOT = 3
}

m.ForcedExitStages = {
    BEGIN = 1,
    DONE = 2,
    CANCEL = 3,
    EJECT = 4,
    PULL = 5
}

m.ForcedExitEnds = {
    DONE = 1,
    CANCEL = 2,
    FAILED = 3
}

function m.GetDoorOfSeat(seatIndex)
    if seatIndex < -1 then
        return nil
    end

    if seatIndex <= 2 then
        return seatIndex + 1
    end

    return seatIndex % 2 == 1 and 2 or 3
end

function m.IsForcedExitVehicleClassSupported(vehicleClass)
    return not UNSUPPORTED_VEHICLE_CLASSES[vehicleClass]
end

function m.GetBikeFamily(modelHash)
    local family <const> = FORCED_EXIT_BIKE_FAMILIES[modelHash]
    if family == nil then
        return 'sport'
    end

    return family or nil
end

function m.GetForcedExitSceneId(kind, variant, side, rear)
    return forcedExitSceneIds[getSceneKey(kind, variant, side, rear)]
end

function m.IsHostageAllowedWeapon(weaponHash)
    local weapon = weaponsMod.GetWeapon(weaponHash)
    if not weapon then
        return false
    end

    return weapon.parameters.hostageAllowed == true
end