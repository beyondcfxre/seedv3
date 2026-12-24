--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local DUMMY_MODEL <const> = `a_m_y_musclbeac_01`
local DUMMY_DISTANCE <const> = 2.0
local DUMMY_HEALTH <const> = 200
local DUMMY_STRIKE_RANGE <const> = 2.2
local DUMMY_ATTACK_INTERVAL_MS <const> = { 1300, 2600 }
local DUMMY_CHASE_INTERVAL_MS <const> = 1000
local DUMMY_CLEANUP_DELAY_MS <const> = 8000
local HIT_MAX_HEIGHT_DIFF <const> = 1.2

local FIGHT_BLOCK_CHANCE <const> = 0.25
local FIGHT_SLIP_CHANCE <const> = 0.10

local MODES <const> = { idle = true, guard = true, counter = true, slip = true, fight = true }

local INPUTS <const> = { 'punch', 'punch', 'kick', 'low' }

local sandbox = nil

local function randomSceneIndex(sceneKind)
    if sceneKind == "finisher" then
        local pool = m.GetFinisherPool()
        return pool[math.random(#pool)]
    end

    return math.random(#m.Scenes[sceneKind].durations)
end

local function damagePed(ped, damage)
    SetEntityHealth(ped, math.max(CFG.MinHealthClamp, GetEntityHealth(ped) - damage))
end

local function isInContact(fromPed, toPed, move)
    local offset = GetEntityCoords(toPed) - GetEntityCoords(fromPed)
    if math.abs(offset.z) > HIT_MAX_HEIGHT_DIFF then
        return false
    end

    local distance = #(offset.xy)
    if distance > move.reach + CFG.HitTolerance then
        return false
    end

    if distance < 0.01 then
        return true
    end

    local forward = GetEntityForwardVector(fromPed)
    return (forward.x * offset.x + forward.y * offset.y) / distance >= CFG.HitFacingDot
end

local function endSandbox(outcome)
    if not sandbox then
        return
    end

    local ended = sandbox
    sandbox = nil

    local winnerServerId = nil
    if outcome == 'won' then
        winnerServerId = CPlayer().ServerID
    elseif outcome == 'lost' then
        winnerServerId = -1
    end

    m.EndLocalDuel({
        winnerServerId = winnerServerId,
        reason = outcome == 'draw' and 'draw' or 'ko',
        restoreHealth = ended.restoreHealth,
    })

    if outcome == 'lost' and DoesEntityExist(ended.ped) then
        m.PlayCelebration(ended.ped)
    end

    SEED.SetTimeout(DUMMY_CLEANUP_DELAY_MS, function()
        if DoesEntityExist(ended.ped) then
            DeleteEntity(ended.ped)
        end
    end)
end

local function playScene(kind, localIsAttacker)
    local index = randomSceneIndex(kind)
    local attackerPed = localIsAttacker and CPlayer().Ped or sandbox.ped
    local victimPed = localIsAttacker and sandbox.ped or CPlayer().Ped

    local durationMs = m.PlayScene(kind, index, attackerPed, victimPed, not localIsAttacker, sandbox.ped)
    m.OnPairedScene(kind, index, localIsAttacker and CPlayer().ServerID or -1)

    sandbox.busyUntil = GetGameTimer() + durationMs
    sandbox.sceneUntil = sandbox.busyUntil
    sandbox.pending = nil

    IO.Debug(("Duel dummy: %s %d (%s)"):format(kind, index, localIsAttacker and "you attack" or "dummy attacks"))

    return durationMs
end

local function playFinisher(localIsAttacker)
    local durationMs = playScene("finisher", localIsAttacker)
    local current = sandbox

    current.finishing = true
    current.busyUntil = math.huge

    SEED.SetTimeout(durationMs, function()
        if sandbox ~= current or not DoesEntityExist(current.ped) then
            return
        end

        if localIsAttacker then
            SetPedToRagdoll(current.ped, CFG.LoserKoDurationMs, CFG.LoserKoDurationMs, 0, false, false, false)
        else
            m.StopScene(current.ped)
        end
    end)

    SEED.SetTimeout(durationMs + CFG.ServerSceneGraceMs, function()
        if sandbox == current then
            endSandbox(localIsAttacker and 'won' or 'lost')
        end
    end)
end

local function pickDummyDefense()
    local mode = sandbox.mode

    if mode == 'guard' then
        return 'blocked'
    elseif mode == 'counter' then
        return 'parried'
    elseif mode == 'slip' then
        return 'slipped'
    elseif mode == 'fight' then
        local roll = math.random()
        if roll < FIGHT_SLIP_CHANCE then
            return 'slipped'
        elseif roll < FIGHT_SLIP_CHANCE + FIGHT_BLOCK_CHANCE then
            return 'blocked'
        end
    end

    return 'normal'
end

local function onLocalStrike(move)
    if not sandbox or sandbox.finishing or GetGameTimer() < sandbox.sceneUntil then
        return
    end

    local ped = sandbox.ped
    local session = sandbox.session
    local now = GetGameTimer()
    local hitType = pickDummyDefense()

    if hitType == 'parried' then
        session.combo = 0

        if not CFG.CounterScene then
            sandbox.busyUntil = now + m.PlayReaction(ped, move.block)
            sandbox.pending = nil
            m.PlaySfx('parry', ped)
            m.OnLocalHit("countered", move.id)
            return
        end

        playScene("counter", false)

        local damage = math.max(0, math.min(CFG.CounterDamage, GetEntityHealth(CPlayer().Ped) - CFG.KoHealthThreshold - 1))
        damagePed(CPlayer().Ped, damage)
        m.OnLocalHit("countered", nil)
        return
    end

    if hitType ~= 'normal' or (now - session.comboAt) > CFG.ComboWindowMs then
        session.combo = 0
    end

    local damage = move.dmg * CFG.DamageScale
    damage *= (1.0 + CFG.ComboDamageBonus * math.min(session.combo, CFG.ComboMaxStacks))

    if hitType == 'slipped' then
        damage = 0
        sandbox.busyUntil = now + m.PlayReaction(ped, move.slip)
        sandbox.pending = nil
    elseif hitType == 'blocked' then
        damage *= CFG.GuardDamageMult
        sandbox.busyUntil = now + m.PlayReaction(ped, move.block)
        sandbox.pending = nil
    end

    damage = damage > 0 and math.max(1, math.floor(damage)) or 0

    if hitType == 'normal' then
        session.combo += 1
        session.comboAt = now

        if CFG.FinisherEnabled and GetEntityHealth(ped) - damage <= CFG.KoHealthThreshold then
            playFinisher(true)
            return
        end

        sandbox.busyUntil = now + math.min(m.PlayReaction(ped, move.react), CFG.ReactMaxLockMs)
        sandbox.pending = nil
    end

    m.PlayStrikeSfx(move, hitType, ped)
    damagePed(ped, damage)
    m.OnHitConfirmed(hitType)

    IO.Debug(("Duel dummy: you -> %s | %s | damage: %i"):format(move.id, hitType, damage))
end

local function onDummyStrike(move)
    local localPed = CPlayer().Ped
    local defense = m.GetLocalDefense()
    local hitType = 'normal'
    local damage = move.dmg * CFG.DamageScale

    if not defense or not sandbox or sandbox.finishing then
        return
    end

    if defense.slip then
        hitType = 'slipped'
        damage = 0
    elseif defense.parry then
        if not CFG.CounterScene then
            m.PlayReaction(sandbox.ped, move.react)
            sandbox.busyUntil = GetGameTimer() + CFG.ParryStaggerMs
            sandbox.pending = nil
            m.PlaySfx('parry', localPed)
            m.OnLocalHit("parried", move.id)
            return
        end

        playScene("counter", true)
        damagePed(sandbox.ped, math.max(0, math.min(CFG.CounterDamage, GetEntityHealth(sandbox.ped) - CFG.KoHealthThreshold - 1)))
        m.OnLocalHit("parried", move.id)
        return
    elseif defense.guard then
        if defense.stamina >= CFG.GuardHitStaminaCost then
            hitType = 'blocked'
            damage *= CFG.GuardDamageMult
        else
            hitType = 'guardBreak'
            damage *= CFG.GuardBreakDamageMult
        end
    end

    damage = damage > 0 and math.max(1, math.floor(damage)) or 0

    if CFG.FinisherEnabled and (hitType == 'normal' or hitType == 'guardBreak')
        and GetEntityHealth(localPed) - damage <= CFG.KoHealthThreshold then
        playFinisher(false)
        return
    end

    sandbox.session.combo = 0
    m.PlayStrikeSfx(move, hitType, localPed)
    damagePed(localPed, damage)
    m.OnLocalHit(hitType, move.id)

    IO.Debug(("Duel dummy: dummy -> %s | %s | damage: %i"):format(move.id, hitType, damage))
end

local function dummyAttack(now)
    if not m.AreStrikesLoaded() then
        return
    end

    local ped = sandbox.ped
    local distance = #(GetEntityCoords(CPlayer().Ped).xy - GetEntityCoords(ped).xy)

    local comboDepth = (now - sandbox.comboAt) <= CFG.ComboWindowMs and sandbox.comboDepth or nil
    local move = m.PickMove(INPUTS[math.random(#INPUTS)], comboDepth, distance, sandbox.lastMoveId)
    local durationMs = m.PlayStrike(ped, move)
    m.PlayStrikeWhoosh(ped, move, true)

    local impactAt = now + durationMs * move.impact

    sandbox.pending = { move = move, impactAt = impactAt, spacingSpeed = m.GetSpacingSpeed(distance, move, impactAt - now) }
    sandbox.busyUntil = now + durationMs
    sandbox.nextAttackAt = now + durationMs + math.random(DUMMY_ATTACK_INTERVAL_MS[1], DUMMY_ATTACK_INTERVAL_MS[2])
    sandbox.comboDepth = (comboDepth or 0) + 1
    sandbox.comboAt = now
    sandbox.lastMoveId = move.id
end

local function runDummy()
    m:Thread(function()
        while sandbox do
            local now = GetGameTimer()
            local ped = sandbox.ped
            local session = sandbox.session

            if not DoesEntityExist(ped) then
                endSandbox('draw')
                break
            end

            if session.active and now > session.endsAt then
                endSandbox('draw')
                break
            end

            local pending = sandbox.pending

            if pending and pending.spacingSpeed > 0.0 and now < pending.impactAt
                and not m.KeepStrikeDistance(ped, CPlayer().Ped, pending.move, pending.spacingSpeed) then
                pending.spacingSpeed = 0.0
            end

            if pending and now >= pending.impactAt then
                sandbox.pending = nil

                if isInContact(ped, CPlayer().Ped, pending.move) then
                    onDummyStrike(pending.move)
                end
            end

            if sandbox and session.active and now >= sandbox.busyUntil then
                local localPed = CPlayer().Ped
                local offset = GetEntityCoords(localPed) - GetEntityCoords(ped)
                local distance = #(offset.xy)

                SetEntityHeading(ped, GetHeadingFromVector_2d(offset.x, offset.y))

                if sandbox.mode == 'fight' then
                    if distance > DUMMY_STRIKE_RANGE then
                        if now >= sandbox.nextChaseAt then
                            sandbox.nextChaseAt = now + DUMMY_CHASE_INTERVAL_MS
                            TaskGoToEntity(ped, localPed, -1, DUMMY_STRIKE_RANGE - 0.5, 2.0, 0, 0)
                        end
                    elseif now >= sandbox.nextAttackAt then
                        dummyAttack(now)
                    end
                end
            end

            Wait(0)
        end
    end)
end

local function startSandbox(mode)
    local Player = CPlayer()
    local localPed = Player.Ped
    local spawnCoords = GetOffsetFromEntityInWorldCoords(localPed, 0.0, DUMMY_DISTANCE, 0.0)

    local freeModel = GAME.RequestModel(DUMMY_MODEL)
    local ped = CreatePed(4, DUMMY_MODEL, spawnCoords.x, spawnCoords.y, spawnCoords.z - 1.0, Player.Heading + 180.0, false, true)
    freeModel()

    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedDiesWhenInjured(ped, false)
    SetEntityMaxHealth(ped, DUMMY_HEALTH)
    SetEntityHealth(ped, DUMMY_HEALTH)

    local session = m.StartLocalDuel({
        opponentPed = ped,
        onStrike = onLocalStrike,
        opponentName = ("Dummy (%s)"):format(mode),
        localName = GetPlayerName(Player.ID),
        center = (GetEntityCoords(localPed) + spawnCoords) / 2,
        durationMs = CFG.MaxDuelDurationMs,
    })

    if not session then
        DeleteEntity(ped)
        GAME.Notification("Already in a duel")
        return
    end

    sandbox = {
        mode = mode,
        ped = ped,
        session = session,
        restoreHealth = GetEntityHealth(localPed),
        busyUntil = 0,
        sceneUntil = 0,
        finishing = false,
        pending = nil,
        nextAttackAt = 0,
        nextChaseAt = 0,
        comboDepth = 0,
        comboAt = 0,
        lastMoveId = nil,
    }

    runDummy()
end

RegisterCommand('dueldummy', function(_, args)
    local mode = args[1] or 'fight'

    if mode == 'stop' then
        endSandbox('draw')
        return
    end

    if not MODES[mode] then
        GAME.Notification("Modes: idle, guard, counter, slip, fight, stop")
        return
    end

    if sandbox then
        sandbox.mode = mode
        sandbox.session.opponentName = ("Dummy (%s)"):format(mode)
        GAME.Notification(("Dummy mode: %s"):format(mode))
        return
    end

    startSandbox(mode)
end, false)
