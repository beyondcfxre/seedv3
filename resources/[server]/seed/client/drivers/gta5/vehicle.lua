--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

do
    local vehicleModTypesToggle = {
        [rageE.ModType.TOGGLE_NITROUS] = true,
        [rageE.ModType.TOGGLE_TURBO] = true,
        [rageE.ModType.TOGGLE_SUBWOOFER] = true,
        [rageE.ModType.TOGGLE_TYRE_SMOKE] = true,
        [rageE.ModType.TOGGLE_HYDRAULICS] = true,
        [rageE.ModType.TOGGLE_XENON_LIGHTS] = true
    }

    function GTA5.IsVehicleModAToggle(modType)
        return vehicleModTypesToggle[modType] ~= nil
    end
end

local MAX_DEFORM_ITERATIONS <const> = 50
local DEFORMATION_DAMAGE_THRESHOLD <const> = 0.05

local function getVehicleOffsetsForDeformation(vehicle)
    local min, max = GetModelDimensions(GetEntityModel(vehicle))
    local X = Utils.Math.Round((max.x - min.x) * 0.5, 2)
    local Y = Utils.Math.Round((max.y - min.y) * 0.5, 2)
    local Z = Utils.Math.Round((max.z - min.z) * 0.5, 2)
    local halfY = Utils.Math.Round(Y * 0.5, 2)

    return {
        vector3(-X, Y, 0.0), vector3(-X, Y, Z),
        vector3(0.0, Y, 0.0), vector3(0.0, Y, Z),
        vector3(X, Y, 0.0), vector3(X, Y, Z),
        vector3(-X, halfY, 0.0), vector3(-X, halfY, Z),
        vector3(0.0, halfY, 0.0), vector3(0.0, halfY, Z),
        vector3(X, halfY, 0.0), vector3(X, halfY, Z),
        vector3(-X, 0.0, 0.0), vector3(-X, 0.0, Z),
        vector3(0.0, 0.0, 0.0), vector3(0.0, 0.0, Z),
        vector3(X, 0.0, 0.0), vector3(X, 0.0, Z),
        vector3(-X, -halfY, 0.0), vector3(-X, -halfY, Z),
        vector3(0.0, -halfY, 0.0), vector3(0.0, -halfY, Z),
        vector3(X, -halfY, 0.0), vector3(X, -halfY, Z),
        vector3(-X, -Y, 0.0), vector3(-X, -Y, Z),
        vector3(0.0, -Y, 0.0), vector3(0.0, -Y, Z),
        vector3(X, -Y, 0.0), vector3(X, -Y, Z),
    }
end

function GTA5.GetVehicleDeformation(vehicle)
    local offsets = getVehicleOffsetsForDeformation(vehicle)
    local deformationPoints = {}

    for i = 1, #offsets do
        local offset = offsets[i]
        local dmg = math.floor(#(GetVehicleDeformationAtPos(vehicle, offset.x, offset.y, offset.z)) * 1000.0) / 1000.0
        if dmg > DEFORMATION_DAMAGE_THRESHOLD then
            deformationPoints[#deformationPoints + 1] = { offset, dmg }
        end
    end

    return deformationPoints
end

local function keepVehicleHealth(vehicle, engineHealth, bodyHealth, petrolTankHealth)
    if GetVehicleEngineHealth(vehicle) < engineHealth then
        SetVehicleEngineHealth(vehicle, engineHealth)
    end

    if GetVehicleBodyHealth(vehicle) < bodyHealth then
        SetVehicleBodyHealth(vehicle, bodyHealth)
    end

    if GetVehiclePetrolTankHealth(vehicle) < petrolTankHealth then
        SetVehiclePetrolTankHealth(vehicle, petrolTankHealth)
    end
end

function GTA5.SetVehicleDeformation(vehicle, deformationPoints, cb)
    Citizen.CreateThreadNow(function()
        local fDeformationDamageMult = GetVehicleHandlingFloat(vehicle, 'CHandlingData', 'fDeformationDamageMult')

        local damageMult = 20.0
        if fDeformationDamageMult <= 0.55 then
            damageMult = 1000.0
        elseif fDeformationDamageMult <= 0.65 then
            damageMult = 400.0
        elseif fDeformationDamageMult <= 0.75 then
            damageMult = 200.0
        end

        for i = 1, #deformationPoints do
            local def = deformationPoints[i]
            local firstDef = def[1]
            def[1] = vector3(firstDef.x, firstDef.y, firstDef.z)
        end

        local deform = true
        local iteration = 0

        while deform and iteration < MAX_DEFORM_ITERATIONS and DoesEntityExist(vehicle) do
            local engineHealth <const> = GetVehicleEngineHealth(vehicle)
            local bodyHealth <const> = GetVehicleBodyHealth(vehicle)
            local petrolTankHealth <const> = GetVehiclePetrolTankHealth(vehicle)

            deform = false

            for i = 1, #deformationPoints do
                local def = deformationPoints[i]

                local pos = def[1]

                if (#(GetVehicleDeformationAtPos(vehicle, pos.x, pos.y, pos.z)) < def[2]) then
                    SetVehicleDamage(vehicle, pos.x * 2.0, pos.y * 2.0, pos.z * 2.0, def[2] * damageMult, 1000.0, true)
                    keepVehicleHealth(vehicle, engineHealth, bodyHealth, petrolTankHealth)
                    deform = true
                end
            end

            iteration = iteration + 1
            Wait(100)

            if DoesEntityExist(vehicle) then
                keepVehicleHealth(vehicle, engineHealth, bodyHealth, petrolTankHealth)
            end
        end

        if cb and DoesEntityExist(vehicle) then
            cb()
        end
    end)
end

function GTA5.GetVehicleLiveries(vehicle)
    if GetVehicleModKit(vehicle) ~= 0 then
        SetVehicleModKit(vehicle, 0)
    end

    local nativeCount = GetVehicleLiveryCount(vehicle)
    local modCount = GetNumVehicleMods(vehicle, 48)
    local liveries = {}

    for index = 0, math.max(nativeCount, modCount) - 1 do
        local modKey = index < modCount and GetModTextLabel(vehicle, 48, index) or nil
        local label = modKey and GetLabelText(modKey) or nil

        if (not label or label == 'NULL') and index < nativeCount then
            label = GetLabelText(GetLiveryName(vehicle, index))
        end

        liveries[#liveries + 1] = { index = index, label = label ~= 'NULL' and label or nil }
    end

    return liveries
end
