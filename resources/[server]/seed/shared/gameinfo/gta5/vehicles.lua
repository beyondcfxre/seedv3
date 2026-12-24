--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local NET_TYPES = {
    VEHICLE_TYPE_CAR = 'automobile',
    VEHICLE_TYPE_QUADBIKE = 'automobile',
    VEHICLE_TYPE_AMPHIBIOUS_AUTOMOBILE = 'automobile',
    VEHICLE_TYPE_AMPHIBIOUS_QUADBIKE = 'automobile',
    VEHICLE_TYPE_SUBMARINECAR = 'automobile',
    VEHICLE_TYPE_BLIMP = 'automobile',
    VEHICLE_TYPE_BIKE = 'bike',
    VEHICLE_TYPE_BICYCLE = 'bike',
    VEHICLE_TYPE_BOAT = 'boat',
    VEHICLE_TYPE_HELI = 'heli',
    VEHICLE_TYPE_PLANE = 'plane',
    VEHICLE_TYPE_SUBMARINE = 'submarine',
    VEHICLE_TYPE_TRAILER = 'trailer',
    VEHICLE_TYPE_TRAIN = 'train'
}

local GRAVITY = 9.81
local DRAG_SCALE = 0.0001
local VEHICLE_LINEAR_V_COEFF = 0.01
local VEHICLE_LINEAR_C_COEFF = 0.01
local ENGINE_MOD_MAX_SPEED_MODIFIER = 0.15

local GROUND_OVERDRIVE = 1.2
local GROUND_OVERDRIVE_BY_TYPE = {
    VEHICLE_TYPE_TRAIN = 1.44,
    VEHICLE_TYPE_SUBMARINE = 1.44
}

local TYPE_SPEED_MULTIPLIERS = {
    VEHICLE_TYPE_BOAT = 1.3,
    VEHICLE_TYPE_BICYCLE = 2.1,
    VEHICLE_TYPE_BIKE = 1.3,
    VEHICLE_TYPE_PLANE = 1.7,
    VEHICLE_TYPE_HELI = 1.3,
    VEHICLE_TYPE_BLIMP = 1.3
}

local function round(value, decimals)
    local factor = 10 ^ decimals
    return math.floor(value * factor + 0.5) / factor
end

local GRAVITY_ACCEL = 9.81
local TOP_GEAR_RATIO = 0.9
local PEAK_POWER_AT_REVS = 0.8
local PEAK_POWER_DROP = 0.28
local ENGINE_POWER_PER_MODIFIER = 0.2
local MAX_ENGINE_MODIFIER = 100
local TURBO_POWER = 0.10
local DRIVEN_AIR_RESISTANCE = 0.9
local LINEAR_V_COEFF = 0.01
local LINEAR_C_COEFF = 0.01

local ENGINE_DRIVEN_TYPES = {
    VEHICLE_TYPE_CAR = true,
    VEHICLE_TYPE_QUADBIKE = true
}

local function dampingRoot(drag, linear, constant, force)
    local c = constant - force
    local disc = linear * linear - 4 * drag * c

    if disc < 0 then
        return 0
    end

    return (-linear + math.sqrt(disc)) / (2 * drag)
end

local function groundTopSpeed(handlingEntry)
    local flat, force, drag = handlingEntry.driveMaxFlatVelKmh, handlingEntry.driveForce, handlingEntry.drag

    if not flat or not force or not drag or flat <= 0 or force <= 0 or drag <= 0 then
        return nil
    end

    local maxVel = flat / 3.6 * GROUND_OVERDRIVE
    local revPerSpeed = TOP_GEAR_RATIO / maxVel
    local d = drag * DRAG_SCALE * DRIVEN_AIR_RESISTANCE
    local power = force * (1 + ENGINE_POWER_PER_MODIFIER * MAX_ENGINE_MODIFIER / 100) * (1 + TURBO_POWER)
    local a = power * GRAVITY_ACCEL * TOP_GEAR_RATIO

    local speed = dampingRoot(d, LINEAR_V_COEFF, LINEAR_C_COEFF, a)
    if speed * revPerSpeed <= PEAK_POWER_AT_REVS then
        return speed
    end

    local slope = PEAK_POWER_DROP / (1 - PEAK_POWER_AT_REVS)
    local atPeak = 1 + slope * PEAK_POWER_AT_REVS
    speed = dampingRoot(d, LINEAR_V_COEFF + a * slope * revPerSpeed, LINEAR_C_COEFF, a * atPeak)
    if speed * revPerSpeed <= 1.0 then
        return speed
    end

    return dampingRoot(d, LINEAR_V_COEFF, LINEAR_C_COEFF, a * (1 - PEAK_POWER_DROP))
end

local function estimateMaxSpeed(vehicle, handlingEntry, maxEngineModifier)
    local rageType = vehicle.rageType
    local speed

    if handlingEntry.flyThrust then
        local dv2 = (handlingEntry.drag or 0) * DRAG_SCALE
        local dv = handlingEntry.flyMoveRes or 0
        local thrust = handlingEntry.flyThrust * GRAVITY

        speed = 0
        if dv2 > 0 then
            local sqrTerm = dv * dv - 4 * dv2 * (VEHICLE_LINEAR_C_COEFF - thrust)
            local root = math.sqrt(sqrTerm > 0 and sqrTerm or 0)
            local v1 = (-dv + root) / (2 * dv2)
            local v2 = (-dv - root) / (2 * dv2)
            speed = v1 < v2 and v1 or v2
            if speed < 0 then
                speed = v1 > v2 and v1 or v2
            end
        end

        if rageType ~= 'VEHICLE_TYPE_HELI' and rageType ~= 'VEHICLE_TYPE_BLIMP' then
            local fallOffClamp = math.sqrt(1 / (handlingEntry.flyThrustFallOff or 1))
            if fallOffClamp < speed then speed = fallOffClamp end

            if speed < 10 and (handlingEntry.boostMaxSpeed or 0) > speed then
                speed = handlingEntry.boostMaxSpeed
            end
        end

        speed = speed * (1 + maxEngineModifier * 0.01 * ENGINE_MOD_MAX_SPEED_MODIFIER)
    else
        local overdrive = GROUND_OVERDRIVE_BY_TYPE[rageType] or GROUND_OVERDRIVE
        speed = ENGINE_DRIVEN_TYPES[rageType] and groundTopSpeed(handlingEntry)
            or (handlingEntry.driveMaxFlatVelKmh or 0) / 3.6 * overdrive
    end

    return round(speed * (TYPE_SPEED_MULTIPLIERS[rageType] or 1.0), 4)
end

local function ensureTextEntry(textEntry)
    if type(textEntry) ~= 'string' or textEntry == '' or textEntry == 'NULL' or textEntry == 'INVALID' or textEntry == 'UNKNOWN' then
        return nil
    end

    return textEntry
end

local spec = {
    output = 'vehicles.dat',
    outputDir = 'server/data/gta5',

    fileTypes = {
        'VEHICLE_METADATA_FILE',
        'HANDLING_FILE',
        'CARCOLS_FILE',
        'VEHICLE_VARIATION_FILE'
    },

    sections = {
        {
            name = 'vehicles',
            roots = { 'CVehicleModelInfo__InitDataList' },
            select = function(root)
                return lib.children(lib.child(root, 'InitDatas'), 'Item')
            end,
            extract = function(node, ctx)
                local model = lib.childText(node, 'modelName')
                if not model then return nil end

                model = model:lower()

                local rageType = lib.childText(node, 'type')
                local netType = rageType and NET_TYPES[rageType]

                if not netType then
                    log(('vehicles: unknown vehicle type %s for model %s (%s) — defaulting to automobile'):format(tostring(rageType), model, ctx.path))
                    netType = 'automobile'
                end

                local handling = lib.childText(node, 'handlingId')

                local gameName = ensureTextEntry(lib.childText(node, 'gameName'))
                local makeName = ensureTextEntry(lib.childText(node, 'vehicleMakeName'))

                wantLabel(gameName)
                wantLabel(makeName)

                return model, {
                    model = model,
                    gameName = gameName,
                    makeName = makeName,
                    type = netType,
                    rageType = rageType,
                    handling = handling and handling:lower() or nil
                }
            end
        },
        {
            name = 'handlingData',
            roots = { 'CHandlingDataMgr' },
            select = function(root)
                return lib.children(lib.child(root, 'HandlingData'), 'Item')
            end,
            extract = function(node, ctx)
                local handlingName = lib.childText(node, 'handlingName')
                if not handlingName then return nil end

                handlingName = handlingName:lower()

                local entry = {
                    name = handlingName,
                    drag = lib.num(node, 'fInitialDragCoeff'),
                    driveForce = lib.num(node, 'fInitialDriveForce'),
                    driveMaxFlatVelKmh = lib.num(node, 'fInitialDriveMaxFlatVel'),
                    boostMaxSpeed = lib.num(node, 'fBoostMaxSpeed')
                }

                local weapons = {}

                for _, sub in ipairs(lib.children(lib.child(node, 'SubHandlingData'), 'Item')) do
                    local subType = lib.attr(sub, 'type')

                    if subType == 'CVehicleWeaponHandlingData' then
                        for _, hashList in ipairs(lib.children(sub, 'uWeaponHash')) do
                            for _, weapon in ipairs(lib.children(hashList, 'Item')) do
                                local weaponName = lib.text(weapon)
                                if weaponName then
                                    weapons[#weapons + 1] = weaponName
                                end
                            end
                        end
                    elseif subType == 'CFlyingHandlingData' and not entry.flyThrust then
                        entry.flyThrust = lib.num(sub, 'fThrust')
                        entry.flyThrustFallOff = lib.num(sub, 'fThrustFallOff')
                        entry.flyMoveRes = lib.num(sub, 'fMoveRes')
                    end
                end

                if #weapons > 0 then
                    entry.weapons = weapons
                end

                return handlingName, entry
            end
        },
        {
            name = 'modKits',
            internal = true,
            roots = { 'CVehicleModelInfoVarGlobal' },
            select = function(root)
                return lib.children(lib.child(root, 'Kits'), 'Item')
            end,
            extract = function(node, ctx)
                local kitName = lib.childText(node, 'kitName')
                if not kitName then return nil end

                local maxEngineModifier = 0

                for _, statMod in ipairs(lib.children(lib.child(node, 'statMods'), 'Item')) do
                    if lib.childText(statMod, 'type') == 'VMT_ENGINE' then
                        local modifier = lib.num(statMod, 'modifier') or 0
                        if modifier > maxEngineModifier then
                            maxEngineModifier = modifier
                        end
                    end
                end

                return kitName:lower(), { engineModifier = maxEngineModifier }
            end
        },
        {
            name = 'modelKits',
            internal = true,
            roots = { 'CVehicleModelInfoVariation' },
            select = function(root)
                return lib.children(lib.child(root, 'variationData'), 'Item')
            end,
            extract = function(node, ctx)
                local model = lib.childText(node, 'modelName')
                if not model then return nil end

                local kits = {}

                for _, kit in ipairs(lib.children(lib.child(node, 'kits'), 'Item')) do
                    local kitName = lib.text(kit)
                    if kitName then
                        kits[#kits + 1] = kitName:lower()
                    end
                end

                return model:lower(), { kits = kits }
            end
        }
    },

    finalize = function(sections)
        for model, vehicle in pairs(sections.vehicles) do
            local handlingEntry = vehicle.handling and sections.handlingData[vehicle.handling]

            if handlingEntry then
                if handlingEntry.weapons then
                    vehicle.weapons = handlingEntry.weapons
                end

                local maxEngineModifier = 0
                local variation = sections.modelKits[model]
                if variation then
                    for _, kitName in ipairs(variation.kits) do
                        local kit = sections.modKits[kitName]
                        if kit and kit.engineModifier > maxEngineModifier then
                            maxEngineModifier = kit.engineModifier
                        end
                    end
                end

                if maxEngineModifier > 0 then
                    vehicle.engineModifier = maxEngineModifier
                end

                vehicle.estimatedMaxSpeed = estimateMaxSpeed(vehicle, handlingEntry, maxEngineModifier)
            end
        end
    end
}

spec.estimateMaxSpeed = estimateMaxSpeed

return spec
