--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items-ovens-gta5')
local CFG = m:CFG()

local OVEN_REACH <const> = 4.0

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function isBurnable(name)
    if name == 'seizure' then
        return true
    end

    for key, entry in pairs(CFG.ValidOvenItems or {}) do
        if (type(entry) == 'table' and entry.item == name) or key == name then
            return true
        end
    end

    return false
end

local function ovenOf(ovenId)
    local editor = Modules.Get('world-editor')

    for id, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == 'items-ovens' and not record.disabled and tostring(record.id or id) == tostring(ovenId) then
            return record.values
        end
    end

    return nil
end

local function isMember(player, societies)
    if player:IsOwner() then
        return true
    end

    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        for i = 1, #(societies or {}) do
            if tostring(entry.id) == tostring(societies[i]) then
                return true
            end
        end
    end

    return false
end

m:OnNet('putItemInOven', function(playerId, ovenId, trunkNetId, itemName, amount, uniqueId)
    local player = SEED.GetPlayer(playerId)
    local oven = ovenOf(ovenId)

    amount = math.tointeger(tonumber(amount))

    if not player or not oven or type(itemName) ~= 'string' or not amount or amount < 1 then
        return
    end

    if not isMember(player, oven.societies) or not isBurnable(itemName) then
        return
    end

    local at = player:GetCoords()
    local coords = oven.coords

    if not at or not coords or #(at - vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)) > OVEN_REACH then
        return
    end

    local S = inventoryInternals()

    if not S then
        return
    end

    local inv

    if trunkNetId then
        local container = player:GetSession('vehicleContainer')
        inv = container and container.inventoryId and S.getInventory(container.inventoryId)
    else
        inv = S.characterInventory(player)
    end

    if not inv then
        return
    end

    local record = uniqueId and S.findRecord(inv, uniqueId)

    if not record or record.name ~= itemName then
        record = nil

        for _, candidate in ipairs(inv.items) do
            if candidate.name == itemName then
                record = candidate
                break
            end
        end
    end

    if not record then
        return
    end

    local burnt = S.removeAmount(inv, record, math.min(amount, record.amount or 0))

    if burnt and burnt > 0 then
        player:Notify(('%dx %s détruit(s).'):format(burnt, (SEED.GetItem(itemName) or {}).label or itemName))
        IO.Info(('items-ovens: %s burnt %dx %s'):format(player:GetName(), burnt, itemName))
    end
end)
