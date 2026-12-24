--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local OCCUPANTS <const> = {
    VACANT = 1,
    TENANT = 2,
    OWNER = 3
}

local RENT_STATES <const> = {
    ALL = 1,
    UP_TO_DATE = 2,
    EXPIRED = 3
}

local SORT_ORDERS <const> = {
    ASCENDING = 1,
    DESCENDING = 2
}

local function getOccupant(property)
    if not property.hasHolder then
        return OCCUPANTS.VACANT
    end

    if property.readableExpirationDate then
        return OCCUPANTS.TENANT
    end

    return OCCUPANTS.OWNER
end

local function getAddressSortKey(property)
    local address = string.lower(property.extra.rpId or "")
    local number, street = address:match("^(%d+)(.*)$")

    street = (street or address):gsub("^[^%a]+", ""):gsub("[^%w]+$", "")

    return street, tonumber(number) or 0, address
end

local function isAddressBefore(propertyA, propertyB)
    local streetA, numberA, addressA = getAddressSortKey(propertyA)
    local streetB, numberB, addressB = getAddressSortKey(propertyB)

    if streetA ~= streetB then
        return streetA < streetB
    end

    if numberA ~= numberB then
        return numberA < numberB
    end

    return addressA < addressB
end

local PropertyFilters = {}
PropertyFilters.__index = PropertyFilters

function PropertyFilters:Reset()
    self.search = nil
    self.typeIndex = 1
    self.occupantIndex = 1
    self.rentState = RENT_STATES.ALL
    self.sortOrder = SORT_ORDERS.ASCENDING
end

local OCCUPANT_LABEL_KEYS <const> = {
    [OCCUPANTS.VACANT] = "vacant",
    [OCCUPANTS.TENANT] = "roommmate",
    [OCCUPANTS.OWNER] = "owner"
}

function PropertyFilters:GetRightText(property)
    local rightText = i18nU(OCCUPANT_LABEL_KEYS[getOccupant(property)])

    if property.expired then
        rightText = ("[%s] %s"):format(i18nU("expired_property"), rightText)
    end

    return rightText
end

function PropertyFilters:AddItems(menu, onChange)
    menu:AddInput(i18n("search_property"), self.search, self.searchPlaceholder or i18n("layouts.words.name")):SetIcon("search"):on("inputChange", function(value)
        self.search = value ~= "" and string.lower(value) or nil

        onChange()
    end)

    menu:AddSeparator()

    local typeLabels = { i18nU("all") }

    for i = 1, #self.types do
        typeLabels[i + 1] = m.PropertyTypeLabels[self.types[i]]
    end

    menu:AddList(i18n("layouts.words.type"), typeLabels, nil, self.typeIndex):SetIcon("house"):on("listChange", function(listIndex)
        self.typeIndex = listIndex

        onChange()
    end)

    local occupantLabels = { i18nU("all") }

    for i = 1, #self.occupants do
        occupantLabels[i + 1] = i18nU(OCCUPANT_LABEL_KEYS[self.occupants[i]])
    end

    menu:AddList(i18n("layouts.words.status"), occupantLabels, nil, self.occupantIndex):SetIcon("user-round"):on("listChange", function(listIndex)
        self.occupantIndex = listIndex

        onChange()
    end)

    local rentLabels = { i18nU("all"), i18n("realestate_rent_up_to_date"), i18nU("expired_property") }

    menu:AddList(i18n("realestate_filter_rent"), rentLabels, nil, self.rentState):SetIcon("clock"):on("listChange", function(listIndex)
        self.rentState = listIndex

        onChange()
    end)

    local sortOrderLabels = { i18n("realestate_sort_ascending"), i18n("realestate_sort_descending") }

    menu:AddList(i18n("layouts.words.order"), sortOrderLabels, nil, self.sortOrder):SetIcon("arrow-up-down"):on("listChange", function(listIndex)
        self.sortOrder = listIndex

        onChange()
    end)
end

function PropertyFilters:IsShown(property)
    if self.search
        and not string.find(string.lower(property.extra.rpId or ""), self.search, 1, true)
        and not string.find(string.lower(property.holderName or ""), self.search, 1, true)
        and not string.find(string.lower(tostring(property.id or "")), self.search, 1, true) then
        return false
    end

    if self.typeIndex ~= 1 and property.type ~= self.types[self.typeIndex - 1] then
        return false
    end

    if self.occupantIndex ~= 1 and getOccupant(property) ~= self.occupants[self.occupantIndex - 1] then
        return false
    end

    return self.rentState == RENT_STATES.ALL or (property.expired == true) == (self.rentState == RENT_STATES.EXPIRED)
end

function PropertyFilters:Apply(propertiesList, isEligible)
    local shownProperties = {}

    for i = 1, #propertiesList do
        local property = propertiesList[i]

        if (not isEligible or isEligible(property)) and self:IsShown(property) then
            shownProperties[#shownProperties + 1] = property
        end
    end

    table.sort(shownProperties, function(propertyA, propertyB)
        if self.sortOrder == SORT_ORDERS.DESCENDING then
            return isAddressBefore(propertyB, propertyA)
        end

        return isAddressBefore(propertyA, propertyB)
    end)

    return shownProperties
end

function m.CreatePropertyFilters(withVacant, excludedType, searchPlaceholder)
    local filters = setmetatable({ types = {}, occupants = {}, searchPlaceholder = searchPlaceholder }, PropertyFilters)

    for _, propertyType in pairs(m.PropertyType) do
        if propertyType ~= excludedType then
            filters.types[#filters.types + 1] = propertyType
        end
    end

    table.sort(filters.types)

    if withVacant then
        filters.occupants[1] = OCCUPANTS.VACANT
    end

    filters.occupants[#filters.occupants + 1] = OCCUPANTS.TENANT
    filters.occupants[#filters.occupants + 1] = OCCUPANTS.OWNER

    filters:Reset()

    return filters
end
