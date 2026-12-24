--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('chests')
if not m then
    return
end

local CHEST_COLLECTION <const> = 'chests'

local ServerChest = {}
ServerChest.__index = ServerChest

m.ServerChest = ServerChest

function ServerChest.New(id, data)
    local self = setmetatable({}, ServerChest)

    self.id = id
    self.data = data
    self.inventoryId = data.inventoryId or ('chest:%s'):format(id)

    return self
end

function ServerChest:CanAccess(player)
    local data = self.data

    if data.anyoneAccess == true then
        return nil
    end

    if data.keyAccess == true and m.HasChestKey(player, self.id) then
        return nil
    end

    local character = player:GetCharacter()

    if character and type(data.societies) == 'table' then
        for _, allowed in ipairs(data.societies) do
            for _, society in ipairs(character.societies or {}) do
                if society.id == allowed.society or society.scriptId == allowed.society then
                    if type(allowed.grades) ~= 'table' or #allowed.grades == 0 then
                        return nil
                    end

                    for _, grade in ipairs(allowed.grades) do
                        local gradeId = society.gradeId or society.grade
                        local gradeLabel = society.gradeLabel

                        if gradeId == grade or gradeLabel == grade or tostring(gradeId) == tostring(grade) then
                            return nil
                        end
                    end
                end
            end
        end
    end

    return 0x2
end

function ServerChest:GetReach()
    return (tonumber(self.data.minDistance) or 0) > 0 and tonumber(self.data.minDistance) or (m:CFG().DefaultChestMinDistance or 1.5)
end

function ServerChest:IsClose(coords)
    local target = self.data.coords

    if not target then
        return true
    end

    return #(coords - vector3(target.x, target.y, target.z)) <= self:GetReach() + 2.0
end

function ServerChest:AssertDistance(player)
    if self.data.coords and not self:IsClose(player:GetCoords()) then
        return false
    end

    return true
end

function ServerChest:GetOrCreateInventory()
    local inventoryModule = Modules.Get('inventory')

    if not inventoryModule then
        return self.inventoryId
    end

    local existing = inventoryModule.GetInventoryById(self.inventoryId)

    if existing then
        return self.inventoryId
    end

    inventoryModule.CreateInventory({
        id = self.inventoryId,
        slots = math.max(1, math.min(200, math.floor(tonumber(self.data.slots) or 40))),
        maxWeight = math.max(1, tonumber(self.data.weight) or 100),
        name = self.data.name or 'Coffre',
        ownerType = 'chest',
        ownerId = self.id,
        persist = true,
    })

    return self.inventoryId
end

function ServerChest:ToClientData()
    return {
        id = self.id,
        name = self.data.name or 'Coffre',
        coords = self.data.coords,
        inventoryId = self.inventoryId,
        minDistance = self.data.minDistance,
        anyoneAccess = self.data.anyoneAccess,
        keyAccess = self.data.keyAccess,
    }
end

local function getEditorNode(id)
    local editor = Modules.Get('world-editor')

    if not editor then
        return nil
    end

    local manager = editor.GetNodeManager and editor.GetNodeManager('chests')
    local node = manager and manager.GetNode and manager:GetNode(id)

    if node then
        return node.data or node
    end

    return nil
end

function m.GetChest(id)
    if type(id) ~= 'string' then
        return nil
    end

    local data = getEditorNode(id)

    if not data then
        data = DB.Get(CHEST_COLLECTION, id)
    end

    if not data then
        return nil
    end

    return ServerChest.New(id, data)
end

function m.SaveChest(id, data)
    DB.Set(CHEST_COLLECTION, id, data)
    return ServerChest.New(id, data)
end

function m.HasChestKey(player, chestId)
    local inventoryModule = Modules.Get('inventory')
    local character = player:GetCharacter()
    local inventoryId = character and character.inventoryId

    if inventoryModule and inventoryModule.GetInventoryById and inventoryId then
        local inventory = inventoryModule.GetInventoryById(inventoryId)

        if inventory then
            local items = inventory.items or {}

            for i = 1, #items do
                local item = items[i]

                if item.name == 'chest_key' and type(item.extra) == 'table' and item.extra.chestId == chestId then
                    return true
                end
            end

            return false
        end
    end

    return false
end
