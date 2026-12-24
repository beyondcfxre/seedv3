--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()

local STUCK_STATE <const> = 'fuelNozzle'
local DROP_STATE <const> = 'fuelNozzleDrop'

local PROMPT_HINT_DISTANCE <const> = 4.0

local DROP_RANGE <const> = 80.0

local DROP_SETTLE_MS <const> = 2500

local WATCH_MS <const> = 1000

local stuck = {}

local dropped = {}

local watching = false

local function rearOf(vehicle)
    return GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -10.0, 0.0)
end

local function unstick(vehicle)
    local item <const> = stuck[vehicle]

    if not item then
        return
    end

    item.prompt:Remove()
    GAME.DeleteEntity(item.plug)

    stuck[vehicle] = nil
end

local function watch()
    if watching then
        return
    end

    watching = true

    m:Thread(function()
        while next(stuck) do
            for vehicle in pairs(stuck) do
                if not DoesEntityExist(vehicle) or not Entity(vehicle).state[STUCK_STATE] then
                    unstick(vehicle)
                end
            end

            Wait(WATCH_MS)
        end

        watching = false
    end)
end

local function stick(vehicle)
    if stuck[vehicle] then
        return
    end

    local bone <const>, offset <const> = m.GetNozzlePromptAnchor(vehicle, rearOf(vehicle))
    local netId <const> = NetworkGetNetworkIdFromEntity(vehicle)

    stuck[vehicle] = {
        plug = m.AttachNozzle(vehicle, rearOf(vehicle)),
        prompt = GAME.AddPrompt3D({
            text = i18n('fuel_unplug'),
            entity = vehicle,
            bone = bone,
            offset = offset,
            distance = CFG.PlugReach,
            hintDistance = PROMPT_HINT_DISTANCE,
            enabled = function()
                return CPlayer().OnFoot and not m.GetFuelSession()
            end,
            onInteract = function()
                m:TriggerServerCallback('dropNozzle', function(ok, err)
                    if not ok then
                        GAME.Notification(m.GetFuelError(err))
                    end
                end, netId)
            end
        })
    }

    watch()
end

local function entityOf(bagName)
    local giveUpAt <const> = GetGameTimer() + 5000
    local entity = GetEntityFromStateBagName(bagName)

    while (entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < giveUpAt do
        Wait(100)
        entity = GetEntityFromStateBagName(bagName)
    end

    return entity ~= 0 and DoesEntityExist(entity) and entity or nil
end

local function drop(vehicle)
    local offset <const> = m.GetNozzleOffset(vehicle, rearOf(vehicle))
    local point <const> = GetOffsetFromEntityInWorldCoords(vehicle, offset.x, offset.y, offset.z)
    local nozzle <const> = GAME.SpawnObject(CFG.NozzleModel, point, false, true, true, true)

    dropped[#dropped + 1] = nozzle

    SetEntityCollision(nozzle, true, true)
    FreezeEntityPosition(nozzle, false)
    ActivatePhysics(nozzle)

    Wait(DROP_SETTLE_MS)

    if DoesEntityExist(nozzle) then
        FreezeEntityPosition(nozzle, true)
    end

    Wait(CFG.DroppedNozzleLifetime)

    GAME.DeleteEntity(nozzle)
end

AddStateBagChangeHandler(STUCK_STATE, nil, function(bagName, _, value)
    m:Thread(function()
        local vehicle <const> = entityOf(bagName)

        if not vehicle then
            return
        end

        if value then
            stick(vehicle)
        else
            unstick(vehicle)
        end
    end)
end)

AddStateBagChangeHandler(DROP_STATE, nil, function(bagName, _, value)
    if not value then
        return
    end

    m:Thread(function()
        local vehicle <const> = entityOf(bagName)

        if vehicle and #(GetEntityCoords(vehicle) - CPlayer().Coords) <= DROP_RANGE then
            drop(vehicle)
        end
    end)
end)

m:OnStop(function()
    for vehicle in pairs(stuck) do
        unstick(vehicle)
    end

    for i = 1, #dropped do
        GAME.DeleteEntity(dropped[i])
    end
end)
