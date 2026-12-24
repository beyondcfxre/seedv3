--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('realestate')
local CFG = s:Get('cfg')

local properties = Modules.Get('properties-gta5')

local eco = Modules.Get('economy')

local function getPropertyTypePrice(propertyType)
    for key, entry in pairs(CFG.PropertiesTypesPrices or {}) do
        if type(entry) == 'table' then
            if tonumber(entry.type) == propertyType then
                return tonumber(entry.price) or 0
            end
        elseif key == propertyType then
            return tonumber(entry) or 0
        end
    end

    return 0
end

local function getBuilderBasePrice(propertyType, interiorId)
    local price = getPropertyTypePrice(propertyType)

    if propertyType ~= properties.PropertyType.BUILDING then
        local interior = properties.GetInteriorCfg(interiorId)
        price = price + (interior and interior.price or 0)
    end

    return price
end

local function getLinkedGarageInteriorId(property)
    if property.GetLinkedGarage then
        local garage = property:GetLinkedGarage()
        return garage and garage.extra.interiorId or nil
    end

    return property.extra.garageInteriorId
end

function m.GetPriceFromPropertyBuilder(propertyBuilder)
    if DEV then
        return 0
    end

    local price = getBuilderBasePrice(propertyBuilder.type, propertyBuilder.interiorId)
    local garage = properties.CanHaveGarage(propertyBuilder.type) and propertyBuilder.garage

    if garage and garage.interiorId then
        price = price + getBuilderBasePrice(properties.PropertyType.GARAGE, garage.interiorId)
    end

    return eco.SA(price, eco.AT.MIXED)
end

function m.GetGaragePrice(interiorId)
    if DEV then
        return 0
    end

    return eco.SA(getBuilderBasePrice(properties.PropertyType.GARAGE, interiorId), eco.AT.MIXED)
end

function m.GetPropertyPrice(property)
    local garageInteriorId = getLinkedGarageInteriorId(property)

    return m.GetPriceFromPropertyBuilder({
        type = property.type,
        interiorId = property.extra.interiorId,
        garage = garageInteriorId and { interiorId = garageInteriorId } or nil
    })
end

local function getRentalPricePerDays(propertyType, interiorId)
    local interior = properties.GetInteriorCfg(interiorId)
    local rentPrice = interior and interior.rentPrice
    if rentPrice then
        return eco.SA(rentPrice, eco.AT.MIXED)
    end

    return Utils.Math.Round(m.GetPriceFromPropertyBuilder({ type = propertyType, interiorId = interiorId }) / 120)
end

function m.GetPropertyRentalPricePerDays(property)
    local rent = getRentalPricePerDays(property.type, property.extra.interiorId)
    local garageInteriorId = getLinkedGarageInteriorId(property)

    if garageInteriorId then
        rent = rent + getRentalPricePerDays(properties.PropertyType.GARAGE, garageInteriorId)
    end

    return rent
end

function m.GetApartmentNumber(property)
    return tonumber((property.extra.rpId or ''):match('^(%d+)%s+%-%s'))
end