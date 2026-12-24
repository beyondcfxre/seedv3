--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("inventory")

local ui = Modules.Get("ui")

local OVERLOAD_NONE <const>, OVERLOAD_LIGHT <const>, OVERLOAD_HEAVY <const> = 0, 1, 2
local HEAVY_MOVE_RATE <const> = 0.65

local overloadLevel = OVERLOAD_NONE

function m.GetOverloadMaxWeight(inventoryId, maxWeight)
    if inventoryId == CPlayer.GetCharacterInventoryId() then
        return maxWeight + GlobalCFG.OverloadLightWeight + GlobalCFG.OverloadHeavyWeight
    end

    return maxWeight
end

function m.IsOverloaded()
    return overloadLevel ~= OVERLOAD_NONE
end

function m.GetOverloadLevel()
    return overloadLevel
end

local function overloadThread()
    local lastVehicle = 0

    while overloadLevel ~= OVERLOAD_NONE do
        local ped = CPlayer().Ped

        SetPedMaxMoveBlendRatio(ped, 1.0)
        DisableControlAction(0, rageE.Controls.INPUT_JUMP, true)

        if overloadLevel == OVERLOAD_HEAVY then
            SetPedMoveRateOverride(ped, HEAVY_MOVE_RATE)
        end

        local vehicle = GetVehiclePedIsTryingToEnter(ped)

        if vehicle ~= 0 then
            ClearPedTasks(ped)

            if vehicle ~= lastVehicle then
                GAME.Notification(i18n("inventory_overload_no_vehicle"))
            end
        end

        lastVehicle = vehicle
        Wait(0)
    end
end

local function sendHudOverload(inventory)
    local overload = nil

    if overloadLevel ~= OVERLOAD_NONE then
        overload = {
            heavy = overloadLevel == OVERLOAD_HEAVY,
            excess = inventory:GetWeight() - inventory.maxWeight
        }
    end

    ui.SendHud({ action = "hud_setOverload", overload = overload })
end

local function getOverloadLevel(inventory)
    local excessWeight = Utils.Math.Round(inventory:GetWeight() - inventory.maxWeight, 2)

    if excessWeight <= 0 then
        return OVERLOAD_NONE
    end

    return excessWeight > GlobalCFG.OverloadLightWeight and OVERLOAD_HEAVY or OVERLOAD_LIGHT
end

local function refreshOverload(inventory)
    local level = getOverloadLevel(inventory)
    local oldLevel = overloadLevel

    overloadLevel = level

    if level ~= OVERLOAD_NONE or oldLevel ~= OVERLOAD_NONE then
        sendHudOverload(inventory)
    end

    if level == oldLevel then
        return
    end

    m:Emit("overloadUpdated", level, oldLevel)

    if level > oldLevel then
        GAME.Notification(level == OVERLOAD_HEAVY
            and i18n("inventory_overload_heavy")
            or i18n("inventory_overload_light"))
    end

    if oldLevel == OVERLOAD_NONE then
        m:ThreadNow(overloadThread)
    end
end

SEED.On("cinventory:init", function(inventory)
    if inventory.identifier ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    local function refresh()
        refreshOverload(inventory)
    end

    inventory:on("itemAdded", refresh)
    inventory:on("itemRemoved", refresh)
    inventory:on("item:amountUpdated", refresh)
    inventory:on("item:weightUpdated", refresh)
    inventory:on("maxWeightUpdated", refresh)
    inventory:on("cleared", refresh)
    refresh()
    sendHudOverload(inventory)
end)
