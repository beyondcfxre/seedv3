--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items-ovens-gta5')
local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local vehicleMod = Modules.Get('vehicle')

local burnableItems = {}

local function indexSettings()
    table.wipe(burnableItems)

    for key, entry in pairs(CFG.ValidOvenItems or {}) do
        if type(entry) == 'table' and entry.item then
            burnableItems[entry.item] = true
        elseif type(key) == 'string' then
            burnableItems[key] = true
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.FindMemberSociety(ids)
    for i = 1, #ids do
        local society = CPlayer().GetCharacterSociety(ids[i])
        if society then
            return society
        end
    end

    return nil
end

local OVEN_SECTION_ID <const> = "oven_inventory"
local OVEN_SLOTS <const> = 40

local TRUNK_REACH <const> = 3.5

local function findClosestTrunk()
    local playerCoords = CPlayer().Coords
    local vehicles = GAME.GetVehicles()
    local closest, closestDistance = nil, CFG.ClosestVehiclesMinDistance

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local distance = #(GetEntityCoords(vehicle) - playerCoords)
        local lockStatus = GetVehicleDoorLockStatus(vehicle)
        local isOpen = lockStatus == 0 or lockStatus == 1 or lockStatus == 5

        if distance < closestDistance and isOpen and NetworkGetEntityIsNetworked(vehicle) and vehicleMod.IsNearVehicleTrunk(vehicle, TRUNK_REACH) then
            closest, closestDistance = vehicle, distance
        end
    end

    return closest
end

local TRUNK_ANSWER_TIMEOUT <const> = 3000

local function openTrunk(vehicle)
    local answer = promise.new()
    local timedOut = false

    vehicleMod.OpenVehicleInventory('trunk', vehicle, function(trunk)
        if timedOut then
            trunk.hooks.closed()
            return
        end

        answer:resolve(trunk)
    end, nil, function()
        answer:resolve(false)
    end)

    SEED.SetTimeout(TRUNK_ANSWER_TIMEOUT, function()
        timedOut = true
        answer:resolve(false)
    end)

    return Citizen.Await(answer) or nil
end

function m.OpenOven(propData)
    m:ThreadNow(function()
        local vehicle = findClosestTrunk()
        local trunk = vehicle and openTrunk(vehicle)
        local trunkNetId = trunk and NetworkGetNetworkIdFromEntity(vehicle)

        local accepts = { "seizure" }

        for itemName in pairs(burnableItems) do
            accepts[#accepts + 1] = itemName
        end

        local oven = {
            id = OVEN_SECTION_ID,
            name = i18n('ovens_destruction_oven', m.FindMemberSociety(propData.societies).name),
            maxWeight = 0.0,
            slots = OVEN_SLOTS,
            items = {},
            accepts = accepts,
            burns = true,
            hooks = {
                ['addTargetItem'] = function(data, cb)
                    local fromTrunk = trunk ~= nil and tostring(data.fromInventoryId) == tostring(trunk.id)

                    if data.fromInventoryId and not fromTrunk then
                        cb('err')
                        return
                    end

                    if not burnableItems[data.name] and data.name ~= "seizure" then
                        GAME.Notification(i18n('ovens_cannot_burn_item'))
                        cb('err')
                        return
                    end

                    m:EmitServer('putItemInOven', propData.id, fromTrunk and trunkNetId or nil, data.name, data.amount, data.uniqueId)
                    cb()
                end
            }
        }

        inventory.OpenInventory({ extras = trunk and { trunk, oven } or { oven } })
    end)
end
