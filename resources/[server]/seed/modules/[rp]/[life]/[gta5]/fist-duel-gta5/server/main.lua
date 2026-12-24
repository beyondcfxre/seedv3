--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fist-duel-gta5')
local CFG = m:CFG()

local PARTY_TYPE <const> = 'fist_duel'
local MAX_HEALTH <const> = 200
local ERR <const> = { GENERIC = 0x1, TOO_FAR = 0x2, IN_PARTY = 0x3, NOT_ABLE = 0x4, IN_VEHICLE = 0x5, COOLDOWN = 0x6, PENDING = 0x7 }

local proposals = {}
local lastProposal = {}
local duelOf = {}

local function parties()
    return Modules.Get('player-parties')
end

local function nameOf(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and (player:GetFullName() or player:GetName()) or GetPlayerName(playerId) or '?'
end

local function pedOf(playerId)
    local ped = GetPlayerName(playerId) and GetPlayerPed(playerId) or 0
    return ped ~= 0 and ped or nil
end

local function distance(a, b)
    local pa, pb = pedOf(a), pedOf(b)
    return pa and pb and #(GetEntityCoords(pa) - GetEntityCoords(pb)) or math.huge
end

local function canFight(playerId)
    local ped = pedOf(playerId)

    if not ped or GetEntityHealth(ped) <= 100 then
        return ERR.NOT_ABLE
    end

    if GetVehiclePedIsIn(ped, false) ~= 0 then
        return ERR.IN_VEHICLE
    end

    local p = parties()

    if duelOf[playerId] or (p and p.GetParty(playerId)) then
        return ERR.IN_PARTY
    end

    return nil
end

m:OnNetCb('proposeDuel', function(playerId, reply, targetId)
    targetId = tonumber(targetId)

    if not targetId or targetId == playerId or not SEED.GetPlayer(targetId) then
        return reply(ERR.GENERIC)
    end

    local t = GetGameTimer()

    if lastProposal[playerId] and t - lastProposal[playerId] < (CFG.ProposeCooldownMs or 15000) then
        return reply(ERR.COOLDOWN)
    end

    if distance(playerId, targetId) > (CFG.MaxProposeDistance or 3.0) + 2.0 then
        return reply(ERR.TOO_FAR)
    end

    local err = canFight(playerId) or canFight(targetId)

    if err then
        return reply(err)
    end

    local pending = proposals[targetId]

    if pending and pending.expiresAt > t then
        return reply(ERR.PENDING)
    end

    lastProposal[playerId] = t
    proposals[targetId] = { challenger = playerId, expiresAt = t + (CFG.ProposalTimeoutMs or 30000) }
    m:EmitClient('duelProposed', targetId, playerId, nameOf(playerId), nil)
    reply(nil)
end)

local function fighterState(playerId)
    return {
        id = playerId,
        health = MAX_HEALTH,
        guarding = false,
        guardAt = 0,
        parry = false,
        slipAt = -100000,
        lastStrikeAt = -100000,
        lastStrikeMove = nil,
        combo = 0,
        comboAt = 0,
        staggerUntil = 0,
        ready = false,
        outSince = nil,
        healthBefore = GetEntityHealth(pedOf(playerId) or 0)
    }
end

local function opponentOf(duel, playerId)
    return duel.a.id == playerId and duel.b or duel.a
end

local function endDuel(duel, winnerId, reason)
    if duel.ended then
        return
    end

    duel.ended = true

    local p = parties()

    for _, fighter in ipairs({ duel.a, duel.b }) do
        duelOf[fighter.id] = nil

        if GetPlayerName(fighter.id) then
            local restore = math.max(fighter.healthBefore or MAX_HEALTH, CFG.MinHealthClamp or 110)

            m:EmitClient('duelEnd', fighter.id, {
                winnerServerId = winnerId,
                reason = reason,
                restoreHealth = restore
            })
        end
    end

    if p and duel.party and not duel.party.destroyed then
        SetTimeout(500, function()
            for _, fighter in ipairs({ duel.a, duel.b }) do
                if p.GetParty(fighter.id) == duel.party then
                    p.LeaveParty(fighter.id)
                end
            end
        end)
    end
end

local function startCountdown(duel)
    if duel.countdownAt then
        return
    end

    duel.countdownAt = GetGameTimer()
    duel.fightAt = duel.countdownAt + (CFG.CountdownDurationMs or 3600)
    duel.endsAt = duel.fightAt + (CFG.MaxDuelDurationMs or 180000)

    m:EmitClient('duelCountdown', duel.a.id)
    m:EmitClient('duelCountdown', duel.b.id)
end

local function startDuel(aId, bId)
    local p = parties()
    local party = p and p.CreateParty(aId, PARTY_TYPE)

    if not party or not p.AddPlayerToParty(party, bId) then
        if party and p then
            p.LeaveParty(aId)
        end

        return false
    end

    p.SetPartyState(party, 2)

    local pa, pb = GetEntityCoords(pedOf(aId)), GetEntityCoords(pedOf(bId))
    local duel = {
        a = fighterState(aId),
        b = fighterState(bId),
        party = party,
        center = (pa + pb) / 2
    }

    duelOf[aId] = duel
    duelOf[bId] = duel

    for _, pair in ipairs({ { duel.a, duel.b }, { duel.b, duel.a } }) do
        local me, other = pair[1], pair[2]

        m:EmitClient('startDuel', me.id, {
            opponentServerId = other.id,
            opponentName = nameOf(other.id),
            localName = nameOf(me.id),
            center = { x = duel.center.x, y = duel.center.y, z = duel.center.z },
            durationMs = CFG.MaxDuelDurationMs or 180000,
            health = MAX_HEALTH
        })
    end

    SetTimeout((CFG.SplashDurationMs or 3500) + (CFG.ReadyTimeoutMs or 5000), function()
        if not duel.ended then
            startCountdown(duel)
        end
    end)

    return true
end

m:OnNet('answerDuel', function(playerId, challengerId, accepted)
    challengerId = tonumber(challengerId)
    local proposal = proposals[playerId]

    if not proposal or proposal.challenger ~= challengerId then
        return
    end

    proposals[playerId] = nil

    local challenger = SEED.GetPlayer(challengerId)

    if not accepted or proposal.expiresAt < GetGameTimer() then
        if challenger then
            challenger:Notify(('%s a refus\195\169 le duel.'):format(nameOf(playerId)))
        end

        return
    end

    if distance(playerId, challengerId) > (CFG.MaxStartDistance or 10.0) or canFight(playerId) or canFight(challengerId) then
        if challenger then
            challenger:Notify('Le duel ne peut pas commencer.')
        end

        return
    end

    startDuel(challengerId, playerId)
end)

m:OnNet('duelReady', function(playerId)
    local duel = duelOf[playerId]

    if not duel then
        return
    end

    local me = duel.a.id == playerId and duel.a or duel.b
    me.ready = true

    if duel.a.ready and duel.b.ready then
        startCountdown(duel)
    end
end)

local function fighting(duel)
    return duel and not duel.ended and not duel.finishing and duel.fightAt and GetGameTimer() >= duel.fightAt - (CFG.ServerLatencyToleranceMs or 150)
end

m:OnNet('guard', function(playerId, on, parry)
    local duel = duelOf[playerId]

    if not duel then
        return
    end

    local me = duel.a.id == playerId and duel.a or duel.b
    me.guarding = on == true
    me.guardAt = GetGameTimer()
    me.parry = on == true and parry == true
end)

m:OnNet('slip', function(playerId)
    local duel = duelOf[playerId]

    if duel then
        local me = duel.a.id == playerId and duel.a or duel.b
        me.slipAt = GetGameTimer()
    end
end)

m:OnNet('throw', function(playerId)
    local duel = duelOf[playerId]

    if duel then
        local me = duel.a.id == playerId and duel.a or duel.b
        me.guarding = false
    end
end)

local function knockout(duel, attacker, victim)
    duel.finishing = true

    if CFG.FinisherEnabled and m.GetFinisherPool then
        local pool = m.GetFinisherPool(nil)

        if #pool > 0 then
            local index = pool[math.random(#pool)]
            m:EmitClient('pairedScene', attacker.id, 'finisher', index, attacker.id)
            m:EmitClient('pairedScene', victim.id, 'finisher', index, attacker.id)

            SetTimeout(math.floor(m.GetSceneDurationMs('finisher', index)) + 200, function()
                endDuel(duel, attacker.id, 'ko')
            end)

            return
        end
    end

    endDuel(duel, attacker.id, 'ko')
end

m:OnNet('strike', function(playerId, moveId)
    local duel = duelOf[playerId]
    local move = type(moveId) == 'string' and m.Moves[moveId]

    if not fighting(duel) or not move then
        return
    end

    local attacker = duel.a.id == playerId and duel.a or duel.b
    local victim = opponentOf(duel, playerId)
    local t = GetGameTimer()

    if t < attacker.staggerUntil - (CFG.ServerLatencyToleranceMs or 150) then
        return
    end

    if attacker.lastStrikeMove and t - attacker.lastStrikeAt < m.GetStrikeDurationMs(attacker.lastStrikeMove) * (CFG.ServerStrikeGapRatio or 0.5) - (CFG.ServerLatencyToleranceMs or 150) then
        return
    end

    attacker.lastStrikeAt = t
    attacker.lastStrikeMove = move

    if distance(attacker.id, victim.id) > move.reach + (CFG.HitTolerance or 0.45) + (CFG.ServerReachSlack or 1.5) then
        m:EmitClient('hitConfirmed', attacker.id, 'slipped')
        return
    end

    if t - attacker.comboAt > (CFG.ComboWindowMs or 2500) then
        attacker.combo = 0
    end

    local tolerance = CFG.ServerLatencyToleranceMs or 150
    local hitType = 'normal'
    local damage = move.dmg * (CFG.DamageScale or 1.0) * (1 + math.min(attacker.combo, CFG.ComboMaxStacks or 5) * (CFG.ComboDamageBonus or 0.1))

    if t - victim.slipAt <= (CFG.SlipWindowMs or 450) + tolerance then
        hitType = 'slipped'
        damage = 0
    elseif victim.guarding then
        if victim.parry and t - victim.guardAt <= (CFG.ParryWindowMs or 350) + tolerance then
            hitType = 'parried'
            damage = 0
        else
            hitType = 'blocked'
            damage = damage * (CFG.GuardDamageMult or 0.3)
        end
    end

    if hitType == 'parried' then
        attacker.combo = 0
        attacker.staggerUntil = t + (CFG.ParryStaggerMs or 800)
        m:EmitClient('applyHit', victim.id, 0, 'parried', move.id)
        m:EmitClient('applyHit', attacker.id, 0, 'countered', move.id)
        m:EmitClient('comboUpdate', attacker.id, 0)
        return
    end

    if hitType == 'normal' then
        attacker.combo = attacker.combo + 1
        attacker.comboAt = t
        victim.combo = 0
    elseif hitType == 'blocked' then
        attacker.combo = 0
    end

    damage = math.floor(damage + 0.5)
    victim.health = math.max(CFG.MinHealthClamp or 110, victim.health - damage)

    m:EmitClient('applyHit', victim.id, damage, hitType, move.id)
    m:EmitClient('hitConfirmed', attacker.id, hitType)
    m:EmitClient('comboUpdate', attacker.id, attacker.combo)
    m:EmitClient('comboUpdate', victim.id, 0)

    if damage > 0 and victim.health <= (CFG.KoHealthThreshold or 115) then
        knockout(duel, attacker, victim)
    end
end)

local function watch()
    local seen = {}
    local t = GetGameTimer()
    local p = parties()

    for _, duel in pairs(duelOf) do
        if not seen[duel] then
            seen[duel] = true

            for _, fighter in ipairs({ duel.a, duel.b }) do
                local ped = pedOf(fighter.id)
                local other = opponentOf(duel, fighter.id)

                if duel.ended then
                    break
                end

                if not ped or GetEntityHealth(ped) <= 100 or (p and p.GetParty(fighter.id) ~= duel.party) then
                    endDuel(duel, nil, 'void')
                elseif fighting(duel) then
                    local dist = #(GetEntityCoords(ped) - duel.center)
                    local radius = CFG.ArenaRadius or 20.0

                    if dist > radius * (CFG.OutOfBoundsForfeitRatio or 1.6) then
                        endDuel(duel, other.id, 'forfeit')
                    elseif dist > radius then
                        fighter.outSince = fighter.outSince or t

                        if t - fighter.outSince >= (CFG.OutOfBoundsGraceMs or 8000) then
                            endDuel(duel, other.id, 'forfeit')
                        end
                    else
                        fighter.outSince = nil
                    end
                end
            end

            if not duel.ended and not duel.finishing and duel.endsAt and t >= duel.endsAt then
                if duel.a.health == duel.b.health then
                    endDuel(duel, nil, 'draw')
                else
                    endDuel(duel, duel.a.health > duel.b.health and duel.a.id or duel.b.id, 'timeout')
                end
            end
        end
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(500)

            local ok, err = pcall(watch)

            if not ok then
                IO.Warn(('[fist-duel] %s'):format(err))
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    proposals[playerId] = nil
    lastProposal[playerId] = nil

    local duel = duelOf[playerId]

    if duel then
        endDuel(duel, nil, 'void')
    end
end)
