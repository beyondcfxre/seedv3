--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local EQUIPPABLE = m.EQUIPPABLE or {
    iphone = true,
    radio = true,
    document_holder = true,
    keyring = true,
    cash = true,
}

local function unequipOthers(player, name, exceptUid)
    local items = player:GetInventoryItems()

    for i = 1, #items do
        local item = items[i]
        local uid = item.uid or item.uniqueId or item.id

        if item.name == name and uid ~= exceptUid and S.GetExtra(item, 'e') == true then
            S.SetExtra(item, 'e', nil)
        end
    end
end

function m.GetEquipped(player, name)
    local items = player:GetInventoryItems()

    for i = 1, #items do
        local item = items[i]

        if item.name == name and S.GetExtra(item, 'e') == true then
            return item
        end
    end

    return nil
end

m:OnNet('equipables:set', function(playerId, uid, equipped, slot)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uid) ~= 'string' then
        return
    end

    local item = S.FindItem(player, uid)

    if not item or not EQUIPPABLE[item.name] then
        return
    end

    if equipped == true then
        unequipOthers(player, item.name, uid)
        S.SetExtra(item, 'e', true)
    else
        S.SetExtra(item, 'e', nil)

        if slot ~= nil then
            player:SetSession('equipables:returnSlot', math.tointeger(slot))
        end
    end

    player:SaveCharacter()

    SEED.Emit('equipables:changed', player, item.name, equipped == true, item)
    m:EmitClient('equipables:changed', player.source, item.name, equipped == true)
end)

SEED.On('player:characterSelected', function(player, character)
    if not character then
        return
    end

    local equippedByName = {}

    for _, item in ipairs(player:GetInventoryItems()) do
        if EQUIPPABLE[item.name] and S.GetExtra(item, 'e') == true then
            if equippedByName[item.name] then
                S.SetExtra(item, 'e', nil)
            else
                equippedByName[item.name] = true
            end
        end
    end
end)
