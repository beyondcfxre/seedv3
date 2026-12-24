--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    return
end

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local rageshit = Modules.Get("rageshit")

local emotes = Modules.Get('emotes-gta5')

local isDrugFxRunning = false
local isSnorting = false

local function resetDrug(drugCfg)
    drugCfg.timer = 0
    drugCfg.thread = nil
end

local drugsEffects = {
    speed = {
        duration = 5 * 60 * 1000,
        applyEffect = function(playerPed, drugEffect)
            m:Thread(function()
                while GetGameTimer() < drugEffect.timer and not CPlayer().Dead do
                    SetRunSprintMultiplierForPlayer(CPlayer().ID, 1.1)
                    rageshit.PauseRunSprintMultiplierNextFrame()
                    Wait(0)
                end

                resetDrug(drugEffect)
            end)
        end,
        thread = nil,
        timer = 0
    },
    heal = {
        duration = 5 * 60 * 1000,
        applyEffect = function(playerPed, drugEffect)
            m:Thread(function()
                local maxHealth = GetEntityMaxHealth(playerPed)
                while GetGameTimer() < drugEffect.timer and not CPlayer().Dead do
                    local baseHealth = GetEntityHealth(playerPed)
                    if baseHealth < maxHealth then
                        baseHealth = baseHealth + 1
                        SetEntityHealth(playerPed, baseHealth)
                    end

                    Wait(2000)
                end

                resetDrug(drugEffect)
            end)
        end,
        thread = nil,
        timer = 0
    }
}

local function resetVisualEffects()
    IO.Debug("Reset drug effect")
    isDrugFxRunning = false

    local playerPed = CPlayer().Ped

    ResetPedMovementClipset(playerPed, 0.2)
    CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, nil)
    SetPedIsDrunk(playerPed, false)
    SetPedMotionBlur(playerPed, false)
    ShakeGameplayCam("DRUNK_SHAKE", 0.0)

    AnimpostfxStop("DrugsMichaelAliensFightIn")
    AnimpostfxStop("DrugsMichaelAliensFight")
    AnimpostfxPlay("DrugsMichaelAliensFightOut", 2000, false)

    ClearTimecycleModifier()
end

local function applyVisualEffects(playerPed)
    local animSet <const> = 'move_m@drunk@verydrunk'
    local freeAnimSet = GAME.RequestAnimSet(animSet)

    SetPedMovementClipset(playerPed, animSet, 0.2)
    CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)
    freeAnimSet()

    AnimpostfxPlay("DrugsMichaelAliensFightIn", 5000, false)
    SetTransitionTimecycleModifier("spectator5", 10.0)
    Wait(4500)

    SetPedMotionBlur(playerPed, true)
    SetPedIsDrunk(playerPed, true)
    ShakeGameplayCam("DRUNK_SHAKE", 1.0)

    AnimpostfxStop("DrugsMichaelAliensFightIn")
    AnimpostfxPlay("DrugsMichaelAliensFight", 1000, true)

    m:Thread(function()
        Wait(CFG.DrugFxDuration)
        resetVisualEffects()
    end)
end

local function smokeDrug(playerPed, drug, smokeStarted)
    local isJoint <const> = drug ~= nil and drug.consumption == 'joint'

    if isJoint then
        if not smokeStarted then
            emotes.StartSmoking('smokingJoint')
        end
    else
        TaskStartScenarioInPlace(playerPed, 'WORLD_HUMAN_SMOKING_POT', 0, true)
    end

    Wait(15000)

    if not isJoint then
        ClearPedTasksImmediately(playerPed)
    end
end

local function disableSnortControls()
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 23, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
end

local function playSnortAnimation()
    while isSnorting do
        Wait(100)
    end

    local dict <const> = 'gestures@miss@fbi_5'
    local clip <const> = 'fbi5_gesture_sniff'

    if not DoesAnimDictExist(dict) then
        return
    end

    isSnorting = true

    local ped <const> = CPlayer().Ped
    local freeAnimDict <const> = GAME.RequestAnimDict(dict)
    local duration <const> = math.floor(GetAnimDuration(dict, clip) * 1000)

    TaskPlayAnim(ped, dict, clip, 4.0, -4.0, duration, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HIDE_WEAPON | rageE.AF.NOT_INTERRUPTABLE, 0.0, false, false, false)
    freeAnimDict()

    local endsAt <const> = GetGameTimer() + duration

    while GetGameTimer() < endsAt and not CPlayer().Dead do
        disableSnortControls()
        SetPedMaxMoveBlendRatio(ped, 1.0)
        Wait(0)
    end

    StopAnimTask(ped, dict, clip, 2.0)
    isSnorting = false
end

m:OnNet("consumingDrug", function(drugType, smokeStarted)
    local drug = m.GetDrug(drugType)
    local isSnort <const> = drug ~= nil and drug.consumption == 'snort'

    if isSnort then
        playSnortAnimation()
    end

    local playerPed = CPlayer().Ped

    if not isDrugFxRunning then
        isDrugFxRunning = true

        if not isSnort then
            smokeDrug(playerPed, drug, smokeStarted)
        end

        applyVisualEffects(playerPed)
    end

    local drugEffect = drug and drugsEffects[drug.effect]
    if not drugEffect then
        return
    end

    local duration = drugEffect.duration
    drugEffect.timer = GetGameTimer() + duration

    if not drugEffect.thread then
        drugEffect.thread = true
        drugEffect.applyEffect(playerPed, drugEffect)
    end
end)
