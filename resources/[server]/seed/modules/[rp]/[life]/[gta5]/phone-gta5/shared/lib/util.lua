--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local util = {}

function util.GenerateString(length)
    local chars = {}

    for i = 1, length or 15 do
        if math.random(1, 2) == 1 then
            local char = string.char(math.random(97, 122))

            chars[i] = math.random(1, 2) == 1 and char:upper() or char
        else
            chars[i] = tostring(math.random(1, 9))
        end
    end

    return table.concat(chars)
end

function util.GenerateId(_collection, _field)
    return util.GenerateString(9)
end

function util.dateMs(s)
    local y, mo, d = tostring(s):match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')

    if not y then
        return nil
    end

    y, mo, d = tonumber(y), tonumber(mo), tonumber(d)

    local t <const> = os.time({ year = y, month = mo, day = d, hour = 0 })
    local back <const> = os.date('*t', t)

    if back.year ~= y or back.month ~= mo or back.day ~= d then
        return nil
    end

    return t * 1000.0
end

local function formatOne(number)
    if type(number) ~= 'string' then
        return ''
    end

    local format <const> = m:CFG().PhoneNumber.Format
    local digits = number:gsub('%D', '')
    local result = {}
    local i = 1

    while i <= #format do
        local char <const> = format:sub(i, i)

        if char == '{' then
            local close <const> = format:find('}', i + 1, true) or #format + 1
            local count <const> = tonumber(format:sub(i + 1, close - 1))

            result[#result + 1] = digits:sub(1, count)
            digits = digits:sub(count + 1)
            i = close + 1
        else
            result[#result + 1] = char
            i = i + 1
        end
    end

    return table.concat(result)
end

function util.FormatNumber(number)
    if type(number) ~= 'table' then
        return formatOne(number)
    end

    local formatted = {}

    for i = 1, #number do
        formatted[i] = formatOne(number[i])
    end

    return formatted
end

function util.decodeMaybe(value)
    if type(value) == 'table' then
        return value
    end

    if type(value) ~= 'string' then
        return nil
    end

    local ok <const>, decoded <const> = pcall(json.decode, value)

    return ok and type(decoded) == 'table' and decoded or nil
end

function util.bool(value)
    return value == true or value == 1
end

function util.deep_clone(value)
    if type(value) ~= 'table' then
        return value
    end

    local copy = {}

    for k, v in pairs(value) do
        copy[k] = util.deep_clone(v)
    end

    return copy
end

function util.contains(list, value)
    for i = 1, #list do
        if list[i] == value then
            return true, i
        end
    end

    return false
end

function util.clamp(value, min, max)
    if value < min then
        return min
    elseif value > max then
        return max
    end

    return value
end

function util.round(value, decimals)
    if type(value) ~= 'number' then
        return 0
    end

    if type(decimals) ~= 'number' then
        return math.floor(value + 0.5)
    end

    local mult <const> = 10 ^ decimals

    return math.floor(value * mult + 0.5) / mult
end

function util.LimitStringLength(text, length)
    local chars <const> = utf8.len(text)

    if (chars or #text) > length then
        local stop <const> = chars and utf8.offset(text, length - 2)

        return (stop and text:sub(1, stop - 1) or text:sub(1, length - 3)) .. '...'
    end

    return text
end

m.util = util
m.impl.FormatNumber = util.FormatNumber
