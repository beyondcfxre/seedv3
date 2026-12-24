--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local Interval = {}
Interval.__index = Interval

function Interval:toggle(enabled)
    enabled = enabled == nil or enabled == true

    if self.enabled == enabled then
        return
    end

    self.enabled = enabled

    if not enabled then
        if self.run then
            self.run = nil

            if self.onStop then
                self:onStop()
            end
        end

        return
    end

    local run <const> = {}
    self.run = run

    Citizen.CreateThreadNow(function()
        if self.onStart then
            self:onStart()
        end

        while self.run == run do
            self:handler()
            Wait(self.interval)
        end
    end)
end

function Interval:remove()
    self.run = nil
end

m.interval = {}

function m.interval.new(handler, interval, enabled)
    local self <const> = setmetatable({ handler = handler, interval = interval or 0 }, Interval)

    self:toggle(enabled)

    return self
end
