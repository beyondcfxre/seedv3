--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local addonStreetsList = {}
local addonStreetNames = {}

function SEED.GetStreetNameAtCoord(coords)
    for i = 1, #addonStreetsList do
        local addonStreet = addonStreetsList[i]

        if addonStreet.priority >= 0 then
            break
        end

        if addonStreet.isAt(coords) then
            return addonStreet.streetNameHash
        end
    end

    local streetNameHash, crossingRoad = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    if streetNameHash ~= 0 then
        return streetNameHash, crossingRoad
    end

    for i = #addonStreetsList, 1, -1 do
        local addonStreet = addonStreetsList[i]

        if addonStreet.priority < 0 then
            break
        end

        if addonStreet.isAt(coords) then
            return addonStreet.streetNameHash
        end
    end

    return streetNameHash, crossingRoad
end

function SEED.GetStreetNameFromHashKey(streetNameHash)
    local streetName = addonStreetNames[streetNameHash]
    if streetName then
        return streetName
    end

    return GetStreetNameFromHashKey(streetNameHash)
end

function SEED.GetStreetLabelAtCoord(coords)
    return SEED.GetStreetNameFromHashKey(SEED.GetStreetNameAtCoord(coords))
end

function SEED.RegisterStreet(streetNameHash, streetName, isAt, priority)
    if addonStreetNames[streetNameHash] then
        SEED.UnregisterStreet(streetNameHash)
    end

    addonStreetsList[#addonStreetsList + 1] = {
        streetNameHash = streetNameHash,
        isAt = isAt,
        priority = priority or 0
    }

    addonStreetNames[streetNameHash] = streetName

    table.sort(addonStreetsList, function(a, b)
        if a.priority == b.priority then
            return a.streetNameHash < b.streetNameHash
        end

        return a.priority < b.priority
    end)
end

function SEED.UnregisterStreet(streetNameHash)
    for i = 1, #addonStreetsList do
        if addonStreetsList[i].streetNameHash == streetNameHash then
            table.remove(addonStreetsList, i)
            break
        end
    end

    addonStreetNames[streetNameHash] = nil
end

if DEV then
    function TEST_REGISTER_STREET()
        SEED.RegisterStreet(`TEST_CITY_1`, 'City 1', function(_) return false end, -100)
        SEED.RegisterStreet(`TEST_CITY_2`, 'City 2', function(_) return false end)
        SEED.RegisterStreet(`TEST_CITY_3`, 'City 3', function(_) return true end, 100)

        assert(addonStreetsList[1].streetNameHash == `TEST_CITY_1`)
        assert(addonStreetsList[2].streetNameHash == `TEST_CITY_2`)
        assert(addonStreetsList[3].streetNameHash == `TEST_CITY_3`)

        SEED.UnregisterStreet(`TEST_CITY_1`)

        assert(addonStreetsList[1].streetNameHash == `TEST_CITY_2`)
        assert(addonStreetsList[2].streetNameHash == `TEST_CITY_3`)

        SEED.UnregisterStreet(`TEST_CITY_2`)
        SEED.UnregisterStreet(`TEST_CITY_3`)

        print('TEST_REGISTER_STREET passed')
    end
end
