--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local DISABLED_CONTROLS <const> = {
    21,
    22,
    23,
    24,
    36,
    37,
    44,
    45,
    75,
    140,
    141,
    142,
    257,
    263,
    264,
}

local SCENE_DISABLED_CONTROLS <const> = {
    25,
    30,
    31,
}

local INPUT_ATTACK <const> = 24

local WALK_MOVE_BLEND_RATIO <const> = 1.0
local INPUT_MOVE_LR <const> = 30
local INPUT_MOVE_UD <const> = 31

local DODGE_INPUT_THRESHOLD <const> = 0.5
local HIT_MAX_HEIGHT_DIFF <const> = 1.2
local STRIKE_START_GRACE_MS <const> = 300

local HUD_PUSH_DELAY_MS <const> = 100

local COUNTDOWN_AUDIO_BANK <const> = "HUD_321_GO"
local COUNTDOWN_BANK_TIMEOUT_MS <const> = 1000
local COUNTDOWN_BANK_RELEASE_DELAY_MS <const> = 2000

local combat = nil

local function clamp(value, min, max)
    if value < min then return min end
    if value > max then return max end
    return value
end

local function isFighting()
    return combat ~= nil and combat.active
end

local function getOpponentPed()
    if combat.session.opponentPed then
        return DoesEntityExist(combat.session.opponentPed) and combat.session.opponentPed or nil
    end

    local opponentPlayerId = GetPlayerFromServerId(combat.session.opponentServerId)
    if opponentPlayerId == -1 then
        return nil
    end

    local ped = GetPlayerPed(opponentPlayerId)
    return DoesEntityExist(ped) and ped or nil
end

local function getSendLeadMs()
    return combat.session.onStrike and 0 or CFG.NetSendLeadMs
end

local function report(eventName, ...)
    if not combat.session.onStrike then
        m:EmitServer(eventName, ...)
    end
end

local function spendStamina(cost)
    combat.stamina = clamp(combat.stamina - cost, 0, CFG.MaxStamina)
    combat.lastActionAt = GetGameTimer()
end

local function stopGuard()
    if not combat or not combat.guarding then
        return
    end

    combat.guarding = false
    combat.parryUntil = nil
    combat.guardResumeAt = nil
    combat.lastGuardStopAt = GetGameTimer()

    m.StopGuard(CPlayer().Ped)

    report('guard', false)
end

local function startGuard(withParry)
    if not isFighting() or combat.guarding or combat.exhausted or combat.strike then
        return
    end

    local now = GetGameTimer()
    if now < combat.lockedUntil or (now - combat.lastGuardStopAt) < CFG.NextGuardDelayMs then
        return
    end

    local parry = withParry and now >= combat.parryReadyAt

    combat.guarding = true
    combat.parryUntil = parry and now + CFG.ParryWindowMs or nil

    if parry then
        combat.parryReadyAt = now + CFG.ParryCooldownMs
    end

    report('guard', true, parry)

    m.PlayGuard(CPlayer().Ped)
end

local function pressGuard()
    if not isFighting() then
        return
    end

    combat.guardHeld = true
    startGuard(true)
end

local function releaseGuard()
    if not combat then
        return
    end

    combat.guardHeld = false
    stopGuard()
end

local function slip()
    if not isFighting() or combat.exhausted or combat.guarding or combat.strike then
        return
    end

    local now = GetGameTimer()
    if now < combat.lockedUntil or now < combat.slipReadyAt then
        return
    end

    if combat.stamina < CFG.SlipStaminaCost then
        return
    end

    local ped = CPlayer().Ped
    local horizontal = GetControlNormal(0, INPUT_MOVE_LR)
    local durationMs

    if horizontal <= -DODGE_INPUT_THRESHOLD then
        durationMs = m.PlayDodge(ped, 'left')
    elseif horizontal >= DODGE_INPUT_THRESHOLD then
        durationMs = m.PlayDodge(ped, 'right')
    elseif GetControlNormal(0, INPUT_MOVE_UD) >= DODGE_INPUT_THRESHOLD then
        durationMs = m.PlayDodge(ped, 'back')
    else
        local opponentPed = getOpponentPed()
        local incoming = opponentPed and m.GetPlayingStrike(opponentPed)

        durationMs = incoming and m.PlayReaction(ped, incoming.slip) or m.PlayDodge(ped, 'neutral')
    end

    spendStamina(CFG.SlipStaminaCost)
    m.PlaySfx('dodge')

    combat.slipUntil = now + CFG.SlipWindowMs
    combat.slipReadyAt = now + CFG.SlipCooldownMs
    combat.lockedUntil = now + math.min(durationMs, CFG.ReactMaxLockMs)

    report('slip')
end

local function throwStrike(input)
    local now = GetGameTimer()
    local ped = CPlayer().Ped
    local coords = GetEntityCoords(ped)
    local opponentPed = getOpponentPed()
    local opponentCoords = opponentPed and GetEntityCoords(opponentPed)
    local distance = opponentCoords and #(opponentCoords.xy - coords.xy) or math.huge

    local combo = combat.combo
    local comboDepth = (now - combo.lastAt) <= CFG.ComboWindowMs and combo.depth or nil
    local move = m.PickMove(input, comboDepth, distance, combo.lastMoveId)
    local cost = m.GetStrikeStaminaCost(move)

    if combat.stamina < cost or not m.AreStrikesLoaded() then
        return
    end

    spendStamina(cost)
    report('throw', move.id)

    local aim = nil
    if opponentCoords and distance > 0.01 then
        aim = vector2(opponentCoords.x - coords.x, opponentCoords.y - coords.y) / distance
        SetEntityHeading(ped, GetHeadingFromVector_2d(aim.x, aim.y))
    end

    local durationMs = m.PlayStrike(ped, move)
    m.PlayStrikeWhoosh(ped, move, true)

    local impactAt = now + durationMs * move.impact

    combat.strike = {
        move = move,
        startedAt = now,
        endsAt = now + durationMs,
        impactAt = impactAt,
        chainAt = now + durationMs * CFG.ChainPhase,
        sent = false,
        aim = aim,
        spacingSpeed = m.GetSpacingSpeed(distance, move, impactAt - getSendLeadMs() - now),
    }

    combo.depth = (comboDepth or 0) + 1
    combo.lastMoveId = move.id
    combo.lastAt = now

    combat.lastStrikeAt = now
end

local function requestStrike(input)
    if not isFighting() or combat.guarding then
        return
    end

    if combat.exhausted then
        return
    end

    local now = GetGameTimer()
    if now < combat.lockedUntil then
        return
    end

    if combat.strike and now < combat.strike.chainAt then
        combat.queued = input
        return
    end

    if (now - combat.lastStrikeAt) < CFG.MinStrikeGapMs then
        return
    end

    throwStrike(input)
end

local function isInContact(strike)
    local opponentPed = getOpponentPed()
    if not opponentPed then
        return false
    end

    local ped = CPlayer().Ped
    local offset = GetEntityCoords(opponentPed) - GetEntityCoords(ped)

    if math.abs(offset.z) > HIT_MAX_HEIGHT_DIFF then
        return false
    end

    local distance = #(offset.xy)
    if distance > strike.move.reach + CFG.HitTolerance then
        return false
    end

    if distance < 0.01 then
        return true
    end

    local aim = strike.aim or GetEntityForwardVector(ped)
    return (aim.x * offset.x + aim.y * offset.y) / distance >= CFG.HitFacingDot
end

function m.GetSpacingSpeed(distance, move, timeLeftMs)
    local gap = distance - move.reach
    if gap > CFG.HitTolerance or math.abs(gap) <= CFG.SpacingTolerance then
        return 0.0
    end

    return math.min(CFG.SpacingMaxSpeed, math.abs(gap) / math.max(0.05, timeLeftMs / 1000))
end

function m.KeepStrikeDistance(ped, targetPed, move, speed)
    local offset = GetEntityCoords(ped) - GetEntityCoords(targetPed)
    local distance = #(offset.xy)
    local gap = distance - move.reach

    if math.abs(gap) <= speed * GetFrameTime() or gap > CFG.HitTolerance or distance < 0.01 then
        return false
    end

    local push = (gap > 0 and -speed or speed) / distance
    local velocity = GetEntityVelocity(ped)
    SetEntityVelocity(ped, offset.x * push, offset.y * push, velocity.z)

    return true
end

local function updateStrike()
    local strike = combat.strike
    if not strike then
        return
    end

    local now = GetGameTimer()
    local ped = CPlayer().Ped

    local interrupted = (now - strike.startedAt) > STRIKE_START_GRACE_MS and not m.IsPlayingStrike(ped, strike.move)
    if now >= strike.endsAt or interrupted then
        combat.strike = nil

        if combat.queued then
            local input = combat.queued
            combat.queued = nil
            requestStrike(input)
        end

        return
    end

    if strike.spacingSpeed > 0.0 and not strike.sent then
        local opponentPed = getOpponentPed()

        if not opponentPed or not m.KeepStrikeDistance(ped, opponentPed, strike.move, strike.spacingSpeed) then
            strike.spacingSpeed = 0.0
        end
    end

    if not strike.sent and now >= strike.impactAt - getSendLeadMs() then
        strike.sent = true

        if isInContact(strike) then
            if combat.session.onStrike then
                combat.session.onStrike(strike.move)
            else
                m:EmitServer("strike", strike.move.id)
            end
        end
    end

    if combat.queued and now >= strike.chainAt then
        local input = combat.queued
        combat.queued = nil
        requestStrike(input)
    end
end

local function updateDefense()
    local now = GetGameTimer()

    if combat.parryUntil and now > combat.parryUntil then
        combat.parryUntil = nil
    end

    if combat.slipUntil and now > combat.slipUntil then
        combat.slipUntil = nil
    end

    if combat.guarding and combat.guardResumeAt and now >= combat.guardResumeAt then
        combat.guardResumeAt = nil
        m.PlayGuard(CPlayer().Ped)
    end

    if combat.guardHeld and not combat.guarding then
        startGuard(false)
    end
end

function m.RegisterCombatControls()
    GAME.RegisterControl('duel_kick', i18nU('duel_key_kick_bind'), CFG.KickKey, { pad = CFG.KickPadKey }):on('pressed', function()
        requestStrike('kick')
    end)

    GAME.RegisterControl('duel_low_kick', i18nU('duel_key_low_kick_bind'), CFG.LowKickKey, { pad = CFG.LowKickPadKey }):on('pressed', function()
        requestStrike('low')
    end)

    GAME.RegisterControl('duel_block', i18nU('layouts.words.guard'), CFG.GuardKey, { pad = CFG.GuardPadKey }):on('pressed', pressGuard):on('released', releaseGuard)
    GAME.RegisterControl('duel_slip', i18nU('duel_key_slip_bind'), CFG.SlipKey, { pad = CFG.SlipPadKey }):on('pressed', slip)
end

local function getHealthPct(ped)
    local maxHealth = GetEntityMaxHealth(ped)
    if maxHealth <= CFG.KoHealthThreshold then
        return 0.0
    end

    return clamp((GetEntityHealth(ped) - CFG.KoHealthThreshold) / (maxHealth - CFG.KoHealthThreshold), 0.0, 1.0)
end

local function getStance()
    if combat.exhausted then
        return 'exhausted'
    end

    if combat.parryUntil then
        return 'counter'
    end

    if combat.guarding then
        return 'guard'
    end

    return 'idle'
end

local function getOpponentHealth(session)
    if session.opponentPed then
        return DoesEntityExist(session.opponentPed) and getHealthPct(session.opponentPed) * 100 or 0
    end

    local opponentPlayerId = GetPlayerFromServerId(session.opponentServerId)
    if opponentPlayerId == -1 then
        return session.lastOpponentHealth or 100
    end

    session.lastOpponentHealth = getHealthPct(GetPlayerPed(opponentPlayerId)) * 100
    return session.lastOpponentHealth
end

local function pushHudState(session)
    local opponentStamina = session.opponentStamina

    local localHealth = math.floor(getHealthPct(CPlayer().Ped) * 100)
    local localStamina = math.floor((combat.stamina / CFG.MaxStamina) * 100)
    local opponentHealth = math.floor(getOpponentHealth(session))
    local opponentStaminaPct = opponentStamina and math.floor((opponentStamina / CFG.MaxStamina) * 100) or nil
    local remaining = math.max(0, math.ceil((session.endsAt - GetGameTimer()) / 1000))
    local stance = getStance()
    local outOfBounds = combat.outOfBounds or false

    local combo = 0
    if session.combo and (GetGameTimer() - session.comboAt) < CFG.ComboWindowMs then
        combo = session.combo
    end

    local last = session.lastHud
    if last
        and last.localHealth == localHealth
        and last.localStamina == localStamina
        and last.opponentHealth == opponentHealth
        and last.opponentStamina == opponentStaminaPct
        and last.remaining == remaining
        and last.stance == stance
        and last.combo == combo
        and last.outOfBounds == outOfBounds then
        return
    end

    session.lastHud = {
        localHealth = localHealth,
        localStamina = localStamina,
        opponentHealth = opponentHealth,
        opponentStamina = opponentStaminaPct,
        remaining = remaining,
        stance = stance,
        combo = combo,
        outOfBounds = outOfBounds,
    }

    local patch = {
        ['local'] = {
            name = session.localName,
            org = session.localOrg,
            health = localHealth,
            stamina = localStamina,
        },
        opponent = {
            name = session.opponentName,
            org = session.opponentOrg,
            health = opponentHealth,
            stamina = opponentStaminaPct,
        },
        remaining = remaining,
        combo = combo,
        stance = stance,
        outOfBounds = outOfBounds,
    }

    ui.PatchDuel(patch)
end

local function updateStamina()
    local now = GetGameTimer()

    if combat.guarding then
        spendStamina(CFG.GuardHoldDrainPerSecond * combat.frameDt)

        if combat.stamina <= 0 then
            stopGuard()
        end
    elseif (now - combat.lastActionAt) > CFG.StaminaRegenDelayMs then
        combat.stamina = clamp(combat.stamina + CFG.StaminaRegenPerSecond * combat.frameDt, 0, CFG.MaxStamina)
    end

    combat.exhausted = combat.stamina < CFG.ExhaustedThreshold

    if combat.exhausted then
        stopGuard()
    end
end

local function updateControls(session)
    local Player = CPlayer()
    local ped = Player.Ped

    DisablePlayerFiring(Player.ID, true)

    for i = 1, #DISABLED_CONTROLS do
        DisableControlAction(0, DISABLED_CONTROLS[i], true)
    end

    if GetGameTimer() < combat.sceneUntil then
        for i = 1, #SCENE_DISABLED_CONTROLS do
            DisableControlAction(0, SCENE_DISABLED_CONTROLS[i], true)
        end
    elseif IsDisabledControlJustPressed(0, INPUT_ATTACK) then
        requestStrike('punch')
    end

    local moveRate = 1.0
    if combat.exhausted then
        moveRate = CFG.ExhaustedMoveRate
    elseif combat.guarding then
        moveRate = CFG.GuardMoveRate
    end

    SetPedMoveRateOverride(ped, moveRate)
    SetPedMaxMoveBlendRatio(ped, WALK_MOVE_BLEND_RATIO)

    local distance = #(Player.Coords - session.center)
    if distance > CFG.ArenaRadius then
        local now = GetGameTimer()
        combat.outOfBoundsSince = combat.outOfBoundsSince or now

        local leftMs = distance > CFG.ArenaRadius * CFG.OutOfBoundsForfeitRatio and 0
            or CFG.OutOfBoundsGraceMs - (now - combat.outOfBoundsSince)
        combat.outOfBounds = math.max(0, math.ceil(leftMs / 1000))
    else
        combat.outOfBoundsSince = nil
        combat.outOfBounds = nil
    end
end

function m.RequestCountdownAudio()
    return RequestScriptAudioBank(COUNTDOWN_AUDIO_BANK, false)
end

function m.RunCountdown()
    local countdownRunning = true

    m:Thread(function()
        local Player = CPlayer()

        while countdownRunning do
            DisablePlayerFiring(Player.ID, true)
            SetPedMaxMoveBlendRatio(Player.Ped, WALK_MOVE_BLEND_RATIO)

            for i = 1, #DISABLED_CONTROLS do
                DisableControlAction(0, DISABLED_CONTROLS[i], true)
            end

            Wait(0)
        end
    end)

    local bankTimeoutAt = GetGameTimer() + COUNTDOWN_BANK_TIMEOUT_MS
    while not m.RequestCountdownAudio() and GetGameTimer() < bankTimeoutAt do
        Wait(0)
    end

    ui.PatchDuel({ phase = 'countdown' })

    for value = 3, 1, -1 do
        ui.PatchDuel({ countdown = value })
        PlaySoundFrontend(-1, "3_2_1", "HUD_MINI_GAME_SOUNDSET", true)
        Wait(1000)
    end

    ui.PatchDuel({ countdown = 0  })
    PlaySoundFrontend(-1, "GO", "HUD_MINI_GAME_SOUNDSET", true)
    Wait(600)

    SEED.SetTimeout(COUNTDOWN_BANK_RELEASE_DELAY_MS, function()
        ReleaseNamedScriptAudioBank(COUNTDOWN_AUDIO_BANK)
    end)

    countdownRunning = false
end

local keyLegend

local function showKeyLegend()
    keyLegend = rageMenu.InstructionalButton.New()

    keyLegend:Add(i18nU('duel_key_stance'), { mouse = 'right', pad = 'lt' })
    keyLegend:Add(i18nU('duel_key_punch'), { mouse = 'left', pad = 'rt' })
    keyLegend:Add(i18nU('duel_key_kick'), 'duel_kick')
    keyLegend:Add(i18nU('duel_key_low_kick'), 'duel_low_kick')
    keyLegend:Add(i18nU('layouts.words.guard'), 'duel_block')
    keyLegend:Add(i18nU('duel_key_counter'), 'duel_block')
    keyLegend:Add(i18nU('duel_key_slip'), 'duel_slip')
    keyLegend:Refresh()
    keyLegend:Visible(true)
end

local function hideKeyLegend()
    if keyLegend then
        keyLegend:Destroy()
        keyLegend = nil
    end
end

function m.BeginCombat(session)
    combat = {
        active = true,
        session = session,
        stamina = CFG.MaxStamina,
        guarding = false,
        guardHeld = false,
        guardResumeAt = nil,
        exhausted = false,
        parryUntil = nil,
        parryReadyAt = 0,
        slipUntil = nil,
        slipReadyAt = 0,
        strike = nil,
        queued = nil,
        combo = { depth = 0, lastMoveId = nil, lastAt = 0 },
        lockedUntil = 0,
        sceneUntil = 0,
        lastStrikeAt = 0,
        lastActionAt = 0,
        lastGuardStopAt = 0,
        frameDt = 0.0,
    }

    LocalPlayer.state:set('duelStamina', combat.stamina, false)

    m.ApplyStance(CPlayer().Ped)
    showKeyLegend()

    m:Thread(function()
        local lastFrameAt = GetGameTimer()
        local nextHudPush = 0

        while session.active do
            local now = GetGameTimer()
            combat.frameDt = (now - lastFrameAt) / 1000.0
            lastFrameAt = now

            updateStamina()
            updateControls(session)
            updateStrike()
            updateDefense()

            m.UpdateAnimSpeed(CPlayer().Ped, false)

            local opponentPed = getOpponentPed()
            if opponentPed then
                m.UpdateAnimSpeed(opponentPed, not session.opponentPed)
            end

            if keyLegend then
                keyLegend:Draw()
            end

            if now >= nextHudPush then
                nextHudPush = now + HUD_PUSH_DELAY_MS
                pushHudState(session)
            end

            Wait(0)
        end

        combat.guardHeld = false
        stopGuard()
        hideKeyLegend()

        combat.active = false
        combat.strike = nil
        combat.queued = nil

        local ped = CPlayer().Ped
        SetPedMoveRateOverride(ped, 1.0)
        m.ResetStance(ped)
        m.ResetAnimSpeeds()
        m.UnloadAnims()

        LocalPlayer.state:set('duelStamina', nil, false)
    end)
end

function m.StopCombat(session)
    session.active = false
end

function m.GetLocalDefense()
    if not combat then
        return nil
    end

    local now = GetGameTimer()

    return {
        slip = combat.slipUntil ~= nil and now <= combat.slipUntil,
        parry = combat.parryUntil ~= nil and now <= combat.parryUntil,
        guard = combat.guarding,
        stamina = combat.stamina,
    }
end

local calloutSerial = 0

local function showCallout(kind)
    calloutSerial += 1
    ui.PatchDuel({ callout = { kind = kind, id = calloutSerial } })
end

function m.OnLocalHit(hitType, moveId)
    if not combat then
        return
    end

    local now = GetGameTimer()
    local ped = CPlayer().Ped
    local move = moveId and m.Moves[moveId]

    combat.lastActionAt = now

    if hitType == "parried" then
        combat.stamina = clamp(combat.stamina + CFG.ParryStaminaReward, 0, CFG.MaxStamina)

        if move and combat.guarding then
            combat.guardResumeAt = now + m.PlayReaction(ped, move.block, true)
        end

        showCallout('countered')
        return
    end

    if hitType == "countered" then
        spendStamina(CFG.CounterStaminaPenalty)

        if move then
            combat.strike = nil
            combat.queued = nil
            combat.lockedUntil = now + CFG.ParryStaggerMs

            m.PlayReaction(ped, move.react)
            ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.1)
        end

        showCallout('staggered')
        return
    end

    if hitType == "slipped" then
        showCallout('slipped')
        return
    end

    if hitType == "blocked" then
        spendStamina(CFG.GuardHitStaminaCost)

        if move and combat.guarding then
            combat.guardResumeAt = now + m.PlayReaction(ped, move.block, true)
        end

        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.06)
        return
    end

    if hitType == "guardBreak" then
        stopGuard()

        local guardian = Modules.Get('guardian')
        if guardian then
            guardian.AllowPlayerPedRagdoll(CFG.GuardBreakRagdollMs + 1000)
        end

        combat.strike = nil
        combat.queued = nil
        combat.lockedUntil = now + CFG.GuardBreakRagdollMs

        SetPedToRagdoll(ped, CFG.GuardBreakRagdollMs, CFG.GuardBreakRagdollMs, 0, false, false, false)
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.25)
        return
    end

    local strike = combat.strike
    local committed = strike and now >= strike.impactAt

    if move and not committed then
        combat.strike = nil
        combat.queued = nil
        combat.lockedUntil = now + math.min(m.PlayReaction(ped, move.react), CFG.ReactMaxLockMs)
    end

    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', move and math.min(0.3, move.dmg / 60) or 0.12)
end

function m.OnHitConfirmed(hitType)
    if not combat then
        return
    end

    if hitType == "slipped" then
        showCallout('missed')
        return
    end

    if hitType == "guardBreak" then
        showCallout('guardBreak')
    end

    if hitType == "normal" or hitType == "guardBreak" then
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.05)
    end
end

function m.OnPairedScene(kind, index, attackerServerId)
    if not combat then
        return
    end

    local isAttacker = attackerServerId == CPlayer().ServerID
    local localPed = CPlayer().Ped
    local opponentPed = getOpponentPed()
    local attackerPed = isAttacker and localPed or opponentPed
    if not attackerPed then
        return
    end

    stopGuard()
    combat.strike = nil
    combat.queued = nil

    local durationMs = m.PlayScene(kind, index, attackerPed, isAttacker and opponentPed or localPed, isAttacker)
    local now = GetGameTimer()

    if opponentPed then
        m.TrackScene(opponentPed, kind, index, not isAttacker)
        m.PlaySceneSfx(kind, index, attackerPed, isAttacker and opponentPed or localPed)
    end

    if kind ~= 'finisher' then
        combat.lockedUntil = now + durationMs
        combat.sceneUntil = now + durationMs
        return
    end

    combat.lockedUntil = math.huge
    combat.sceneUntil = math.huge

    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.2)

    SEED.SetTimeout(durationMs, function()
        if not combat or not combat.active then
            return
        end

        if isAttacker then
            m.StopScene(localPed)
        else
            m.PlayKnockout(CFG.LoserKoDurationMs)
        end
    end)
end

local knockoutSerial = 0

function m.PlayKnockout(durationMs)
    local guardian = Modules.Get('guardian')
    local expiresAt = GetGameTimer() + durationMs

    knockoutSerial = knockoutSerial + 1
    local serial = knockoutSerial

    m:Thread(function()
        local Player = CPlayer()

        while GetGameTimer() < expiresAt and serial == knockoutSerial do
            if guardian then
                guardian.AllowPlayerPedRagdoll(5000)
            end

            DisablePlayerFiring(Player.ID, true)
            SetPedToRagdoll(Player.Ped, 1000, 1000, 0, false, false, false)

            Wait(0)
        end

        ResetPedRagdollTimer(Player.Ped)
    end)
end

function m.StopKnockout()
    knockoutSerial = knockoutSerial + 1
end
