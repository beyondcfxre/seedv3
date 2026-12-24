--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('economy')

local Stock = {}
local __instance = {
    __index = Stock,
    __type = "Stock"
}

function Stock.New(id, options)
    local self = setmetatable(SEED.Classes.Networkable(), __instance)

    self.id = id
    self.utilityValue = options and options.utilityValue or 0
    self.totalSupply = options and options.totalSupply or 0
    self.maxSupply = options and options.maxSupply or 0
    self.public = not options or not options.private
    self.private = options and options.private

    return self
end

function Stock:GetPrice()
    local price = self.utilityValue

    return price
end

function Stock:SetTotalSupply(newTotalSupply)
    newTotalSupply = Utils.Math.LimitWithinRange(newTotalSupply, 0, self.maxSupply)

    if newTotalSupply ~= self.totalSupply then
        local oldTotalSupply = self.totalSupply
        self.totalSupply = newTotalSupply
        self:emit('totalSupplyUpdated', newTotalSupply, oldTotalSupply)
    end
end

function Stock:IncreaseTotalSupply(amount)
    amount = amount or 1
    self:SetTotalSupply(self.totalSupply + amount)
end

function Stock:DecreaseTotalSupply(amount)
    amount = amount or 1
    self:SetTotalSupply(self.totalSupply - amount)
end

setmetatable(Stock, {
    __index = SEED.Classes.Networkable,
    __call = function(self, ...)
        return Stock.New(...)
    end
})

m.Classes.Stock = Stock