--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

local function isArray(value)
    local count = 0

    for key in pairs(value) do
        count = count + 1

        if type(key) ~= 'number' then
            return false
        end
    end

    for i = 1, count do
        if value[i] == nil then
            return false
        end
    end

    return true
end

function m.MigrateOldAddonVehicles(character)
    if not character then
        return false
    end

    local vehicles = character.vehicles

    if vehicles == nil then
        character.vehicles = {}
        return false
    end

    if type(vehicles) ~= 'table' then
        character.legacyAddonVehicles = vehicles
        character.vehicles = {}
        return true
    end

    if next(vehicles) ~= nil and not isArray(vehicles) and character.legacyAddonVehicles == nil then
        character.legacyAddonVehicles = vehicles
        character.vehicles = {}

        IO.Debug(('characters: moved old addon vehicles of %s aside'):format(character.id))
        return true
    end

    return false
end

function m.ClearLegacyAddonVehicles(character)
    if character then
        character.legacyAddonVehicles = nil
        SEED.SaveCharacter(character)
    end
end
