--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local REACH_DISTANCE <const> = 3.5

local function pieceItem(placement, pieceIndex)
    local props = m.PieceProps and m.PieceProps[placement.model]
    local piece = props and props.pieces[pieceIndex]

    if not piece then
        return nil, 0
    end

    local product = m.ProductItems[placement.model] or {}
    local item = piece.item or product.item

    if not item and product.items then
        item = product.items[math.random(#product.items)]
    end

    return item, math.max(1, math.floor(piece.amount or product.amount or 1))
end

m:OnNetCb('shoplift', function(playerId, reply, groceryId, placementId, pieceIndex)
    local player = SEED.GetPlayer(playerId)
    local grocery = m.GetServerGrocery(groceryId)
    placementId = math.tointeger(tonumber(placementId)) or 0
    local placement = m.ProductPlacements and m.ProductPlacements[placementId]

    pieceIndex = math.floor(tonumber(pieceIndex) or 0)

    if not player or not player:GetCharacter() or not grocery or not placement then
        return reply(nil)
    end

    local data = grocery.netEvent.data

    if data.clerkState == m.ClerkStates.IDLE then
        return reply(nil)
    end

    if #(placement.coords - grocery.coords) > m.ShopliftGroceryDistance or #(player:GetCoords() - placement.coords) > REACH_DISTANCE then
        return reply(nil)
    end

    local taken = data.stolenProps[placementId]

    for _, piece in ipairs(taken or {}) do
        if piece == pieceIndex then
            return reply(nil)
        end
    end

    local itemName, amount = pieceItem(placement, pieceIndex)

    if not itemName then
        return reply(nil)
    end

    local item = SEED.GetItem(itemName)
    local inventory = Modules.Get('inventory')
    local S = inventory and inventory.Internal
    local inv = S and S.characterInventory(player)

    if item and inv then
        if not S.canHold(inv, itemName, amount, nil, nil, nil) then
            return reply('inventory_full')
        end

        S.addItem(inv, itemName, amount, nil, nil, nil)
    end

    taken = taken or {}
    taken[#taken + 1] = pieceIndex
    data.stolenProps[placementId] = taken

    m.SendStoreEvent(grocery, 'groceries:propStolen', placementId, pieceIndex)

    reply(nil, item and item.label or nil, amount)
end)
