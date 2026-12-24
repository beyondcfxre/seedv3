--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CInventoryItem = {}
local __instance = {
    __index = CInventoryItem,
    __type = "CInventoryItem"
}

function CInventoryItem.New(name, options)
    local self = setmetatable(EventBase(), __instance)

    self.id = nil
    self.name = name
    self.label = type(options?.label) == 'string' and options.label or name
    self.amount = math.type(options?.amount) == 'integer' and options.amount or 1

    if type(options?.canRemove) == 'boolean' then
        self.canRemove = options.canRemove
    else
        self.canRemove = true
    end

    self.weight = options?.weight or 1.0

    if options?.uniqueId then
        self.uniqueId = options?.uniqueId
    end

    self.stackKey = options?.stackKey

    self.extra = options?.extra or { }

    self.piles = options?.piles

    self.category = options?.category
    self.isIllegal = options?.isIllegal
    self.icon = options?.icon
    self.description = options?.description
    self.actions = options?.actions

    self.weaponRepair = options?.weaponRepair

    self.container = options?.container

    self.inventory = nil

    if options?.inventory then
        self:SetInventory(options.inventory)
    end

    return self
end

function CInventoryItem:SetInventory(clInventory)
    self.inventory = SEED.Classes.CInventory.FromClientData(clInventory):SetParent(self)

    return self.inventory
end

function CInventoryItem:GetUID()
    local suffix <const> = self.uniqueId or self.stackKey

    return suffix and ("%s.%s"):format(self.name, suffix) or self.name
end

function CInventoryItem:DbGetId()
    return self.id
end

function CInventoryItem:SetParent(parentRef)
    self.parent = parentRef
    return self
end

function CInventoryItem:SetAmount(amount)
    assert(math.type(amount) == "integer", "CInventoryItem:SetAmount expects 'amount' as an 'integer'")
    amount = Utils.Math.LimitWithinRange(amount, 0, 0xFFFFFFFF)

    local oldAmount = self.amount
    self.amount = amount
    self:emit('amountUpdated', amount, oldAmount)

    return self
end

function CInventoryItem:SetPiles(piles)
    self.piles = piles
    self:emit('pilesUpdated', piles)

    return self
end

function CInventoryItem:Rename(label)
    local oldLabel = self.label
    self.label = label
    self:emit('renamed', label, oldLabel)

    return self
end

function CInventoryItem:SetExtra(key, value)
    local oldValue = self.extra[key]
    self.extra[key] = value
    self:emit('extraUpdated', key, { new = value, old = oldValue })

    return self
end

function CInventoryItem:SetWeight(weight)
    local oldWeight = self.weight
    self.weight = weight
    self:emit('weightUpdated', weight, oldWeight)

    return self
end

setmetatable(CInventoryItem, {
    __index = EventBase,
    __call = function(self, ...)
        return CInventoryItem.New(...)
    end
})

SEED.Classes.CInventoryItem = CInventoryItem