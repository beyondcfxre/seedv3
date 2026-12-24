--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local DOOR_DISTANCE <const> = 2.0
local ENTRANCE_DISTANCE <const> = 2.0
local CUFFS_DISTANCE <const> = 1.5

local function collect(all, found, kind, distance)
    for key, target in pairs(found or {}) do
        all[kind .. ':' .. tostring(key)] = {
            entity = target.entity,
            coords = target.coords,
            offset = target.offset,
            distance = target.distance or distance,
            data = { kind = kind, target = target.data }
        }
    end
end

local function targetsOf(withMore)
    return function(coords, reach, distance)
        local all = {}

        local illegalCore = Modules.Get('illegal-core-gta5')
        if not illegalCore then
            return all
        end

        collect(all, illegalCore.GetLockpickDoorTargets(coords, reach, DOOR_DISTANCE), 'door', DOOR_DISTANCE)

        if withMore then
            local properties = Modules.Get('properties-gta5')
            if properties then
                collect(all, properties.GetPropertyEntrancesNear(coords, reach, ENTRANCE_DISTANCE, properties.PROPERTY_PROMPT_HEIGHT, true), 'property', ENTRANCE_DISTANCE)
            end

            collect(all, m.GetCuffedPlayerTargets(coords, reach, CUFFS_DISTANCE), 'cuffs', CUFFS_DISTANCE)
        end

        return all
    end
end

local WORK <const> = {
    door = function(door, kit)
        return Modules.Get('illegal-core-gta5').LockpickVehicleDoor(door.vehicle, door.door, kit)
    end,
    property = function(propertyId)
        return Modules.Get('properties-gta5').LockpickProperty(propertyId)
    end,
    cuffs = function(serverId, kit)
        local player <const> = GetPlayerFromServerId(serverId)
        local success = Modules.Get('illegal-core-gta5').PlayLockpick(CFG.CuffsLockpick, kit, player ~= -1 and GetEntityCoords(GetPlayerPed(player)) or nil)

        if success then
            m.RequestCuffChange(serverId, false, m.CuffMethods.ALL)
        end

        return success ~= nil
    end
}

local function lockpickContext(kit, withMore)
    return {
        label = i18n('lockpick'),
        targets = targetsOf(withMore),
        distance = ENTRANCE_DISTANCE,
        onInteract = function(data)
            local used <const> = WORK[data.kind](data.target, kit)

            if not used then
                inventory.RestoreHand()
            end

            return used
        end
    }
end

m:OnStart(function()
    inventory.RegisterHandContext('lockpick', function()
        return lockpickContext('lockpick', false)
    end)

    inventory.RegisterHandContext('advanced-lockpick', function()
        return lockpickContext('advanced_lockpick', true)
    end)
end)
