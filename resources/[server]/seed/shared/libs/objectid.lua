--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ObjectId = {}
local __instance = {
    __index = ObjectId,
    __type = "ObjectId"
}

function ObjectId.New(inputId)
    assert(inputId:len() == 24, "ObjectId must be 12 bytes long")

    local self = setmetatable({}, __instance)

    self.id = DataView.BufferFromHex(inputId)
    self.__id = inputId

    return self
end

function ObjectId.IsValid(id)
    if type(id) ~= 'string' then return false end
    if string.len(id) ~= 24 then return false end

    return true
end

function ObjectId.ToBytes(id)
    if type(id) ~= 'string' or string.len(id) ~= 24 or id:find('%X') then
        return nil
    end

    return string.pack('>I4I4I4', tonumber(id:sub(1, 8), 16), tonumber(id:sub(9, 16), 16), tonumber(id:sub(17, 24), 16))
end

local BYTES_TO_HEX_FMT <const> = ('%02x'):rep(12)

function ObjectId.FromBytes(bytes)
    if type(bytes) ~= 'string' or string.len(bytes) ~= 12 then
        return nil
    end

    return BYTES_TO_HEX_FMT:format(bytes:byte(1, 12))
end

function ObjectId.FromTimestamp(timestamp)
    local hexSeconds = string.format("%08x", timestamp)
    return ObjectId.New(hexSeconds .. "0000000000000000")
end

function ObjectId.FromTimestampToHexString(timestamp)
    local hexSeconds = string.format("%08x", timestamp)
    return hexSeconds .. "0000000000000000"
end

function ObjectId:toHexString()
    return self.__id
end

function ObjectId:toString(encoding)
    return self:toHexString()
end

function ObjectId:toJSON()
    return self:toHexString()
end

function ObjectId:getTimestamp()
    return self.id:GetUint32(0, true)
end

setmetatable(ObjectId, {
    __call = function(self, ...)
        return ObjectId.New(...)
    end
})