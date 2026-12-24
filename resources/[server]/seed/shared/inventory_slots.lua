--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SlotGrid = {}
SlotGrid.__index = SlotGrid

local function bySlot(a, b)
    return a.slot < b.slot
end

function SlotGrid.New(capacity, illegalSlots)
    return setmetatable({ capacity = capacity, illegalSlots = illegalSlots, cells = {}, byUid = {}, used = 0, surplus = 0 }, SlotGrid)
end

local function occupy(self, pile)
    self.cells[pile.slot] = pile

    if pile.slot > self.capacity then
        self.surplus = self.surplus + 1
    else
        self.used = self.used + 1
    end
end

local function vacate(self, pile)
    self.cells[pile.slot] = nil

    if pile.slot > self.capacity then
        self.surplus = self.surplus - 1
    else
        self.used = self.used - 1
    end
end

local function addPile(self, uid, item, slot, amount)
    local pile = { slot = slot, amount = amount, uid = uid, item = item }
    local piles = self.byUid[uid]

    if not piles then
        piles = {}
        self.byUid[uid] = piles
    end

    piles[#piles + 1] = pile
    table.sort(piles, bySlot)
    occupy(self, pile)

    return pile
end

local function removePile(self, pile)
    vacate(self, pile)

    local piles = self.byUid[pile.uid]

    for i = 1, #piles do
        if piles[i] == pile then
            table.remove(piles, i)
            return
        end
    end
end

function SlotGrid:CanRest(slot, isIllegal)
    local illegalSlots = self.illegalSlots

    if slot > self.capacity or not illegalSlots then
        return true
    end

    if slot <= illegalSlots then
        return isIllegal == true
    end

    return not isIllegal
end

local function range(self, isIllegal)
    local illegalSlots = self.illegalSlots

    if not illegalSlots then
        return 1, self.capacity
    end

    if isIllegal then
        return 1, math.min(illegalSlots, self.capacity)
    end

    return illegalSlots + 1, self.capacity
end

function SlotGrid:FirstFree(isIllegal)
    local first, last = range(self, isIllegal)
    local cells = self.cells

    for slot = first, last do
        if not cells[slot] then
            return slot
        end
    end

    return nil
end

function SlotGrid:CountFree(isIllegal)
    local first, last = range(self, isIllegal)
    local cells, free = self.cells, 0

    for slot = first, last do
        if not cells[slot] then
            free = free + 1
        end
    end

    return free
end

function SlotGrid:Place(isIllegal)
    local slot = self:FirstFree(isIllegal)

    if slot then
        return slot
    end

    slot = self.capacity + 1

    while self.cells[slot] do
        slot = slot + 1
    end

    return slot
end

function SlotGrid:PileAt(slot)
    return self.cells[slot]
end

function SlotGrid:PilesOf(uid)
    return self.byUid[uid]
end

function SlotGrid:Snapshot(uid)
    local piles = self.byUid[uid]

    if not piles then
        return nil
    end

    local copy = {}

    for i = 1, #piles do
        copy[i] = { slot = piles[i].slot, amount = piles[i].amount }
    end

    return copy
end

function SlotGrid:Clone()
    local clone = SlotGrid.New(self.capacity, self.illegalSlots)

    for uid, piles in pairs(self.byUid) do
        clone.byUid[uid] = {}

        for i = 1, #piles do
            addPile(clone, uid, piles[i].item, piles[i].slot, piles[i].amount)
        end
    end

    return clone
end

function SlotGrid:Put(uid, item, amount, slotHint)
    local slot = nil

    if math.type(slotHint) == 'integer' and slotHint >= 1 and slotHint <= self.capacity and not self.cells[slotHint] and self:CanRest(slotHint, item.isIllegal) then
        slot = slotHint
    else
        slot = self:Place(item.isIllegal)
    end

    return addPile(self, uid, item, slot, amount)
end

function SlotGrid:Grow(uid, item, delta, slotHint)
    local piles = self.byUid[uid]

    if not piles or #piles == 0 then
        self:Put(uid, item, delta, slotHint)
        return
    end

    if math.type(slotHint) == 'integer' then
        local pile = self.cells[slotHint]

        if pile and pile.uid == uid then
            pile.amount = pile.amount + delta
            return
        end

        if not pile and slotHint >= 1 and slotHint <= self.capacity and self:CanRest(slotHint, item.isIllegal) then
            addPile(self, uid, item, slotHint, delta)
            return
        end
    end

    piles[1].amount = piles[1].amount + delta
end

function SlotGrid:CanShrink(uid, delta, slot)
    if slot == nil then
        return true
    end

    local pile = self.cells[slot]

    return pile ~= nil and pile.uid == uid and pile.amount >= delta
end

function SlotGrid:Shrink(uid, delta, slot)
    local piles = self.byUid[uid]
    local pile = slot ~= nil and self.cells[slot] or nil

    if pile and pile.uid == uid and pile.amount >= delta then
        pile.amount = pile.amount - delta

        if pile.amount == 0 then
            removePile(self, pile)
        end

        return
    end

    for i = #piles, 1, -1 do
        local taken = math.min(piles[i].amount, delta)

        piles[i].amount = piles[i].amount - taken
        delta = delta - taken

        if piles[i].amount == 0 then
            removePile(self, piles[i])
        end

        if delta == 0 then
            return
        end
    end
end

function SlotGrid:Release(uid)
    local piles = self.byUid[uid]

    for i = #(piles or {}), 1, -1 do
        removePile(self, piles[i])
    end

    self.byUid[uid] = {}
end

function SlotGrid:Drop(uid)
    self:Release(uid)
    self.byUid[uid] = nil
end

function SlotGrid:Load(uid, item, amount, saved)
    local kept = {}
    local keptTotal = 0

    for i = 1, #(saved or {}) do
        local slot, n = saved[i].slot, saved[i].amount

        if math.type(slot) == 'integer' and slot >= 1 and math.type(n) == 'integer' and n >= 1 and not self.cells[slot] and keptTotal < amount then
            n = math.min(n, amount - keptTotal)
            kept[#kept + 1] = addPile(self, uid, item, slot, n)
            keptTotal = keptTotal + n
        end
    end

    if #kept == 0 then
        return false
    end

    if keptTotal < amount then
        self.byUid[uid][1].amount = self.byUid[uid][1].amount + (amount - keptTotal)
    end

    return true
end

function SlotGrid:Move(from, to, amount)
    local src = self.cells[from]

    if not src then
        return nil, 'empty_source'
    end

    if math.type(to) ~= 'integer' or to < 1 or to > self.capacity then
        return nil, 'bad_slot'
    end

    if from == to then
        return nil, 'same_slot'
    end

    amount = amount == nil and src.amount or amount

    if math.type(amount) ~= 'integer' or amount < 1 or amount > src.amount then
        return nil, 'bad_amount'
    end

    if not self:CanRest(to, src.item.isIllegal) then
        return nil, 'illegal_rule'
    end

    local dst = self.cells[to]
    local whole = amount == src.amount

    if not dst then
        if whole then
            vacate(self, src)
            src.slot = to
            occupy(self, src)
            table.sort(self.byUid[src.uid], bySlot)

            return { op = 'move', from = from, to = to, amount = amount, uids = { src.uid } }
        end

        src.amount = src.amount - amount
        addPile(self, src.uid, src.item, to, amount)

        return { op = 'split', from = from, to = to, amount = amount, uids = { src.uid } }
    end

    if src.uid == dst.uid then
        dst.amount = dst.amount + amount

        if whole then
            removePile(self, src)
        else
            src.amount = src.amount - amount
        end

        return { op = 'merge', from = from, to = to, amount = amount, uids = { src.uid } }
    end

    if not whole then
        return nil, 'occupied'
    end

    if not self:CanRest(from, dst.item.isIllegal) then
        return nil, 'illegal_rule'
    end

    vacate(self, src)
    vacate(self, dst)
    src.slot, dst.slot = to, from
    occupy(self, src)
    occupy(self, dst)
    table.sort(self.byUid[src.uid], bySlot)
    table.sort(self.byUid[dst.uid], bySlot)

    return { op = 'swap', from = from, to = to, amount = amount, uids = { src.uid, dst.uid } }
end

function SlotGrid:Gather(slot)
    if math.type(slot) ~= 'integer' or slot < 1 or slot > self.capacity then
        return nil, 'bad_slot'
    end

    local dst = self.cells[slot]

    if not dst then
        return nil, 'empty_source'
    end

    local piles = self.byUid[dst.uid]

    if #piles < 2 then
        return nil, 'alone'
    end

    for i = #piles, 1, -1 do
        local pile = piles[i]

        if pile ~= dst then
            dst.amount = dst.amount + pile.amount
            removePile(self, pile)
        end
    end

    return dst.uid
end

function SlotGrid:Normalize(keepSurplus)
    local changed, seen = {}, {}

    local function relocate(pile, slot)
        pile.slot = slot
        occupy(self, pile)

        if not seen[pile.uid] then
            seen[pile.uid] = true
            changed[#changed + 1] = pile.uid
        end
    end

    local misplaced = {}

    for slot = 1, self.capacity do
        local pile = self.cells[slot]

        if pile and not self:CanRest(slot, pile.item.isIllegal) then
            misplaced[#misplaced + 1] = pile
        end
    end

    for i = 1, #misplaced do
        vacate(self, misplaced[i])
        relocate(misplaced[i], self:Place(misplaced[i].item.isIllegal))
    end

    local surplusSlots = {}

    for slot in pairs(self.cells) do
        if slot > self.capacity and not keepSurplus then
            surplusSlots[#surplusSlots + 1] = slot
        end
    end

    table.sort(surplusSlots)

    for i = 1, #surplusSlots do
        local pile = self.cells[surplusSlots[i]]
        local slot = self:FirstFree(pile.item.isIllegal)

        if slot then
            vacate(self, pile)
            relocate(pile, slot)
        end
    end

    for i = 1, #changed do
        table.sort(self.byUid[changed[i]], bySlot)
    end

    return changed
end

function SlotGrid:Sort(before, kept)
    kept = math.min(kept or 0, self.capacity)

    local piles, was, stay = {}, {}, {}

    for slot, pile in pairs(self.cells) do
        if slot <= kept then
            stay[#stay + 1] = pile
        else
            piles[#piles + 1] = pile
            was[pile] = pile.slot
        end
    end

    table.sort(piles, function(a, b)
        if before(a, b) then
            return true
        end

        if before(b, a) then
            return false
        end

        if a.uid ~= b.uid then
            return a.uid < b.uid
        end

        return was[a] < was[b]
    end)

    local illegalSlots = self.illegalSlots
    local lastIllegal = illegalSlots and math.min(illegalSlots, self.capacity) or 0
    local nextIllegal, nextLegal, nextSurplus = kept + 1, math.max(lastIllegal, kept) + 1, self.capacity + 1
    local changed, seen = {}, {}

    self.cells, self.used, self.surplus = {}, 0, 0

    for i = 1, #stay do
        occupy(self, stay[i])
    end

    for i = 1, #piles do
        local pile = piles[i]
        local slot = nil

        if illegalSlots and pile.item.isIllegal and nextIllegal <= lastIllegal then
            slot = nextIllegal
            nextIllegal = nextIllegal + 1
        elseif not (illegalSlots and pile.item.isIllegal) and nextLegal <= self.capacity then
            slot = nextLegal
            nextLegal = nextLegal + 1
        else
            slot = nextSurplus
            nextSurplus = nextSurplus + 1
        end

        pile.slot = slot
        occupy(self, pile)

        if slot ~= was[pile] and not seen[pile.uid] then
            seen[pile.uid] = true
            changed[#changed + 1] = pile.uid
        end
    end

    for i = 1, #changed do
        table.sort(self.byUid[changed[i]], bySlot)
    end

    return changed
end

function SlotGrid.SamePiles(a, b)
    if a == nil or b == nil then
        return a == b
    end

    if #a ~= #b then
        return false
    end

    for i = 1, #a do
        if a[i].slot ~= b[i].slot or a[i].amount ~= b[i].amount then
            return false
        end
    end

    return true
end

function SlotGrid.Encode(piles)
    local encoded = {}

    for i = 1, #piles do
        encoded[i] = { piles[i].slot, piles[i].amount }
    end

    return encoded
end

function SlotGrid.Decode(raw)
    if type(raw) ~= 'table' then
        return nil
    end

    local piles, seen = {}, {}

    for i = 1, #raw do
        local entry = raw[i]
        local slot = type(entry) == 'table' and math.tointeger(entry[1]) or nil
        local amount = type(entry) == 'table' and math.tointeger(entry[2]) or nil

        if slot and amount and slot >= 1 and amount >= 1 and not seen[slot] then
            seen[slot] = true
            piles[#piles + 1] = { slot = slot, amount = amount }
        end
    end

    if #piles == 0 then
        return #raw == 0 and {} or nil
    end

    table.sort(piles, bySlot)

    return piles
end
