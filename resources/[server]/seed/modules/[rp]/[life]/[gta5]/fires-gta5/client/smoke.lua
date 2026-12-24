--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local SMOKE <const> = {
    asset = 'core',
    effect = 'exp_grd_grenade_smoke',
    colour = vec3(0.50, 0.50, 0.53),
    zOffset = 0.6,
    minScale = 0.60,
    maxScale = 2.00,
    minAlpha = 0.10,
    maxAlpha = 0.55,
    healthCurve = 0.85,

    burn = {
        radius = 0.8,
        healthDamagePerSecond = 18.0,
    },

    damage = {
        radius = 10.0,
        healthDamagePerSecond = 5.0,
        checkInterval = 750,
        tankDuration = 290,
        gracePeriod = 10,
        animRadius = 5.0,
        animDict = 'anim@heists@ornate_bank@thermal_charge',
        animName = 'cover_eyes_loop',
        animPlayDuration = 2000,
        animIntervalMin = 6000,
        animIntervalMax = 14000,
    }
}

local DRAIN_PER_TICK <const> = (100.0 * SMOKE.damage.checkInterval) / (SMOKE.damage.tankDuration * 1000.0)
local DAMAGE_TICK_SCALE <const> = SMOKE.damage.checkInterval / 1000.0

local scbaOn = false
local tankRemaining = 0
local isThreadActive = false

local inFireZones = {}
local damageThreadActive = false

local smokeExposureStart = nil
local smokeFXActive = false
local smokeAnimActive = false

local smokeAssetRefs = 0

local function healthToSmoke(health)
    local t = math.max(0.0, math.min(1.0, health / 100.0)) ^ SMOKE.healthCurve
    local scale = SMOKE.minScale + (SMOKE.maxScale - SMOKE.minScale) * t
    local alpha = SMOKE.minAlpha + (SMOKE.maxAlpha - SMOKE.minAlpha) * t
    return scale, alpha
end

local function computeSmokeIntensity()
    local runningEvents = m.GetAllRunningFireEvents()
    if not next(runningEvents) then
        return 0.0, math.huge
    end

    local playerPos = CPlayer().Coords
    local intensity = 0.0
    local minDist = math.huge

    for _, fireEvent in pairs(runningEvents) do
        if fireEvent.fires then
            for i = 1, #fireEvent.fires do
                local fire = fireEvent.fires[i]
                if fire.health > 0 then
                    local dist = #(playerPos - fire.coords)
                    if dist < minDist then
                        minDist = dist
                    end
                    if dist < SMOKE.damage.radius then
                        intensity = intensity + (fire.health / 100.0) * (1.0 - dist / SMOKE.damage.radius)
                    end
                end
            end
        end
    end

    return intensity, minDist
end

local function waitWhileAnimActive(duration)
    local elapsed = 0
    while smokeAnimActive and elapsed < duration do
        Wait(100)
        elapsed = elapsed + 100
    end
end

local function startSmokeAnimThread(ped)
    if smokeAnimActive then
        return
    end

    smokeAnimActive = true

    m:Thread(function()
        local free = GAME.RequestAnimDict(SMOKE.damage.animDict)
        while smokeAnimActive do
            TaskPlayAnim(ped, SMOKE.damage.animDict, SMOKE.damage.animName, 8.0, -8.0, -1, 50, 0, false, false, false)
            waitWhileAnimActive(SMOKE.damage.animPlayDuration)

            StopAnimTask(ped, SMOKE.damage.animDict, SMOKE.damage.animName, 1.0)
            waitWhileAnimActive(math.random(SMOKE.damage.animIntervalMin, SMOKE.damage.animIntervalMax))
        end

        StopAnimTask(ped, SMOKE.damage.animDict, SMOKE.damage.animName, 1.0)
        free()
    end)
end

local function applySmokeFX(ped, showAnim)
    if not smokeFXActive then
        smokeFXActive = true
        smokeExposureStart = GetGameTimer()
        GAME.Notification('~y~Vous respirez de la fumée.')
    end

    if showAnim then
        startSmokeAnimThread(ped)
    elseif smokeAnimActive then
        smokeAnimActive = false
        StopAnimTask(ped, SMOKE.damage.animDict, SMOKE.damage.animName, 1.0)
    end
end

local function clearSmokeFX(ped)
    if not smokeFXActive then
        return
    end

    smokeFXActive = false
    smokeAnimActive = false
    smokeExposureStart = nil

    if ped then
        StopAnimTask(ped, SMOKE.damage.animDict, SMOKE.damage.animName, 1.0)
    end
end

local function initSCBAThread()
    if isThreadActive then
        return
    end

    isThreadActive = true

    local bar = GAME.ProgressTimerBar('Oxygène restant', 'info')

    m:Thread(function()
        while scbaOn do
            bar:Percentage(tankRemaining / 100.0)
            bar:Draw(14.0)
            Wait(0)
        end
    end)

    m:Thread(function()
        while scbaOn do
            tankRemaining = tankRemaining - DRAIN_PER_TICK

            if tankRemaining <= 0 then
                tankRemaining = 0
                m.TakeOffSCBA()
                GAME.Notification('~r~Votre SCBA est vide !')
            end

            Wait(500)
        end

        isThreadActive = false
    end)
end

local function startSmokeDamageThread()
    if damageThreadActive then
        return
    end

    damageThreadActive = true

    m:Thread(function()
        local Player = CPlayer()

        while next(inFireZones) do
            Wait(SMOKE.damage.checkInterval)

            if Player.InVehicle then
                clearSmokeFX(Player.Ped)
                goto continue
            end

            local intensity, minDist = computeSmokeIntensity()

            if minDist <= SMOKE.burn.radius then
                local burn = math.floor(SMOKE.burn.healthDamagePerSecond * DAMAGE_TICK_SCALE)
                if burn > 0 then
                    SetEntityHealth(Player.Ped, Player.Health - burn)
                end
            end

            if not scbaOn and intensity > 0 then
                local exposureElapsed = smokeFXActive and (GetGameTimer() - smokeExposureStart) or 0
                local pastGracePeriod = exposureElapsed >= SMOKE.damage.gracePeriod * 1000

                applySmokeFX(Player.Ped, pastGracePeriod or minDist <= SMOKE.damage.animRadius)

                if pastGracePeriod then
                    local damage = math.floor(intensity * SMOKE.damage.healthDamagePerSecond * DAMAGE_TICK_SCALE)
                    if damage > 0 then
                        SetEntityHealth(Player.Ped, Player.Health - damage)
                    end
                end
            else
                clearSmokeFX(Player.Ped)
            end

            ::continue::
        end

        clearSmokeFX(Player.Ped)
        damageThreadActive = false
    end)
end

function m.IsScbaOn()
    return scbaOn
end

function m.SpawnFireSmoke(coords, health)
    GAME.RequestNamedPtfxAsset(SMOKE.asset)
    smokeAssetRefs = smokeAssetRefs + 1

    SetPtfxAssetNextCall(SMOKE.asset)
    local handle = StartParticleFxLoopedAtCoord(SMOKE.effect, coords.x, coords.y, coords.z + SMOKE.zOffset, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
    if not handle then
        smokeAssetRefs = smokeAssetRefs - 1
        return nil
    end

    SetParticleFxLoopedColour(handle, SMOKE.colour.x, SMOKE.colour.y, SMOKE.colour.z, false)

    local scale, alpha = healthToSmoke(health or 100)
    SetParticleFxLoopedScale(handle, scale)
    SetParticleFxLoopedAlpha(handle, alpha)

    return handle
end

function m.UpdateFireSmoke(handle, health)
    if not handle then
        return
    end

    local scale, alpha = healthToSmoke(health)
    SetParticleFxLoopedScale(handle, scale)
    SetParticleFxLoopedAlpha(handle, alpha)
end

function m.RemoveFireSmoke(handle)
    if not handle then
        return
    end

    StopParticleFxLooped(handle, false)
    RemoveParticleFx(handle, true)

    smokeAssetRefs = math.max(0, smokeAssetRefs - 1)
    if smokeAssetRefs == 0 then
        RemoveNamedPtfxAsset(SMOKE.asset)
    end
end

function m.TakeOffSCBA()
    if not scbaOn then
        return
    end

    scbaOn = false
    m:EmitServer('takeOffSCBA', math.max(0, math.floor(tankRemaining)))
    tankRemaining = 0
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `scba_item` then
        return
    end

    SetEntityCompletelyDisableCollision(netAttachedEntity.handle, false, true)
end)

m:OnNet('putSCBA', function(currentDur)
    scbaOn = true
    tankRemaining = currentDur
    clearSmokeFX(CPlayer().Ped)
    initSCBAThread()
end)

m:OnNet('takeOffSCBA', m.TakeOffSCBA)

m:On('fires:entered', function(eventId)
    inFireZones[eventId] = true
    startSmokeDamageThread()
end)

m:On('fires:left', function(eventId)
    inFireZones[eventId] = nil
end)