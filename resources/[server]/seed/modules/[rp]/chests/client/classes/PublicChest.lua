--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('chests')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local inventory = Modules.Get('inventory')

local player = CPlayer()

local SIGHT_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects
local SIGHT_EYE_HEIGHT <const> = 0.6
local SIGHT_OPTIONS <const> = rageE.TraceOptionFlags.OptionIgnoreNoCollision
local SIGHT_MARGIN <const> = 0.04
local SIGHT_STILL <const> = 0.15
local SIGHT_REUSE_MS <const> = 500

local PublicChest = m.PublicChest

function PublicChest:HasSight(to)
    local now = GetGameTimer()
    local coords = player.Coords
    local x, y, z = coords.x, coords.y, coords.z + SIGHT_EYE_HEIGHT

    if self.sightAt and now - self.sightAt < SIGHT_REUSE_MS then
        local dx, dy, dz = x - self.sightX, y - self.sightY, z - self.sightZ
        if (dx * dx) + (dy * dy) + (dz * dz) <= SIGHT_STILL * SIGHT_STILL then
            return self.sightOk
        end
    end

    local dx, dy, dz = to.x - x, to.y - y, to.z - z
    local length = math.sqrt((dx * dx) + (dy * dy) + (dz * dz))
    local clear = true

    if length > SIGHT_MARGIN then
        local scale = (length - SIGHT_MARGIN) / length
        local _, hit = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(x, y, z, x + dx * scale, y + dy * scale, z + dz * scale, SIGHT_FLAGS, 0, SIGHT_OPTIONS))
        clear = not hit
    end

    self.sightAt, self.sightX, self.sightY, self.sightZ, self.sightOk = now, x, y, z, clear

    return clear
end

function PublicChest.New(baseNode, name, coords, minDistance, anyoneAccess, keyAccess, inventoryId)
    local self = PublicChest:Adopt(baseNode)
    self.name = name
    self.coords = coords
    self.minDistance = minDistance
    self.anyoneAccess = anyoneAccess
    self.keyAccess = keyAccess
    self.inventoryId = inventoryId

    self:Spawn()

    return self
end

function PublicChest:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = self:GetReach() }, { mode = 'prompt' })

    self.zone:AddOption(('Ouvrir %s'):format(self.name)):ShowWhen(function(ctx)
        return self:HasSight(ctx.coords)
    end):on('select', function()
        m:TriggerServerCallback('openChest', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(CFG.Errors[errorCode]))
                return
            end

            inventory.OpenInventory({
                target = {
                    id = self.inventoryId,
                    name = self.name
                },
                hooks = {
                    ['removeTargetItem'] = function(data, cb)
                        m:EmitServer('getChestItem', self.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                        cb()
                    end,
                    ['addTargetItem'] = function(data, cb)
                        m:EmitServer('putChestItem', self.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                        cb()
                    end,
                    ['dropTargetItem'] = function(data, cb)
                        m:EmitServer('dropChestItem', self.id, data.name, data.amount, data.uniqueId, data.fromSlot)
                        cb()
                    end,
                    ['pickupToTarget'] = function(data, cb)
                        m:EmitServer('putChestLoot', self.id, data.lootId, data.toSlot)
                        cb()
                    end,
                    ['closed'] = function()
                        m:EmitServer('closedChest', self.id)
                    end
                }
            })
        end, self.id)
    end)

    local staffOption = self.zone:AddOption(i18n('staff'), 'user-pen'):ShowWhen(function(ctx)
        return self.keyAccess and CPlayer.HasPermission('manage_world_editor') and self:HasSight(ctx.coords)
    end)

    staffOption:AddOption(i18n('chest_receive_key'), 'key'):on('select', function()
        m:EmitServerCb('giveChestKey', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(CFG.Errors[errorCode]))
                return
            end

            GAME.Notification(i18n('chest_key_received'))
        end, self.id)
    end)
end

function PublicChest:Destroy()
    PublicChest.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicChest.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return PublicChest.New(baseNode, clData.name, coords, clData.minDistance, clData.anyoneAccess, clData.keyAccess, clData.inventoryId)
end

m.PublicChest = PublicChest