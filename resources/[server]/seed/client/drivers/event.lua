--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

do
    local StackData = {}
    local __instance = {
        __index = StackData,
        __call = function()
            return "StackData"
        end
    }

    function StackData.New(stack)
        return setmetatable({
            position = 1,
            stack = stack
        }, __instance)
    end

    function StackData:Read(c, raw)
        c = c or 1

        if c == 1 then
            local v = self.stack[self.position]
            self.position += 1
            return v
        elseif c > 1 then
            local v = {}

            for i = 1, c do
                v[#v + 1] = self.stack[self.position]
                self.position += 1
            end

            if raw then
                return v
            else
                return table.unpack(v)
            end
        end
    end

    function StackData:ReadFloat(c)
        c = c or 1
        local v = self:Read(c, true)

        if c == 1 then
            return string.unpack('f', string.pack('j', v))
        elseif c > 1 then
            for i = 1, c do
                v[i] = string.unpack('f', string.pack('j', v[i]))
            end

            return table.unpack(v)
        end
    end

    function StackData:ReadBool()
        return self:Read(1) == 1
    end

    function StackData:Skip(c)
        self.position += c or 1
        return self
    end

    SEED.StackData = StackData
end
