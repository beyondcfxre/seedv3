--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ServerTable = {}

function ServerTable.DeepCopy(value, seen)
    if type(value) ~= 'table' then
        return value
    end

    seen = seen or {}
    if seen[value] then
        return seen[value]
    end

    local copy = {}
    seen[value] = copy

    for key, entry in pairs(value) do
        copy[ServerTable.DeepCopy(key, seen)] = ServerTable.DeepCopy(entry, seen)
    end

    return setmetatable(copy, getmetatable(value))
end

function ServerTable.ApplyPatch(target, patch)
    for key, value in pairs(patch) do
        if type(value) == 'table' and type(target[key]) == 'table' then
            ServerTable.ApplyPatch(target[key], value)
        else
            target[key] = value
        end
    end

    return target
end

function ServerTable.Unique(list)
    local seen, unique = {}, {}

    for i = 1, #list do
        local value = list[i]

        if not seen[value] then
            seen[value] = true
            unique[#unique + 1] = value
        end
    end

    return unique
end

function ServerTable.First(list, predicate)
    for i = 1, #list do
        if predicate(list[i]) then
            return list[i]
        end
    end

    return nil
end

function ServerTable.Shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end

    return list
end

function ServerTable.Compact(value)
    local compact = {}

    for key, entry in pairs(value) do
        if entry ~= nil and entry ~= '' then
            compact[key] = entry
        end
    end

    return compact
end
