--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

m.Errors = {
    [0x1] = 'generic_error',
    [0x2] = 'respawned_vehicle_too_recently',
    [0x3] = 'do_not_have_key',
    [0x4] = 'vehicle_already_added',
    [0x5] = 'not_enough_perms',
    [0x6] = 'already_have_key'
}

m.VehicleCategories = {
    ['compacts'] = { label = i18n('compacts_cat') },
    ['sedans'] = { label = i18n('sedans_cat') },
    ['suvs'] = { label = i18n('suvs_cat') },
    ['coupes'] = { label = i18n('coupes_cat') },
    ['muscle'] = { label = i18n('muscle') },
    ['sportsclassics'] = { label = i18n('sportsclassics_cat') },
    ['sports'] = { label = i18n('sports_cat') },
    ['super'] = { label = i18n('super_cat') },
    ['motorcycles'] = { label = i18n('motorcycles_cat') },
    ['offroad'] = { label = i18n('offroad_cat') },
    ['industrial'] = { label = i18n('industrial_cat') },
    ['utility'] = { label = i18n('utility_cat') },
    ['vans'] = { label = i18n('vans_cat') },
    ['cycles'] = { label = i18n('cycles_cat') },
    ['boats'] = { label = i18n('boats') },
    ['helicopters'] = { label = i18n('helicopters') },
    ['planes'] = { label = i18n('planes') },
    ['service'] = { label = i18n('service') },
    ['emergency'] = { label = i18n('emergency_cat') },
    ['military'] = { label = i18n('military_cat') },
    ['commercials'] = { label = i18n('commercials_cat') },
    ['cayo'] = { label = i18n('cayo_cat') },
    ['sandy'] = { label = i18n('sandy_cat') }
}

local maxWeightPerModel = {}
local maxWeightPerClass = {}
local nonPhysicalTrunks = {}
local maxParcelsPerModel = {}
local trunkPointPerModel = {}
local trunkPointsReach = 0.0

local function indexSettings()
    table.wipe(maxWeightPerModel)
    table.wipe(maxWeightPerClass)
    table.wipe(nonPhysicalTrunks)
    table.wipe(maxParcelsPerModel)
    table.wipe(trunkPointPerModel)
    trunkPointsReach = 0.0

    for _, entry in ipairs(CFG.VehicleMaxWeights or {}) do
        maxWeightPerModel[GetHashKey(entry.model)] = entry.maxWeight
    end

    for _, entry in ipairs(CFG.VehicleClassMaxWeights or {}) do
        maxWeightPerClass[entry.class] = entry.maxWeight
    end

    for _, model in ipairs(CFG.NonPhysicalTrunkVehicles or {}) do
        nonPhysicalTrunks[GetHashKey(model)] = true
    end

    for _, entry in ipairs(CFG.VehicleMaxParcels or {}) do
        maxParcelsPerModel[ujoaat(entry.model)] = entry.maxParcels
    end

    for _, entry in ipairs(CFG.VehicleTrunkPoints or {}) do
        local offset = entry.offset
        local x, y, z = tonumber(offset and offset.x), tonumber(offset and offset.y), tonumber(offset and offset.z)

        if type(entry.model) == 'string' and entry.model ~= '' and x and y and z and (x ~= 0.0 or y ~= 0.0 or z ~= 0.0) then
            local point = vector3(x, y, z)

            trunkPointPerModel[GetHashKey(entry.model)] = point
            trunkPointsReach = math.max(trunkPointsReach, #point)
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'VehicleMaxWeights', 'VehicleClassMaxWeights', 'NonPhysicalTrunkVehicles', 'VehicleMaxParcels', 'VehicleTrunkPoints') then
        indexSettings()
    end
end)

function m.GetVehicleMaxWeight(modelHash, class)
    return maxWeightPerModel[modelHash] or maxWeightPerClass[class]
end

function m.GetVehicleModelMaxParcels(model)
    return maxParcelsPerModel[ujoaat(model)] or 0
end

function m.GetMileageWearTier(serviceMileage)
    local reachedTier = nil

    for _, tier in ipairs(CFG.MileageWearTiers or {}) do
        if (serviceMileage or 0.0) >= tier.km and (not reachedTier or tier.km > reachedTier.km) then
            reachedTier = tier
        end
    end

    return reachedTier
end

function m.GetMileageWearTierLevel(serviceMileage)
    local tiers = CFG.MileageWearTiers or {}
    local level = 0

    for _, tier in ipairs(tiers) do
        if (serviceMileage or 0.0) >= tier.km then
            level = level + 1
        end
    end

    return level, #tiers
end

function m.HasNonPhysicalTrunk(modelHash)
    return nonPhysicalTrunks[modelHash] == true
end

function m.GetTrunkPoint(modelHash)
    return trunkPointPerModel[modelHash]
end

function m.GetTrunkPointsReach()
    return trunkPointsReach
end