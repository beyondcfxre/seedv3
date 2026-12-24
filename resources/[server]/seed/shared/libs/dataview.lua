--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if string.blob_unpack then

    DataView = setmetatable({
        EndBig = ">",
        EndLittle = "<",
        Types = {
            Int8 = { code = "i1" },
            Uint8 = { code = "I1" },
            Int16 = { code = "i2" },
            Uint16 = { code = "I2" },
            Int32 = { code = "i4" },
            Uint32 = { code = "I4" },
            Int64 = { code = "i8" },
            Uint64 = { code = "I8" },
            Float32 = { code = "f", size = 4 },
            Float64 = { code = "d", size = 8 },

            LuaInt = { code = "j" },
            UluaInt = { code = "J" },
            LuaNum = { code = "n" },
            String = { code = "z", size = -1, },
        },

        FixedTypes = {
            String = { code = "c" },
            Int = { code = "i" },
            Uint = { code = "I" },
        },
    }, {
        __call = function(_, length)
            return DataView.ArrayBuffer(length)
        end
    })
    DataView.__index = DataView

    function DataView.ArrayBuffer(length)
        return setmetatable({
            blob = string.blob(length),
            length = length,
            offset = 1,
            cangrow = true,
        }, DataView)
    end

    function DataView.Wrap(blob)
        return setmetatable({
            blob = blob,
            length = blob:len(),
            offset = 1,
            cangrow = true,
        }, DataView)
    end

    function DataView:Buffer()
        return self.blob
    end
    function DataView:ByteLength()
        return self.length
    end
    function DataView:ByteOffset()
        return self.offset
    end
    function DataView:SubView(offset, length)
        return setmetatable({
            blob = self.blob,
            length = length or self.length,
            offset = 1 + offset,
            cangrow = false,
        }, DataView)
    end

    local function ef(big)
        return (big and DataView.EndBig) or DataView.EndLittle
    end

    local function packblob(self, offset, value, code)
        local packed = self.blob:blob_pack(offset, code, value)
        if self.cangrow or packed == self.blob then
            self.blob = packed
            self.length = packed:len()
            return true
        else
            return false
        end
    end

    for label, datatype in pairs(DataView.Types) do
        if not datatype.size then
            datatype.size = string.packsize(datatype.code)
        elseif datatype.size >= 0 and string.packsize(datatype.code) ~= datatype.size then
            local msg = "Pack size of %s (%d) does not match cached length: (%d)"
            error(msg:format(label, string.packsize(datatype.code), datatype.size))
            return nil
        end

        DataView["Get" .. label] = function(self, offset, endian)
            offset = offset or 0
            if offset >= 0 then
                local o = self.offset + offset
                local v, _ = self.blob:blob_unpack(o, ef(endian) .. datatype.code)
                return v
            end
            return nil
        end

        DataView["Set" .. label] = function(self, offset, value, endian)
            if offset >= 0 and value then
                local o = self.offset + offset
                local v_size = (datatype.size < 0 and value:len()) or datatype.size
                if self.cangrow or ((o + (v_size - 1)) <= self.length) then
                    if not packblob(self, o, value, ef(endian) .. datatype.code) then
                        error("cannot grow subview")
                    end
                else
                    error("cannot grow dataview")
                end
            end
            return self
        end
    end

    for label, datatype in pairs(DataView.FixedTypes) do
        datatype.size = -1

        DataView["GetFixed" .. label] = function(self, offset, typelen, endian)
            if offset >= 0 then
                local o = self.offset + offset
                if (o + (typelen - 1)) <= self.length then
                    local code = ef(endian) .. "c" .. tostring(typelen)
                    local v, _ = self.blob:blob_unpack(o, code)
                    return v
                end
            end
            return nil
        end

        DataView["SetFixed" .. label] = function(self, offset, typelen, value, endian)
            if offset >= 0 and value then
                local o = self.offset + offset
                if self.cangrow or ((o + (typelen - 1)) <= self.length) then
                    local code = ef(endian) .. "c" .. tostring(typelen)
                    if not packblob(self, o, value, code) then
                        error("cannot grow subview")
                    end
                else
                    error("cannot grow dataview")
                end
            end
            return self
        end
    end

else

    local _strblob = string.blob or function(length)
        return string.rep("\0", math.max(40 + 1, length))
    end

    DataView = setmetatable({
        EndBig = ">",
        EndLittle = "<",
        Types = {
            Int8 = { code = "i1", size = 1 },
            Uint8 = { code = "I1", size = 1 },
            Int16 = { code = "i2", size = 2 },
            Uint16 = { code = "I2", size = 2 },
            Int32 = { code = "i4", size = 4 },
            Uint32 = { code = "I4", size = 4 },
            Int64 = { code = "i8", size = 8 },
            Uint64 = { code = "I8", size = 8 },

            LuaInt = { code = "j", size = 8 },
            UluaInt = { code = "J", size = 8 },
            LuaNum = { code = "n", size = 8 },
            Float32 = { code = "f", size = 4 },
            Float64 = { code = "d", size = 8 },
            String = { code = "z", size = -1, },
        },
        FixedTypes = {
            String = { code = "c", size = -1, },
            Int = { code = "i", size = -1, },
            Uint = { code = "I", size = -1, },
        }
    }, {
        __call = function(_, length)
            return DataView.ArrayBuffer(length)
        end
    })
    DataView.__index = DataView

    local function _ib(o, l, t)
        return ((t.size < 0 and true) or (o + (t.size - 1) <= l))
    end
    local function _ef(big)
        return (big and DataView.EndBig) or DataView.EndLittle
    end

    local SetFixed

    function DataView.ArrayBuffer(length)
        return setmetatable({
            offset = 1, length = length, blob = _strblob(length)
        }, DataView)
    end

    function DataView.Wrap(blob)
        return setmetatable({
            offset = 1, blob = blob, length = blob:len(),
        }, DataView)
    end

    function DataView:Buffer()
        return self.blob
    end
    function DataView:ByteLength()
        return self.length
    end
    function DataView:ByteOffset()
        return self.offset
    end
    function DataView:SubView(offset)
        return setmetatable({
            offset = offset, blob = self.blob, length = self.length,
        }, DataView)
    end

    for label, datatype in pairs(DataView.Types) do
        DataView["Get" .. label] = function(self, offset, endian)
            local o = self.offset + offset
            if _ib(o, self.length, datatype) then
                local v, _ = string.unpack(_ef(endian) .. datatype.code, self.blob, o)
                return v
            end
            return nil
        end

        DataView["Set" .. label] = function(self, offset, value, endian)
            local o = self.offset + offset
            if _ib(o, self.length, datatype) then
                return SetFixed(self, o, value, _ef(endian) .. datatype.code)
            end
            return self
        end

        if datatype.size >= 0 and string.packsize(datatype.code) ~= datatype.size then
            local msg = "Pack size of %s (%d) does not match cached length: (%d)"
            error(msg:format(label, string.packsize(fmt[#fmt]), datatype.size))
            return nil
        end
    end

    for label, datatype in pairs(DataView.FixedTypes) do
        DataView["GetFixed" .. label] = function(self, offset, typelen, endian)
            local o = self.offset + offset
            if o + (typelen - 1) <= self.length then
                local code = _ef(endian) .. "c" .. tostring(typelen)
                local v, _ = string.unpack(code, self.blob, o)
                if type(v) == "string" then
                    v = string.gsub(v, "\0", "")
                end
                return v
            end
            return nil
        end

        DataView["SetFixed" .. label] = function(self, offset, typelen, value, endian)
            local o = self.offset + offset
            if o + (typelen - 1) <= self.length then
                local code = _ef(endian) .. "c" .. tostring(typelen)
                return SetFixed(self, o, value, code)
            end
            return self
        end
    end

    SetFixed = function(self, offset, value, code)
        local fmt = { }
        local values = { }

        if self.offset < offset then
            local size = offset - self.offset
            fmt[#fmt + 1] = "c" .. tostring(size)
            values[#values + 1] = self.blob:sub(self.offset, size)
        end

        fmt[#fmt + 1] = code
        values[#values + 1] = value

        local ps = string.packsize(fmt[#fmt])
        if (offset + ps) <= self.length then
            local newoff = offset + ps
            local size = self.length - newoff + 1

            fmt[#fmt + 1] = "c" .. tostring(size)
            values[#values + 1] = self.blob:sub(newoff, self.length)
        end

        self.blob = string.pack(table.concat(fmt, ""), table.unpack(values))
        self.length = self.blob:len()
        return self
    end

end

local unhexTable = { -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     0, 1, 2, 3, 4, 5, 6, 7, 8, 9, -1, -1, -1, -1, -1, -1,
                     -1, 10, 11, 12, 13, 14, 15, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, 10, 11, 12, 13, 14, 15, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
                     -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
}

local function getByteAtPos(s, i)
    return string.byte(s, i + 1, i + 1) or 0
end

local function hexDecode(buf, bufLen, s, sLen)
    local i = 0

    while i < bufLen and i * 2 + 1 < sLen do
        local a = unhexTable[getByteAtPos(s, i * 2 + 0) + 1]
        local b = unhexTable[getByteAtPos(s, i * 2 + 1) + 1]

        if ~a == 0 or ~b == 0 then
            return i
        end

        buf:SetUint8(i, (a << 4) | b)
        i = i + 1
    end

    return i
end

function DataView.BufferFromHex(hexStr)
    local hexStrLen = string.len(hexStr)
    local bufLen = hexStrLen >> 1
    local buf = DataView.ArrayBuffer(bufLen)
    local nbytes = hexDecode(buf, bufLen, hexStr, hexStrLen)
    return buf
end