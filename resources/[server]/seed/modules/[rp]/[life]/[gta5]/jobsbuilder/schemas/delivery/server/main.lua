--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('delivery')

local function cfg()
    return s:Get('cfg') or {}
end

local function str(value, max)
    return type(value) == 'string' and value:sub(1, max) or ''
end

m:OnNetCb('delivery:buyCard', function(playerId, reply, societyId, cardData, amount)
    local player = SEED.GetPlayer(playerId)
    amount = math.floor(tonumber(amount) or 0)

    if not player or not m.GetMembership(player, societyId) or type(cardData) ~= 'table' or not (amount >= 1 and amount <= 100) then
        return reply(1)
    end

    local logoUrl = str(cardData.logoUrl, 300)
    if logoUrl ~= '' and not logoUrl:match('^https://') then
        return reply(1)
    end

    local price = (tonumber((cfg().VisitCard or {}).price) or 100) * amount

    if price > 0 then
        if not player:HasEnoughCurrency('cash', price) then
            return reply(13)
        end

        player:RemoveCurrency('cash', price, 'visit_cards')
    end

    local extra = {
        firstName = str(cardData.firstName, 30),
        lastName = str(cardData.lastName, 30),
        gradeName = str(cardData.gradeName, 40),
        societyName = str(cardData.societyName, 40),
        phoneNumber = str(cardData.phoneNumber, 20),
        logoUrl = logoUrl,
        colorRGB = type(cardData.colorRGB) == 'table' and { tonumber(cardData.colorRGB[1]) or 0, tonumber(cardData.colorRGB[2]) or 0, tonumber(cardData.colorRGB[3]) or 0 } or nil,
    }

    local inventory = Modules.Get('inventory')
    if not inventory or inventory.AddItemToCharacter(player, 'visitcard', amount, extra) == false then
        if price > 0 then
            player:AddCurrency('cash', price, 'visit_cards_refund')
        end

        return reply(34)
    end

    reply(nil)
end)

m:OnNet('delivery:showPlayerVisitCard', function(playerId, targetId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not player or not target or target.source == playerId or m.Distance(playerId, target.source) > 4.0 then
        return
    end

    local inventory = Modules.Get('inventory')
    local invId = inventory and inventory.GetCharacterInventoryId(player)
    local record = invId and inventory.FindRecord(invId, 'visitcard')

    if not record or not record.extra then
        return
    end

    m:EmitClient('delivery:watchVisitCard', target.source, record.extra)
end)

m:OnNetCb('delivery:handOverAnswer', function(_, reply)
    reply(false, 2)
end)

IO.Info('jobsbuilder: delivery server ready (visit cards)')
