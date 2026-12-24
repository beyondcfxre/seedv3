--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')
local CFG = m:CFG()

local inventoryMod = Modules.Get('inventory')
local pauseMenu = Modules.Get('pausemenu')

local currentConsumingItem = nil

local function abortConsuming()
    currentConsumingItem = nil
    inventoryMod.HideProgressBar()
    ClearPedTasks(CPlayer().Ped)
    m:EmitServer('statusItemUsageAborted')
end

SEED.On('inventory:handTaken', function(by)
    if by ~= 'consumable' and currentConsumingItem then
        abortConsuming()
    end
end)

m:OnNet('statusItemUsed', function(consumableName, label)
    local consumableData = m.GetConsumable(consumableName)
    if not consumableData then return end

    if currentConsumingItem then return end

    local playerPed = CPlayer().Ped
    local anim = consumableData.anim
    if not anim then return end

    currentConsumingItem = consumableName

    local freeAnimDict <const> = GAME.RequestAnimDict(anim.dict)
    TaskPlayAnim(playerPed, anim.dict, anim.name, 8.0, -8.0, -1, anim.flag or 0, 0.0, false, false, false)

    inventoryMod.ShowProgressBar(anim.minDuration, i18n('statuses_using'), label, false, true)

    local started = GetGameTimer()
    while (GetGameTimer() - started) < anim.minDuration and currentConsumingItem do
        DisableControlAction(0, 22, true)
        DisableControlAction(0, 23, true)
        DisableControlAction(0, 24, true)
        DisableControlAction(0, 25, true)
        DisableControlAction(0, 140, true)

        pauseMenu.CaptureEscape()

        if IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            abortConsuming()

            break
        end

        if not IsEntityPlayingAnim(playerPed, anim.dict, anim.name, 3) then
            TaskPlayAnim(playerPed, anim.dict, anim.name, 8.0, -8.0, -1, anim.flag or 0, 0.0, false, false, false)
        end

        Wait(0)
    end

    freeAnimDict()

    if not currentConsumingItem then return end

    currentConsumingItem = nil
    ClearPedTasks(playerPed)
    m:EmitServer('statusItemUsageDone')
end)

m:OnNet('healHealth', function(addedAmount)
    local playerPed = CPlayer().Ped
    local maxHealth = GetEntityMaxHealth(playerPed)
    local newHealth = addedAmount and GetEntityHealth(playerPed) + addedAmount or maxHealth
    if newHealth > maxHealth then
        newHealth = maxHealth
    end

    SetEntityHealth(playerPed, newHealth)
end)

local function registerAdditionalConsumable(consumable)
    if consumable.customAnim then
        m.SetAdditionalConsumable(consumable.name, { anim = m.MakeCustomAnim(consumable.customAnim, consumable.name, consumable.objectModel), statuses = consumable.statuses })
        return
    end

    local animFn <const> = m.ConsumablesAnimsPresets[consumable.animPreset]
    if not animFn then
        return
    end

    m.SetAdditionalConsumable(consumable.name, { anim = animFn(m.GetConsumableObjectModel(consumable.name, consumable.objectModel)), statuses = consumable.statuses })
end

m:OnNet('registerSingleAdditionalConsumable', registerAdditionalConsumable)

m:OnNet('registerAdditionalConsumables', function(additionalConsumables)
    for i = 1, #additionalConsumables do
        registerAdditionalConsumable(additionalConsumables[i])
    end
end)

SEED.OnNet('status:amountUpdated', function(statusType, amount)
    local characterStatuses = m.GetCharacterStatuses()
    if not characterStatuses then return end

    if characterStatuses[statusType] then
        characterStatuses[statusType].amount = amount
    end

    if m.statusesEffects[statusType] then
        m.statusesEffects[statusType](amount)
    end

    SEED.Emit('status:clientAmountUpdated', statusType, amount)
end)

SEED.OnNet('status:maximumUpdated', function(statusType, maximum)
    local characterStatuses = m.GetCharacterStatuses()
    if not characterStatuses then return end

    if characterStatuses[statusType] then
        characterStatuses[statusType].maximum = maximum
    end

    SEED.Emit('status:clientMaximumUpdated', statusType, maximum)
end)

SEED.OnNet('status:boostToggled', function(statusType, toggle, level)
    local characterStatuses = m.GetCharacterStatuses()
    if not characterStatuses then return end

    if characterStatuses[statusType] then
        characterStatuses[statusType].isBoostActivated = toggle
        characterStatuses[statusType].boostLevel = level
    end

    SEED.Emit('status:clientBoostToggled', statusType, toggle, level)
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end

    local characterStatuses = m.GetCharacterStatuses()

    for statusType, status in pairs(characterStatuses) do
        if m.statusesEffects[statusType] then
            m:Thread(function()
                m.statusesEffects[statusType](status.amount)
            end)
        end
    end

    m.StartStatusesTick()
end)

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemRemoved', function(invItem)
        if invItem.name ~= currentConsumingItem then
            return
        end

        abortConsuming()
    end)
end)
