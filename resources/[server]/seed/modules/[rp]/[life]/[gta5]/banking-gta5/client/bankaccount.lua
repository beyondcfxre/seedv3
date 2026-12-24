--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banking-gta5')

local CBankAccount = {}

local __instance = {
    __index = CBankAccount,
    __type = 'CBankAccount'
}

function CBankAccount.New(ownerId, type, balance, locked, id, shortId)
    local self = setmetatable(SEED.Classes.Networkable(), __instance)

    self.ownerId = ownerId
    self.type = type
    self.balance = balance
    self.locked = locked
    self.id = id
    self.shortId = shortId

    return self
end

function CBankAccount:IsLocked()
    return self.locked
end

function CBankAccount:SetLocked(locked)
    if self.locked == locked then
        return false
    end

    self.locked = locked
    self:emit('lockedUpdated', locked)

    return true
end

function CBankAccount:DbGetId()
    return self.id
end

function CBankAccount:GetShortId()
    return self.shortId
end

function CBankAccount:GetBalance()
    return self.balance
end

function CBankAccount:GetOwnerId()
    return self.ownerId
end

function CBankAccount:SetBalance(amount, ignoreLocked)
    if self:IsLocked() and not ignoreLocked then
        return false
    end

    local oldBalance = self.balance
    self.balance = amount
    self:emit('balanceUpdated', amount, oldBalance, ignoreLocked)

    return true
end

function CBankAccount:AddOperation(amount, ignoreLocked)
    if math.type(amount) ~= 'integer' or amount < 1 or amount > 0xFFFFFFFF then
        return false
    end

    return self:SetBalance(self.balance + amount, ignoreLocked)
end

function CBankAccount:RemoveOperation(amount, ignoreLocked)
    if math.type(amount) ~= 'integer' or amount < 1 or amount > 0xFFFFFFFF then
        return false
    end

    return self:SetBalance(self.balance - amount, ignoreLocked)
end

setmetatable(CBankAccount, {
    __index = SEED.Classes.Networkable,
    __call = function(self, ...)
        return CBankAccount.New(...)
    end
})

m.CBankAccount = CBankAccount