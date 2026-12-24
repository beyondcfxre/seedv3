--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')
m.core = m.core or {}

local Validate = {}
m.core.validate = Validate

local ownSources = {}

function Validate.Own()
    local info = debug.getinfo(2, 'S')

    if info then
        ownSources[info.source] = true
    end
end

Validate.Own()

local function userLevel()
    local level = 3

    while true do
        local info = debug.getinfo(level, 'S')

        if not info then
            return 2
        end

        if not ownSources[info.source] then
            return level
        end

        level = level + 1
    end
end

function Validate.Fail(fmt, ...)
    local message = 'target: ' .. (select('#', ...) > 0 and fmt:format(...) or fmt)

    error(message, userLevel() - 1)
end

function Validate.Type(value, expected, name)
    if type(value) ~= expected then
        Validate.Fail('%s must be a %s, got %s', name, expected, type(value))
    end
end

function Validate.Positive(value, name)
    if type(value) ~= 'number' or value <= 0 then
        Validate.Fail('%s must be a positive number, got %s', name, tostring(value))
    end
end

function Validate.OneOf(value, allowed, name)
    for i = 1, #allowed do
        if allowed[i] == value then
            return
        end
    end

    Validate.Fail('%s must be one of %s, got %s', name, table.concat(allowed, ', '), tostring(value))
end

function Validate.Keys(options, allowed, where)
    local count = #allowed

    for key in pairs(options) do
        local known = false

        for i = 1, count do
            if allowed[i] == key then
                known = true
                break
            end
        end

        if not known then
            Validate.Fail("%s: unknown option '%s'. Allowed: %s", where, tostring(key), table.concat(allowed, ', '))
        end
    end
end

function Validate.Point(value, name)
    local kind = type(value)

    if (kind ~= 'table' and kind ~= 'vector3' and kind ~= 'vector4') or type(value.x) ~= 'number' or type(value.y) ~= 'number' or type(value.z) ~= 'number' then
        Validate.Fail('%s must be a vector3 (or a table with x, y and z), got %s', name, kind)
    end
end
