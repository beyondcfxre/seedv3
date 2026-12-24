--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not MATCH_PROJECT('rp:life') then return end

local m = iAm('statuses-gta5')
local CFG = m:CFG()

local ui = Modules.Get("ui")

local FULL <const> = 100.0
local RUN_MOVE_BLEND_RATIO <const> = 2.0
local LEVEL_EPSILON <const> = 0.001
local HUD_RESYNC_MS <const> = 1000
local HUD_TOLERANCE <const> = 0.5
local ARMED_RANGED <const> = 2 | 4
local SET_PLAYER_UNDERWATER_BREATH_PERCENT_REMAINING <const> = 0xA0D3E4F7AAFB7E78

local MELEE_CONTROLS <const> = {
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_MELEE_ATTACK1,
    rageE.Controls.INPUT_MELEE_ATTACK2
}

local SWING_CONTROLS <const> = {
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_ATTACK2
}

local sprintDrainRate, sprintRefillRate, breathDrainRate, breathRefillRate, meleeRefillRate

local function readRates()
    sprintDrainRate = FULL * 1000 / CFG.SprintDrainMs
    sprintRefillRate = FULL * 1000 / CFG.SprintRefillMs
    breathDrainRate = FULL * 1000 / CFG.BreathDrainMs
    breathRefillRate = FULL * 1000 / CFG.BreathRefillMs
    meleeRefillRate = FULL * 1000 / CFG.MeleeRefillMs
end

readRates()

m:On('settingsInit', readRates)
m:On('settingsChanged', readRates)

local sprint = FULL
local sprintRate = 0.0
local sprintLocked = false
local climbing = false
local jumping = false
local lastSpentAt = 0
local swimming = false
local holdingBreath = false
local breath = FULL
local breathRate = 0.0
local tankLevel = nil
local tankDrainRate = nil

local melee = FULL
local meleeRate = 0.0
local lastPunchEndedAt = -CFG.MeleeRefillDelayMs
local performing = false
local punchPlaying = false
local combat = false
local gateOpen = true
local gateCost = CFG.PunchCost
local clickFrame = -2
local clickCost = CFG.PunchCost
local hurtFrame = -2
local lastToughness = 0

local sprintingThisFrame = nil

local sent = { onFoot = nil, at = 0 }

local function isStrikePressed(swings)
    for i = 1, #MELEE_CONTROLS do
        if IsDisabledControlJustPressed(0, MELEE_CONTROLS[i]) then
            return true
        end
    end

    if swings then
        for i = 1, #SWING_CONTROLS do
            if IsDisabledControlJustPressed(0, SWING_CONTROLS[i]) then
                return true
            end
        end
    end

    return false
end

local function disableControls(controls)
    for i = 1, #controls do
        DisableControlAction(0, controls[i], true)
    end
end

function m.CanClimb()
    return sprint + LEVEL_EPSILON >= CFG.ClimbCost
end

function m.CanJump()
    return sprint + LEVEL_EPSILON >= CFG.JumpCost
end

local function divingTankDrainRate()
    local diving <const> = Modules.Get("diving-gta5")
    local cfg <const> = diving and diving:CFG()
    local seconds <const> = cfg and tonumber(cfg.DivingMaskTankDuration)

    return seconds and seconds > 0 and FULL / seconds or nil
end

local function updateSprint(player, onFoot, dt)
    local ped = player.Ped

    RestorePlayerStamina(player.ID, 1.0)

    local wasClimbing = climbing
    climbing = onFoot and IsPedClimbing(ped) and not (
        GetIsTaskActive(ped, rageE.TaskTypes.GoToAndClimbLadder)
        or GetIsTaskActive(ped, rageE.TaskTypes.ClimbLadderFully)
        or GetIsTaskActive(ped, rageE.TaskTypes.ClimbLadder)
        or GetPedConfigFlag(ped, rageE.PedConfigFlags.IsClimbingLadder, true)
    )

    if climbing and not wasClimbing then
        sprint = math.max(0.0, sprint - CFG.ClimbCost)
        sprintLocked = sprintLocked or sprint <= 0.0
    end

    local wasJumping = jumping
    jumping = onFoot and IsPedJumping(ped)

    if jumping and not wasJumping then
        sprint = math.max(0.0, sprint - CFG.JumpCost)
        sprintLocked = sprintLocked or sprint <= 0.0
    end

    if onFoot and not jumping and not m.CanJump() then
        SetPedResetFlag(ped, rageE.PedResetFlags.DisablePlayerJumping, true)
    end

    swimming = onFoot and IsPedSwimming(ped)
    local underwater <const> = swimming and IsPedSwimmingUnderWater(ped)
    local scuba <const> = swimming and GetPedConfigFlag(ped, rageE.PedConfigFlags.IsScuba, true)
    holdingBreath = underwater and not scuba
    tankDrainRate = scuba and divingTankDrainRate() or nil
    tankLevel = underwater and scuba and ui.GetOxygenTank() or nil

    if holdingBreath then
        breath = math.max(0.0, breath - breathDrainRate * dt / 1000)
        breathRate = breath > 0.0 and -breathDrainRate or 0.0

        Citizen.InvokeNative(SET_PLAYER_UNDERWATER_BREATH_PERCENT_REMAINING, player.ID, breath > 0.0 and 100.0 or 0.0)
    else
        breath = math.min(FULL, breath + breathRefillRate * dt / 1000)
        breathRate = breath < FULL and breathRefillRate or 0.0
    end

    sprintingThisFrame = nil

    local drainRate = tankDrainRate

    if not drainRate and onFoot and not sprintLocked then
        sprintingThisFrame = IsPedSprinting(ped)
        drainRate = sprintingThisFrame and sprintDrainRate
    end

    local airborne <const> = onFoot and not swimming and (jumping or climbing or (sprint < FULL and (IsPedFalling(ped) or IsEntityInAir(ped))))
    local now <const> = GetGameTimer()

    if drainRate or airborne then
        lastSpentAt = now
    end

    if drainRate then
        sprint = math.max(0.0, sprint - drainRate * dt / 1000)
        sprintRate = sprint > 0.0 and -drainRate or 0.0

        if sprint <= 0.0 then
            sprintLocked = true
        end
    elseif now - lastSpentAt < CFG.SprintRefillDelayMs then
        sprintRate = 0.0
    else
        sprint = math.min(FULL, sprint + sprintRefillRate * dt / 1000)
        sprintRate = sprint < FULL and sprintRefillRate or 0.0

        if sprintLocked and sprint >= CFG.SprintUnlockLevel then
            sprintLocked = false
        end
    end

    if sprintLocked then
        SetPedMaxMoveBlendRatio(ped, RUN_MOVE_BLEND_RATIO)
    end
end

local function updateMelee(player, fighting, now, dt)
    local ped = player.Ped
    local frame = GetFrameCount()
    local wasPerforming = performing

    performing = fighting and IsPedPerformingMeleeAction(ped)
    combat = fighting and (performing or IsPedInMeleeCombat(ped))

    local toughness = GetEntityHealth(ped) + GetPedArmour(ped)

    if toughness < lastToughness then
        hurtFrame = frame
    end

    lastToughness = toughness

    local swings = not IsPedArmed(ped, ARMED_RANGED)

    if fighting and gateOpen and isStrikePressed(swings) then
        clickFrame, clickCost = frame, gateCost
    end

    if performing and not wasPerforming then
        if frame - hurtFrame > 1 and frame - clickFrame <= 1 then
            melee = math.max(0.0, melee - clickCost)
            punchPlaying = true
        end
    elseif wasPerforming and not performing and punchPlaying then
        lastPunchEndedAt = now
        punchPlaying = false
    end

    local sprinting = false

    if not performing and not swimming then
        sprinting = sprintingThisFrame

        if sprinting == nil then
            sprinting = IsPedSprinting(ped)
        end
    end

    local cost = sprinting and CFG.SprintPunchCost or CFG.PunchCost
    local open = not fighting or (not performing and melee + LEVEL_EPSILON >= cost)

    if not open then
        disableControls(MELEE_CONTROLS)

        if swings then
            DisablePlayerFiring(player.ID, true)
            disableControls(SWING_CONTROLS)
        end
    end

    gateCost, gateOpen = cost, open

    local refilling = not performing and melee < FULL and now - lastPunchEndedAt >= CFG.MeleeRefillDelayMs

    if refilling then
        melee = math.min(FULL, melee + meleeRefillRate * dt / 1000)
    end

    meleeRate = (refilling and melee < FULL) and meleeRefillRate or 0.0
end

local function round(value)
    return math.floor(value * 100 + 0.5) / 100
end

local function predict(value, rate, elapsed)
    return math.max(0.0, math.min(FULL, value + rate * elapsed / 1000))
end

local function shownBreath()
    if tankLevel then
        return tankLevel, (tankDrainRate and tankLevel > 0.0) and -tankDrainRate or 0.0
    end

    if holdingBreath or breath < FULL then
        return breath, breathRate
    end

    return nil, 0.0
end

local function hudIsStale(onFoot, now)
    if onFoot ~= sent.onFoot then return true end
    if not onFoot then return false end

    local elapsed = now - sent.at
    local shownBreathLevel, shownBreathRate = shownBreath()

    return sprintRate ~= sent.sprintRate
        or meleeRate ~= sent.meleeRate
        or shownBreathRate ~= sent.breathRate
        or sprintLocked ~= sent.sprintLocked
        or combat ~= sent.combat
        or swimming ~= sent.swimming
        or (shownBreathLevel == nil) ~= (sent.breath == nil)
        or math.abs(predict(sent.sprint, sent.sprintRate, elapsed) - sprint) > HUD_TOLERANCE
        or math.abs(predict(sent.melee, sent.meleeRate, elapsed) - melee) > HUD_TOLERANCE
        or (shownBreathLevel ~= nil and math.abs(predict(sent.breath, sent.breathRate, elapsed) - shownBreathLevel) > HUD_TOLERANCE)
        or ((sprintRate ~= 0.0 or meleeRate ~= 0.0 or shownBreathRate ~= 0.0) and elapsed >= HUD_RESYNC_MS)
end

local function syncHud(onFoot, now)
    if not hudIsStale(onFoot, now) then return end

    local shownBreathLevel, shownBreathRate = shownBreath()
    local stamina

    if onFoot then
        stamina = {
            sprint = round(sprint),
            melee = round(melee),
            sprintRate = sprintRate,
            meleeRate = meleeRate,
            sprintLocked = sprintLocked,
            combat = combat,
            swimming = swimming,
            breath = shownBreathLevel and round(shownBreathLevel),
            breathRate = shownBreathRate
        }
    end

    sent = {
        onFoot = onFoot,
        at = now,
        sprint = sprint,
        melee = melee,
        breath = shownBreathLevel,
        sprintRate = sprintRate,
        meleeRate = meleeRate,
        breathRate = shownBreathRate,
        sprintLocked = sprintLocked,
        combat = combat,
        swimming = swimming
    }

    ui.SendHud({ action = "hud_setStamina", stamina = stamina })
end

local hasDuelStamina = LocalPlayer.state.duelStamina ~= nil

AddStateBagChangeHandler('duelStamina', nil, function(bagName, _, value)
    if GetPlayerFromStateBagName(bagName) == PlayerId() then
        hasDuelStamina = value ~= nil
    end
end)

m:Thread(function()
    ui.SetBreathOnStamina(true)

    local lastFrameAt = GetGameTimer()

    while true do
        local now = GetGameTimer()
        local dt = now - lastFrameAt
        lastFrameAt = now

        local player = CPlayer()
        local onFoot = not player.Dead and not player.InVehicle and (player.OnFoot or IsPedSwimming(player.Ped))
        local fighting = onFoot and not hasDuelStamina

        updateSprint(player, onFoot, dt)
        updateMelee(player, fighting, now, dt)
        syncHud(onFoot, now)

        Wait(0)
    end
end)
