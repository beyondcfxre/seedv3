--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Collection = {}
local __instance = {
    __index = Collection,
    __type = "Collection"
}

setmetatable(Collection, {
    __call = function(cls, ...)
        return cls.New(...)
    end
})

function Collection.New(entries)
    local self = setmetatable({}, __instance)

    entries = entries or {}
    local count = #entries

    local valuesByKey = {}
    local indexByKey = {}
    local keys = {}
    local values = {}
    local size = 0

    for i = 1, count do
        local entry = entries[i]
        local key, value = entry[1], entry[2]

        local index = indexByKey[key]

        if index then
            entries[index][2] = value
            values[index] = value
        else
            size = size + 1

            indexByKey[key] = size
            keys[size] = key
            values[size] = value
            entries[size] = entry
        end

        valuesByKey[key] = value
    end

    for i = size + 1, count do
        entries[i] = nil
    end

    self.__entries = entries
    self.size = size

    self.__valuesByKey = valuesByKey
    self.__indexByKey = indexByKey
    self.__keys = keys
    self.__values = values

    return self
end

function Collection:clear()
    table.wipe(self.__entries)
    self.size = 0

    table.wipe(self.__valuesByKey)
    table.wipe(self.__indexByKey)
    table.wipe(self.__keys)
    table.wipe(self.__values)
end

function Collection:delete(key)
    local __indexByKey = self.__indexByKey
    local index = __indexByKey[key]

    if index == nil then
        return false
    end

    local oldSize = self.size
    local __entries = self.__entries
    local __keys = self.__keys
    local __values = self.__values

    if index ~= oldSize then
        local movedKey = __keys[oldSize]

        __entries[index] = __entries[oldSize]
        __keys[index] = movedKey
        __values[index] = __values[oldSize]

        __indexByKey[movedKey] = index
    end

    __entries[oldSize] = nil
    __keys[oldSize] = nil
    __values[oldSize] = nil

    __indexByKey[key] = nil
    self.__valuesByKey[key] = nil
    self.size = oldSize - 1

    return true
end

function Collection:deleteMany(keys)
    local keysSize = #keys
    if keysSize == 0 then
        return false
    end

    local __indexByKey = self.__indexByKey
    local __valuesByKey = self.__valuesByKey
    local __entries = self.__entries
    local __keys = self.__keys
    local __values = self.__values

    local size = self.size
    local deleted = false

    for i = 1, keysSize do
        local key = keys[i]
        local index = __indexByKey[key]

        if index ~= nil then
            if index ~= size then
                local movedKey = __keys[size]

                __entries[index] = __entries[size]
                __keys[index] = movedKey
                __values[index] = __values[size]

                __indexByKey[movedKey] = index
            end

            __entries[size] = nil
            __keys[size] = nil
            __values[size] = nil

            __indexByKey[key] = nil
            __valuesByKey[key] = nil

            size = size - 1
            deleted = true
        end
    end

    self.size = size

    return deleted
end

function Collection:entries()
    return self.__entries
end

function Collection:get(key)
    return self.__valuesByKey[key]
end

function Collection:has(key)
    return self.__indexByKey[key] ~= nil
end

function Collection:keys()
    return self.__keys
end

function Collection:set(key, value)
    local index = self.__indexByKey[key]

    if index then
        self.__entries[index][2] = value
        self.__values[index] = value
    else
        index = self.size + 1

        self.__entries[index] = { key, value }

        self.__indexByKey[key] = index
        self.__keys[index] = key
        self.__values[index] = value

        self.size = index
    end

    self.__valuesByKey[key] = value
end

function Collection:values()
    return self.__values
end

function Collection:at(index)
    return self.__values[index]
end

function Collection:keyAt(index)
    return self.__keys[index]
end

if DEV then
    function Collection:__debug()
        return ('[%u], entries: %s, valuesByKey: %s, indexByKey: %s, keys: %s, values: %s'):format(
            self.size,
            Utils.StringSerializer(self.__entries),
            Utils.StringSerializer(self.__valuesByKey),
            Utils.StringSerializer(self.__indexByKey),
            Utils.StringSerializer(self.__keys),
            Utils.StringSerializer(self.__values)
        )
    end
else
    function Collection:__debug()
        return ""
    end
end