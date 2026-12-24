--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

local Wardrobe = {}

local HASH_TYPES <const> = { 'h', 'fh', 'uh', 'ufh', 'dh', 'dfh' }

Wardrobe.HASH_TYPES = HASH_TYPES

function Wardrobe.Signature(item, extra)
    if type(extra) ~= 'table' or (extra.h == nil and extra.fh == nil) then
        return nil
    end

    local parts = { item }

    for i = 1, #HASH_TYPES do
        local hashType = HASH_TYPES[i]
        local hash = extra[hashType]

        if hash ~= nil then
            parts[#parts + 1] = ('%s=%s'):format(hashType, hash)
        end
    end

    return table.concat(parts, ':')
end

function Wardrobe.Pieces(components, itemByComponent)
    local byComponent = {}

    for key, hash in pairs(components or {}) do
        local componentId, hashType = tostring(key):match('^c:(%d+):(%a+)$')
        componentId = tonumber(componentId)

        local item = componentId and itemByComponent[componentId]
        if item and math.type(hash) == 'integer' then
            local piece = byComponent[componentId]

            if not piece then
                piece = { componentId = componentId, item = item, extra = {} }
                byComponent[componentId] = piece
            end

            piece.extra[hashType] = hash
        end
    end

    local pieces = {}

    for _, piece in pairs(byComponent) do
        piece.signature = Wardrobe.Signature(piece.item, piece.extra)

        if piece.signature then
            pieces[#pieces + 1] = piece
        end
    end

    table.sort(pieces, function(a, b) return a.componentId < b.componentId end)

    return pieces
end

function Wardrobe.Look(pieces)
    local parts = {}

    for i = 1, #pieces do
        parts[i] = ('%d=%s'):format(pieces[i].componentId, pieces[i].signature)
    end

    return table.concat(parts, '|')
end

function Wardrobe.InStock(stock, componentId)
    return stock ~= nil and stock[tostring(componentId)] == true
end

function Wardrobe.StockCount(pieces, stock)
    local count = 0

    for i = 1, #pieces do
        if Wardrobe.InStock(stock, pieces[i].componentId) then
            count = count + 1
        end
    end

    return count
end

function Wardrobe.PiecePrice(piece, priceOf)
    local price = 0

    for i = 1, #HASH_TYPES do
        local hash = piece.extra[HASH_TYPES[i]]

        if hash ~= nil then
            price = price + priceOf(hash)
        end
    end

    return price
end

function Wardrobe.PlanWear(pieces, stock, worn, inventory)
    local wornBySignature, wornByItem = {}, {}

    for i = 1, #worn do
        local held = worn[i]
        wornBySignature[held.signature] = wornBySignature[held.signature] or held
        wornByItem[held.item] = wornByItem[held.item] or {}
        wornByItem[held.item][#wornByItem[held.item] + 1] = held
    end

    local inventoryBySignature = {}

    for i = 1, #inventory do
        local held = inventory[i]
        inventoryBySignature[held.signature] = inventoryBySignature[held.signature] or {}
        inventoryBySignature[held.signature][#inventoryBySignature[held.signature] + 1] = held
    end

    local steps, replaced = {}, {}

    for i = 1, #pieces do
        local piece = pieces[i]
        local step = { piece = piece }
        local alreadyWorn = wornBySignature[piece.signature]

        if alreadyWorn and not Wardrobe.InStock(stock, piece.componentId) then
            step.source, step.uid = 'worn', alreadyWorn.uid
        else
            for _, held in ipairs(wornByItem[piece.item] or {}) do
                replaced[#replaced + 1] = held
            end

            local lying = inventoryBySignature[piece.signature]

            if Wardrobe.InStock(stock, piece.componentId) then
                step.source = 'stock'
            elseif lying and #lying > 0 then
                step.source, step.uid = 'inventory', table.remove(lying, 1).uid
            else
                step.source = 'buy'
            end
        end

        steps[i] = step
    end

    return steps, replaced
end

function Wardrobe.IsWorn(pieces, worn)
    if #pieces == 0 then
        return false
    end

    local wornSignatures = {}

    for i = 1, #worn do
        wornSignatures[worn[i].signature] = true
    end

    for i = 1, #pieces do
        if not wornSignatures[pieces[i].signature] then
            return false
        end
    end

    return true
end

function Wardrobe.PlanDeposit(replaced, outfits, exceptId)
    local ordered = {}

    for i = 1, #outfits do
        if outfits[i].id ~= exceptId then
            ordered[#ordered + 1] = outfits[i]
        end
    end

    table.sort(ordered, function(a, b)
        local aAt, bAt = a.lastWornAt or 0, b.lastWornAt or 0

        if aAt ~= bAt then
            return aAt > bAt
        end

        return tostring(a.id) < tostring(b.id)
    end)

    local claimed, deposits = {}, {}

    for i = 1, #replaced do
        local held = replaced[i]

        for j = 1, #ordered do
            local outfit = ordered[j]

            for k = 1, #outfit.pieces do
                local piece = outfit.pieces[k]
                local slot = ('%s:%s'):format(outfit.id, piece.componentId)

                if piece.signature == held.signature and not Wardrobe.InStock(outfit.stock, piece.componentId) and not claimed[slot] then
                    claimed[slot] = true
                    deposits[#deposits + 1] = { uid = held.uid, outfitId = outfit.id, componentId = piece.componentId }
                    goto next
                end
            end
        end

        :: next ::
    end

    return deposits
end

function Wardrobe.PlanSwap(pieces, stock, worn, inventory, outfits, exceptId, slotItems)
    local steps, replaced = Wardrobe.PlanWear(pieces, stock, worn, inventory)

    local heldByUid = {}

    for i = 1, #worn do
        heldByUid[worn[i].uid] = worn[i]
    end

    local candidates, sharedUids = {}, {}

    for i = 1, #replaced do
        candidates[#candidates + 1] = replaced[i]
    end

    local itemsOfOutfit = {}

    for i = 1, #pieces do
        itemsOfOutfit[pieces[i].item] = true
    end

    local off = {}

    for i = 1, #worn do
        if slotItems and slotItems[worn[i].item] and not itemsOfOutfit[worn[i].item] then
            off[#off + 1] = worn[i]
            candidates[#candidates + 1] = worn[i]
        end
    end

    for i = 1, #steps do
        local held = steps[i].source == 'worn' and heldByUid[steps[i].uid] or nil

        if held then
            sharedUids[held.uid] = true
            candidates[#candidates + 1] = held
        end
    end

    local deposits = Wardrobe.PlanDeposit(candidates, outfits, exceptId)
    local depositedShared = {}

    for i = 1, #deposits do
        if sharedUids[deposits[i].uid] then
            deposits[i].shared = true
            depositedShared[deposits[i].uid] = true
        end
    end

    local depositSteps = steps

    if next(depositedShared) ~= nil then
        local rest = {}

        for i = 1, #worn do
            if not depositedShared[worn[i].uid] then
                rest[#rest + 1] = worn[i]
            end
        end

        depositSteps = Wardrobe.PlanWear(pieces, stock, rest, inventory)
    end

    return { off = off, steps = steps, depositSteps = depositSteps, deposits = deposits }
end

function Wardrobe.ItemByComponent(components, allowed)
    local itemByComponent = {}

    for componentId, category in pairs(components) do
        if category.item and allowed[category.item] then
            itemByComponent[componentId] = category.item
        end
    end

    return itemByComponent
end

m.Wardrobe = Wardrobe

if m.ClothesCategories and m.AllowedItemsForOutfit then
    m.OutfitItemByComponent = Wardrobe.ItemByComponent(m.ClothesCategories.Components, m.AllowedItemsForOutfit)
end
