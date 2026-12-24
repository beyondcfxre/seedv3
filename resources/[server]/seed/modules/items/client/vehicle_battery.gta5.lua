--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local ELECTRIC_VEHICLES <const> = {
    NoBonnet = {`tezeract`, `cyclone`, `neon`},
    SpecificOffsets = {
        [`buffalo5`] = {y = 2.2},
        [`voltic`] = {y = 1.7, x = 0.7}
    },
    BackEngine = {
        [`surge`] = true,
        [`voltic`] = true
    }
}

local RECHARGE_WAIT_ANIMS <const> = {
    { "missclothing", "idle_storeclerk" },
    { "rcmnigel1cnmt_1c", "base" },
    { "rcmjosh1", "idle" }
}

local inventory = Modules.Get('inventory')

local vehicleMod = Modules.Get('vehicle')

local CONTROLS_FLAGS_WHILE_RECHARGING = (1 << 8) + (1 << 9)

local Player = CPlayer()

local showDebugMarker = false
local rechargingVehicle = false

m.vehicleBatteryInHand = false

local function debugRenderCoords(coords)
    showDebugMarker = true
    m:Thread(function()
        while showDebugMarker do
            DrawGlowSphere(coords.x, coords.y, coords.z, 0.5, 100, 120, 255, 0.5, false, true)
            Wait(0)
        end
    end)
end

local function calcHeadingFromCoords(srcCoords, targetCoords)
    local dir = targetCoords - srcCoords

    local heading = math.deg(math.atan(dir.y, dir.x))
    heading = (heading - 90.0) % 360.0
    return heading
end

local function blockControlsWhileRecharging()
    SetPlayerControl(Player.ID, false, CONTROLS_FLAGS_WHILE_RECHARGING)

    DisableControlAction(0, 22, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisablePlayerFiring(Player.Ped, true)
end

local function awaitPedAtCoords(firstCoords, secondCoords, lastHeading)
    local step = 0
    local stepsCoords = {firstCoords, secondCoords}
    local currentStepCoords = Player.Coords

    local function switchStep()
        step += 1
        local stepCoords = stepsCoords[step]
        if not stepsCoords[step] then
            return true
        end

        local lastStep = not stepsCoords[step + 1]
        local heading = lastStep and lastHeading or calcHeadingFromCoords(currentStepCoords, stepCoords)

        currentStepCoords = stepCoords

        TaskGoStraightToCoord(Player.Ped, currentStepCoords.x, currentStepCoords.y, currentStepCoords.z, 1.0, -1, heading, 0.2)

        return false
    end

    local p = promise.new()

    local stopControl <const> = GAME.GetControl('context_secondary')

    m:Thread(function()
        switchStep()
        local timeout = GetGameTimer() + 7500

        while true do
            if #(Player.Coords - currentStepCoords) <= 0.9 then
                local finished = switchStep()
                if finished then
                    while rechargingVehicle and GetScriptTaskStatus(Player.Ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= 7 do
                        Wait(0)
                    end

                    p:resolve(rechargingVehicle)
                    break
                end
            end

            if not rechargingVehicle then
                ClearPedTasksImmediately(Player.Ped)
                p:resolve(false)
                break
            end

            GAME.HelpText(i18n("items_battery_press_stop"))
            if stopControl:JustPressed() then
                p:resolve(false)
                break
            end

            if GetGameTimer() > timeout then
                p:resolve(false)
                break
            end

            blockControlsWhileRecharging()

            Wait(0)
        end
    end)

    local res = Citizen.Await(p)
    showDebugMarker = false
    return res
end

local function rechargeVehicle(vehicle, batteryInvItem)
    local p = promise.new()

    local stopControl <const> = GAME.GetControl('context_secondary')

    m:Thread(function()
        local addedKw = 0
        local lastKwTimer = GetGameTimer()

        while true do
            local timeNow = GetGameTimer()

            if IsDisabledControlPressed(0, 24) then
                local vehicleNewFuelLevel = vehicleMod.GetVehicleFuelLevel(vehicle) + addedKw
                local vehicleMaxFuelLevel = vehicleMod.GetVehicleMaxFuelLevel(vehicle)

                if vehicleNewFuelLevel >= vehicleMaxFuelLevel then
                    GAME.MissionText(i18n("items_battery_vehicle_full"))
                    p:resolve(addedKw)
                    break
                end

                if batteryInvItem.extra.kw == 0 or (vehicleNewFuelLevel + 1) > vehicleMaxFuelLevel then
                    p:resolve(addedKw)
                    break
                end

                if lastKwTimer + 1000 < timeNow then
                    lastKwTimer = timeNow
                    batteryInvItem.extra.kw = math.max(batteryInvItem.extra.kw - 1, 0)
                    addedKw = addedKw + 1
                end
            end

            GAME.MissionText(i18n("items_battery_charging", batteryInvItem.extra.kw, 20))

            GAME.HelpText(i18n("items_battery_help"))
            if stopControl:JustPressed() then
                p:resolve(addedKw)
                break
            end

            if not rechargingVehicle then
                p:resolve(addedKw)
                break
            end

            blockControlsWhileRecharging()

            Wait(0)
        end
    end)

    local addedKw <const> = Citizen.Await(p)

    return addedKw
end

local function getPlayerBatteryItem()
    local batteryInvItems = CPlayer.GetCharacterInventory():GetItems('vehicle_battery')
    local emptyBattery = nil

    for i = 1, #batteryInvItems do
        local batteryInvItem = batteryInvItems[i]
        local batteryKw = batteryInvItem?.extra?.kw
        if batteryKw ~= nil then
            if batteryKw > 0 then
                return batteryInvItem
            end

            emptyBattery = batteryInvItem
        end
    end

    return emptyBattery
end

local function removeVehicleBatteryInHand()
    m:EmitServer('removeVehicleBatteryNetEntity')
    m.vehicleBatteryInHand = false
end

local function initVehicleRecharge(vehicle)
    local batteryInvItem = getPlayerBatteryItem()
    if not batteryInvItem then
        GAME.Notification(i18n("items_battery_none"))
        return
    end

    local batteryKw = batteryInvItem.extra.kw
    if not batteryKw or batteryKw <= 0 then
        GAME.Notification(i18n("items_battery_empty"))
        return
    end

    local playerPed = Player.Ped
    local playerCoords = Player.Coords
    local vehicleModel = GetEntityModel(vehicle)
    local haveBonnet = not Utils.Table.Has(ELECTRIC_VEHICLES.NoBonnet, vehicleModel)

    local playerFirstCoords = playerCoords
    local playerSecondCoords = playerCoords

    local boneDoorIndex = nil
    local boneWorldCoords = nil

    if haveBonnet then
        local motorBone = ELECTRIC_VEHICLES.BackEngine[GetEntityModel(vehicle)] and 'boot' or 'bonnet'
        local boneIndex = GetEntityBoneIndexByName(vehicle, motorBone)
        boneWorldCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)
        local coordsValid = boneWorldCoords ~= vec3(0.0, 0.0, 0.0)

        if coordsValid then
            local specificVehicleOffsets = ELECTRIC_VEHICLES.SpecificOffsets[vehicleModel]
            local yOffset = specificVehicleOffsets and specificVehicleOffsets?.y or 1.95
            local xOffset = specificVehicleOffsets and specificVehicleOffsets?.x or 1.0

            local firstYOffset = motorBone == "bonnet" and yOffset or -yOffset
            local secondYOffset = motorBone == "bonnet" and yOffset - 0.15 or -(yOffset - 0.15)

            local xLeftOffset = xOffset
            local xRightOffset = -xOffset

            local vehicleHeading = GetEntityHeading(vehicle)
            local playerFirstCoordsLeft = GetOffsetFromCoordAndHeadingInWorldCoords(boneWorldCoords.x, boneWorldCoords.y, boneWorldCoords.z, vehicleHeading, xLeftOffset, firstYOffset, 0.0)
            local playerFirstCoordsRight = GetOffsetFromCoordAndHeadingInWorldCoords(boneWorldCoords.x, boneWorldCoords.y, boneWorldCoords.z, vehicleHeading, xRightOffset, firstYOffset, 0.0)
            local diffLeft = #(playerCoords - playerFirstCoordsLeft)
            local diffRight = #(playerCoords - playerFirstCoordsRight)

            playerFirstCoords = diffLeft < diffRight and playerFirstCoordsLeft or playerFirstCoordsRight
            playerSecondCoords = GetOffsetFromCoordAndHeadingInWorldCoords(boneWorldCoords.x, boneWorldCoords.y, boneWorldCoords.z, vehicleHeading, 0.0, secondYOffset, 0.0)

            boneDoorIndex = motorBone == "bonnet" and 4 or 5
        end

        if DEV then
            debugRenderCoords(playerFirstCoords)
            debugRenderCoords(playerSecondCoords)
        end
    end

    local putBatteryAnimDict = "amb@prop_human_bum_bin@base"
    local putBatteryAnimName = "base"
    local freePutBatteryAnim = GAME.RequestAnimDict(putBatteryAnimDict)

    local waitAnimCfg = RECHARGE_WAIT_ANIMS[math.random(1, #RECHARGE_WAIT_ANIMS)]
    local waitRechargeAnimDict = waitAnimCfg[1]
    local waitRechargeAnimName = waitAnimCfg[2]
    local freeWaitRechargeAnim = GAME.RequestAnimDict(waitRechargeAnimDict)

    local vehicleCurrentKW = vehicleMod.GetVehicleFuelLevel(vehicle)

    GAME.StartPedSequenceTask(playerPed, function()
        rechargingVehicle = true
        if haveBonnet then
            local success = awaitPedAtCoords(playerFirstCoords, playerSecondCoords, calcHeadingFromCoords(playerSecondCoords, boneWorldCoords))
            if not success then
                removeVehicleBatteryInHand()
                GAME.Notification(i18n("items_battery_cancelled"))
                return
            end

            vehicleMod.ToggleVehicleDoorPhysically(vehicle, boneDoorIndex)
        end

        local animFlags = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
        FreezeEntityPosition(playerPed, true)
        TaskPlayAnim(playerPed, putBatteryAnimDict, putBatteryAnimName, 8.0, -8.0, -1, animFlags, 0, false, false, false, false)
        Wait(1500)
        ClearPedSecondaryTask(playerPed)
        Wait(0)
        TaskPlayAnim(playerPed, waitRechargeAnimDict, waitRechargeAnimName, 8.0, -8.0, -1, animFlags, 0, false, false, false, false)

        local rechargedKw = rechargeVehicle(vehicle, batteryInvItem)
        if rechargedKw and rechargedKw > 0 then
            vehicleMod.SetVehicleFuelLevel(vehicle, vehicleCurrentKW + rechargedKw)
            m:EmitServer('vehicleBatteryConsummed', batteryInvItem.uniqueId, rechargedKw)
            batteryInvItem:emit('extraUpdated', 'kw', { new = batteryKw - rechargedKw, old = batteryKw })
            GAME.Notification(i18n("items_battery_done", tostring(rechargedKw)), rechargedKw)
        else
            GAME.Notification(i18n("items_battery_charge_cancelled"))
        end

        SetPlayerControl(CPlayer().ID, true, CONTROLS_FLAGS_WHILE_RECHARGING)
        removeVehicleBatteryInHand()

        if haveBonnet then
            vehicleMod.ToggleVehicleDoorPhysically(vehicle, boneDoorIndex)
        end

        freePutBatteryAnim()
        freeWaitRechargeAnim()
    end)

    FreezeEntityPosition(playerPed, false)
    rechargingVehicle = false
    ClearPedSecondaryTask(playerPed)
    SetPlayerControl(CPlayer().ID, true, CONTROLS_FLAGS_WHILE_RECHARGING)
end

local function vehicleBatteryEquippedTick()
    if not m.vehicleBatteryInHand then
        return
    end

    local prompts = inventory.AddNearbyPrompts({
        targets = 'vehicle',
        label = i18n('items_battery_recharge_vehicle'),
        distance = 2.0,
        canTarget = function(vehicle)
            return vehicleMod.IsVehicleElectric(vehicle)
        end,
        enabled = function()
            return not rechargingVehicle
        end,
        onInteract = function(vehicle)
            m:Thread(function()
                initVehicleRecharge(vehicle)
            end)
        end
    })

    m:Thread(function()
        while m.vehicleBatteryInHand do
            prompts.Update()
            Wait(100)
        end

        prompts.Clear()
    end)
end

m:OnNet('useVehicleBattery', function()
    m.vehicleBatteryInHand = not m.vehicleBatteryInHand
    local takeVehicleBatteryAnimDict = "weapons@holster_1h"
    local takeVehicleBatteryAnimName = "holster"
    local freetakeVehicleBatteryAnimName = GAME.RequestAnimDict(takeVehicleBatteryAnimDict)

    TaskPlayAnim(Player.Ped, takeVehicleBatteryAnimDict, takeVehicleBatteryAnimName, 8.0, -8.0, -1, 0, 0.0, false, false, false)
    while IsEntityPlayingAnim(Player.Ped, takeVehicleBatteryAnimDict, takeVehicleBatteryAnimName, 3) do
        Wait(0)
    end

    freetakeVehicleBatteryAnimName()
    vehicleBatteryEquippedTick()
end)

AddEventHandler('entityDamaged', function(victim)
    if rechargingVehicle and victim == Player.Ped then
        rechargingVehicle = false
    end
end)
