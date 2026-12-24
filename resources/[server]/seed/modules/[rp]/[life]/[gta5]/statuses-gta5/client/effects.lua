--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')
local CFG = m:CFG()

m.statusesEffects = {}

local function registerStatusEffect(statusType, cb)
    m.statusesEffects[statusType] = cb
end

m.RegisterStatusEffect = registerStatusEffect

if MATCH_PROJECT('rp:ninja') then
    return
end

local isAlcoholEffectActive = false
local isFirstFoodEffectActive, isSecondFoodEffectActive = false, false

local function isFoodAtOrUnderValue(value)
    local charactersStatuses = m.GetCharacterStatuses()
    if not charactersStatuses then
        return false
    end

    return (charactersStatuses['hunger'].amount <= value) or (charactersStatuses['thirst'].amount <= value)
end

local function handleFoodEffect()
    if isFoodAtOrUnderValue(CFG.MinFirstFoodEffectValue) and not isFirstFoodEffectActive then
        ShakeGameplayCam('HAND_SHAKE', CFG.FirstEffectCamShakeIntensity)
        isFirstFoodEffectActive = true
    elseif not isFoodAtOrUnderValue(CFG.MinFirstFoodEffectValue) and isFirstFoodEffectActive then
        StopGameplayCamShaking(true)
        isFirstFoodEffectActive = false
    end

    if isFoodAtOrUnderValue(CFG.MinSecondFoodEffectValue) and not isSecondFoodEffectActive then
        isSecondFoodEffectActive = true

        local playerPed = CPlayer().Ped
        while isSecondFoodEffectActive do
            GAME.HelpText(i18n('no_more_energy'))
            SetPedMaxMoveBlendRatio(playerPed, 0.2)
            DisableControlAction(0, 22, true)
            Wait(0)
        end
    elseif not isFoodAtOrUnderValue(CFG.MinSecondFoodEffectValue) and isSecondFoodEffectActive then
        isSecondFoodEffectActive = false
    end
end

registerStatusEffect('hunger', handleFoodEffect)
registerStatusEffect('thirst', handleFoodEffect)

registerStatusEffect('alcohol', function(amount)
    local playerPed = CPlayer().Ped

    if amount >= CFG.MinAlcoholEffectValue and not isAlcoholEffectActive then
        local animSet <const> = 'move_m@drunk@verydrunk'
        local freeAnimSet = GAME.RequestAnimSet(animSet)

        SetPedMovementClipset(playerPed, animSet, 0.2)
        SetTimecycleModifier('spectator5')
        SetPedMotionBlur(playerPed, true)
        SetPedIsDrunk(playerPed, true)

        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)
        freeAnimSet()
        isAlcoholEffectActive = true
    elseif amount < CFG.MinAlcoholEffectValue and isAlcoholEffectActive then
        ResetPedMovementClipset(playerPed, 0.2)
        ClearTimecycleModifier()
        SetPedMotionBlur(playerPed, false)
        SetPedIsDrunk(playerPed, false)
        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, nil)
        isAlcoholEffectActive = false
    end
end)

local worldEditorMod <const> = Modules.Get('world-editor')

local LOW_NEED_PERCENT <const> = 20
local FOOD_PLACE_CHECK_MS <const> = 2000

local NEEDS <const> = { 'hunger', 'thirst' }

local SWITCH_RATIO <const> = 0.8

local FOOD_PLACE_KINDS <const> = {
    {
        nodeType = 'restaurant',
        range = 1000.0,
        isServing = function(node)
            return node.blipInfo ~= nil and node.blipInfo.isOpened == true
        end,
        notification = function(need)
            return need == 'thirst' and i18n('thirst_nearest_restaurant') or i18n('hunger_nearest_restaurant')
        end
    },
    {
        nodeType = 'groceries',
        isServing = function(node)
            return not node.notified
        end,
        notification = function(need)
            return need == 'thirst' and i18n('thirst_nearest_grocery') or i18n('hunger_nearest_grocery')
        end
    }
}

local shownPlace = nil

local function blipOf(node)
    local worldBlip <const> = node.blip
    return worldBlip and worldBlip.blip and worldBlip or nil
end

local function hideFoodPlace()
    local place <const> = shownPlace
    local worldBlip <const> = place and blipOf(place.node)

    shownPlace = nil

    if not worldBlip then
        return
    end

    worldBlip.blip:SetFlashes(worldBlip.flashes == true)

    if not place.node.notified then
        worldBlip.blip:SetAsShortRange(worldBlip.shortRange ~= false)
    end
end

local function showFoodPlace(node, kind)
    if shownPlace and shownPlace.node == node then
        return
    end

    hideFoodPlace()

    shownPlace = { node = node, kind = kind }
    node.blip.blip:SetAsShortRange(false):SetFlashes(true)
end

local function distanceTo(node, kind, playerCoords)
    local worldBlip <const> = blipOf(node)

    if not worldBlip or not kind.isServing(node) then
        return nil
    end

    local distance <const> = #(worldBlip.coords.xy - playerCoords)

    if kind.range and distance > kind.range then
        return nil
    end

    return distance
end

local function nearestPlace(kind, playerCoords)
    local manager <const> = worldEditorMod.GetNodeManager(kind.nodeType)
    local nearest, nearestDistance = nil, nil

    if not manager then
        return nil, nil
    end

    for _, node in pairs(manager:GetAllNodes()) do
        local distance <const> = distanceTo(node, kind, playerCoords)

        if distance and (not nearestDistance or distance < nearestDistance) then
            nearest, nearestDistance = node, distance
        end
    end

    return nearest, nearestDistance
end

local function lowNeed()
    local characterStatuses <const> = m.GetCharacterStatuses()

    if not characterStatuses then
        return nil
    end

    for _, statusType in ipairs(NEEDS) do
        local status <const> = characterStatuses[statusType]

        if status and status.maximum and status.maximum > 0
            and status.amount * (100 / status.maximum) <= LOW_NEED_PERCENT then
            return statusType
        end
    end
end

local function checkFoodPlace()
    local need <const> = lowNeed()

    if not need then
        hideFoodPlace()
        return
    end

    local playerCoords <const> = CPlayer().Coords.xy

    for _, kind in ipairs(FOOD_PLACE_KINDS) do
        local nearest, nearestDistance = nearestPlace(kind, playerCoords)

        if nearest then
            local shownDistance <const> = shownPlace and shownPlace.kind == kind
                and distanceTo(shownPlace.node, kind, playerCoords)

            if shownDistance and nearestDistance >= shownDistance * SWITCH_RATIO then
                return
            end

            local wasShown <const> = shownPlace ~= nil

            showFoodPlace(nearest, kind)

            if not wasShown then
                GAME.Notification(kind.notification(need))
            end

            return
        end
    end

    hideFoodPlace()
end

m:Thread(function()
    while true do
        checkFoodPlace()
        Wait(FOOD_PLACE_CHECK_MS)
    end
end)

m:OnStop(hideFoodPlace)