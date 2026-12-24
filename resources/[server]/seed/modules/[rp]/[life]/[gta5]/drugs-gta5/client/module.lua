--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

local properties = Modules.Get("properties-gta5")

local ERRORS <const> = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("drugs_err_plant_inside"),
    [0x3] = i18n("drugs_err_not_allowed_here"),
    [0x4] = i18n("drugs_err_no_space_buy"),
    [0x5] = i18n("drugs_err_not_enough_money"),
    [0x6] = i18n("drugs_err_water_ready"),
    [0x7] = i18n("drugs_err_already_watered"),
    [0x8] = i18n("drugs_err_not_ready"),
    [0x9] = i18n("drugs_err_property_full"),
    [0xA] = i18n("drugs_err_inventory_full"),
    [0xB] = i18n("drugs_err_not_now"),
    [0xC] = i18n("drugs_err_come_back_later"),
    [0xD] = i18n("drugs_err_nothing_to_sell"),
    [0xE] = i18n("drugs_err_no_permission"),
    [0xF] = i18n("drugs_err_no_coca_leaf"),
    [0x10] = i18n("drugs_err_bag_full"),
    [0x11] = i18n("drugs_err_need_solvent"),
    [0x12] = i18n("drugs_err_no_coca_paste"),
    [0x13] = i18n("drugs_err_no_ingredient"),
    [0x14] = i18n("not_enough_cops"),
    [0x15] = i18n("drugs_err_fridge_full"),
    [0x16] = i18n("drugs_err_cant_plant_seed")
}

function m.GetErrorMessage(errorCode)
    return ERRORS[errorCode]
end

function m.PlayDrugAnimation(playerPed, animDict, animName, duration, flags, speed)
    speed = speed or 8.0
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(playerPed, animDict, animName, speed, -1.0, duration, flags, 10, false, false, false)
    return freeAnimDict
end

function m.GetPropertySeeds()
    return properties?.currentProperty?.data?.seedPlants
end

function m.CanPlaceObjectInProperty(coords, property)
    local interiorId = GetInteriorAtCoords(coords.x, coords.y, coords.z)
    if interiorId == 0 then
        return false
    end

    if property.interiorCfg.linkedToInterior and not property.interiorCfg.useCustomBounds then
        local propertyManageCoords = property.interiorCfg.zones[properties.PropertyZone.MANAGE]
        if interiorId ~= GetInteriorAtCoords(propertyManageCoords.x, propertyManageCoords.y, propertyManageCoords.z) then
            return false
        end
    end

    local ped = GAME.GetClosestPed(coords)
    if ped ~= -1 and #(GetEntityCoords(ped) - coords) < 1.3 then
        return false
    end

    local object = GAME.GetClosestObject(coords, nil, function(entity)
        local checkedEntities = {}
        local targetEntity = entity

        while true do
            local entityAttachedTo = GetEntityAttachedTo(targetEntity)
            if entityAttachedTo == 0 or checkedEntities[entityAttachedTo] then
                return true
            end

            if GetEntityType(entityAttachedTo) == rageE.EntityType.Ped then
                return false
            end

            checkedEntities[targetEntity] = true
            targetEntity = entityAttachedTo
        end
    end)

    if object ~= -1 and #(GetEntityCoords(object) - coords) < 1.3 then
        return false
    end

    return true
end

function m.GetPropertyPlantedSeeds()
    local currentProperty = properties.currentProperty
    if not currentProperty then
        return nil
    end

    if not currentProperty.plantedSeeds then
        currentProperty.plantedSeeds = {
            plants = {},
            furnitures = {}
        }
    end

    return currentProperty.plantedSeeds
end
