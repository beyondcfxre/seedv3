--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local target = Modules.Get('target')

local parties = Modules.Get('player-parties')

local ui = Modules.Get('ui')

local inventory = Modules.Get('inventory')

local session = nil
local sessionSerial = 0

local FIGHT_HIDDEN_HUD <const> = {
    ui.HudComponent.MINIMAP,
    ui.HudComponent.STATUSES,
    ui.HudComponent.COMPASS,
    ui.HudComponent.SKILLS_BAR,
    ui.HudComponent.XP_BAR,
    ui.HudComponent.VEHICLE,
    ui.HudComponent.TERRITORY,
}

local fightHiddenHud = nil
local animationsWereBlocked = nil

local function enterFightMode()
    if not fightHiddenHud then
        fightHiddenHud = {}

        for i = 1, #FIGHT_HIDDEN_HUD do
            local id = FIGHT_HIDDEN_HUD[i]

            if ui.IsHudComponentVisible(id) then
                ui.ChangeHudComponentVisibility(id, false)
                fightHiddenHud[#fightHiddenHud + 1] = id
            end
        end
    end

    if animationsWereBlocked == nil then
        animationsWereBlocked = CPlayer.GetFlag(E.PlayerFlags.BlockAnimations) == true
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
    end
end

local function releaseFightAnimations()
    if animationsWereBlocked == false then
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    end

    animationsWereBlocked = nil
end

local function restoreFightHud()
    if not fightHiddenHud then
        return
    end

    for i = 1, #fightHiddenHud do
        ui.ChangeHudComponentVisibility(fightHiddenHud[i], true)
    end

    fightHiddenHud = nil
end

local function isSessionValid()
    local party = parties.GetCurrentParty()
    return session ~= nil and party ~= nil and party.type == "fist_duel"
end

local function cleanupSession()
    if not session then
        return
    end

    m.StopCombat(session)
    m.UnloadAnims()
    m.ReleaseSfx()
    ui.HideDuel()
    restoreFightHud()
    releaseFightAnimations()
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, nil)
    session = nil
end


local function startSessionWatcher()
    local current = session

    m:Thread(function()
        Wait(2000)

        while session == current do
            if not isSessionValid() then
                Wait(1500)

                if session == current and not isSessionValid() then
                    cleanupSession()
                    break
                end
            end

            Wait(1000)
        end
    end)
end

local function runFight(current)
    m.RunCountdown()

    if session ~= current then
        return
    end

    current.active = true
    current.endsAt = GetGameTimer() + current.durationMs

    ui.PatchDuel({ phase = 'fight', countdown = nil })
    m.BeginCombat(current)
end

local function runDuelIntro(current, data)
    local Player = CPlayer()
    local ped = Player.Ped

    ClearPedTasks(ped)
    inventory.ClearHand()

    if data.health and not IsEntityDead(ped) then
        SetEntityHealth(ped, data.health)
    end

    local opponentPed = data.opponentPed
    if not opponentPed then
        local opponentPlayerId = GetPlayerFromServerId(data.opponentServerId)
        opponentPed = opponentPlayerId ~= -1 and GetPlayerPed(opponentPlayerId) or nil
    end

    if opponentPed then
        TaskTurnPedToFaceEntity(ped, opponentPed, CFG.SplashDurationMs)
    end

    ui.SetDuel({
        phase = 'intro',
        ['local'] = { name = current.localName, org = current.localOrg, health = 100, stamina = 100 },
        opponent = { name = current.opponentName, org = current.opponentOrg, health = 100 },
        stake = data.stake and data.stake.amount or nil,
    })

    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET")

    local splashEndsAt = GetGameTimer() + CFG.SplashDurationMs

    m.PreloadSfx()
    m.RequestCountdownAudio()
    m.LoadAnims()

    local remaining = splashEndsAt - GetGameTimer()
    if remaining > 0 then
        Wait(remaining)
    end

    if session ~= current then
        if not session then
            m.UnloadAnims()
        end

        return
    end

    if current.opponentPed then
        current.countdownStarted = true
        runFight(current)
    else
        m:EmitServer("duelReady")
    end
end

m:OnNet("duelCountdown", function()
    local current = session
    if not current or current.countdownStarted then
        return
    end

    current.countdownStarted = true

    m:Thread(function()
        runFight(current)
    end)
end)

m:OnNet("duelProposed", function(challengerServerId, challengerName, stake)
    local message
    if stake then
        message = i18nU('duel_proposed_stake_msg', challengerName, stake.amount)
    else
        message = i18nU('duel_proposed_msg', challengerName)
    end

    GAME.ChoiceNotification(i18nU('duel'), ("~y~%s"):format(challengerName), message, "CHAR_ACTING_UP", nil, function()
        m:EmitServer("answerDuel", challengerServerId, true)
    end, function()
        m:EmitServer("answerDuel", challengerServerId, false)
    end)
end)

local function startSession(data)
    session = {
        opponentServerId = data.opponentServerId,
        opponentPed = data.opponentPed,
        onStrike = data.onStrike,
        opponentName = data.opponentName,
        opponentOrg = data.opponentOrg,
        localName = data.localName,
        localOrg = data.localOrg,
        center = data.center,
        stake = data.stake,
        durationMs = data.durationMs,
        countdownStarted = false,
        endsAt = 0,
        combo = 0,
        comboAt = 0,
        active = false,
    }

    local current = session

    sessionSerial = sessionSerial + 1
    m.StopKnockout()

    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, true)
    enterFightMode()

    if not data.opponentPed then
        startSessionWatcher()
    end

    m:Thread(function()
        runDuelIntro(current, data)
    end)

    return current
end

m:OnNet("startDuel", function(data)
    if session then
        return
    end

    startSession(data)
end)

m:OnNet("applyHit", function(damage, hitType, moveId)
    if not session or not session.active then
        return
    end

    if damage > 0 then
        local ped = CPlayer().Ped
        local health = GetEntityHealth(ped)
        local damagedHealth = math.max(CFG.MinHealthClamp, health - damage)

        if damagedHealth < health then
            SetEntityHealth(ped, damagedHealth)
        end
    end

    m.OnLocalHit(hitType, moveId)
end)

m:OnNet("hitConfirmed", function(hitType)
    if not session or not session.active then
        return
    end

    m.OnHitConfirmed(hitType)
end)

m:OnNet("pairedScene", function(kind, index, attackerServerId)
    if not session or not session.active then
        return
    end

    m.OnPairedScene(kind, index, attackerServerId)
end)

m:OnNet("comboUpdate", function(comboCount)
    if not session then
        return
    end

    session.combo = comboCount
    session.comboAt = GetGameTimer()
end)

m:OnNet("opponentStamina", function(stamina)
    if not session then
        return
    end

    session.opponentStamina = stamina
end)

local function endSession(result)
    if not session then
        return
    end

    local endedSession = session
    session = nil

    if not endedSession.active then
        m.UnloadAnims()
    end

    m.StopCombat(endedSession)
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, nil)
    releaseFightAnimations()

    local ped = CPlayer().Ped
    if result.restoreHealth and result.restoreHealth > 0 and not IsEntityDead(ped) then
        SetEntityHealth(ped, result.restoreHealth)
    end

    local localServerId = CPlayer().ServerID
    local outcome

    if result.winnerServerId == localServerId then
        outcome = 'won'
        m.PlayCelebration(ped)
        PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET", true)
    elseif result.winnerServerId then
        outcome = 'lost'
        m.PlayKnockout(CFG.LoserKoDurationMs)
        PlaySoundFrontend(-1, "LOOSE_MATCH", "HUD_MINI_GAME_SOUNDSET", true)
    elseif result.reason == "draw" then
        outcome = 'draw'
        PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", true)
    end

    local serial = sessionSerial

    SEED.SetTimeout(CFG.ResultDurationMs, function()
        if sessionSerial == serial then
            m.ReleaseSfx()
        end
    end)

    if not outcome then
        ui.HideDuel()
        restoreFightHud()
        GAME.Notification(i18nU('duel_voided'))
        return
    end

    if outcome == 'lost' and result.reason == 'ko' then
        m.PlaySfx('ko_ring')
    end

    ui.PatchDuel({ phase = 'result', result = outcome, ko = result.reason == 'ko' })

    m:Thread(function()
        Wait(CFG.ResultDurationMs)

        if sessionSerial == serial then
            ui.HideDuel()
            restoreFightHud()
        end
    end)
end

m:OnNet("duelEnd", endSession)

function m.StartLocalDuel(data)
    if session then
        return nil
    end

    return startSession(data)
end

function m.EndLocalDuel(result)
    endSession(result)
end

local function proposeDuel(targetServerId, stakeChoice)
    m:EmitServerCb("proposeDuel", function(err, stake)
        if err then
            GAME.Notification(i18nU(CFG.Errors[err] or CFG.Errors[0x1]))
            return
        end

        if stake then
            local orgs = ("~y~%s~s~ %s ~y~%s"):format(stake.challengerOrgLabel, i18n('hud.duel.versus'), stake.targetOrgLabel)

            GAME.ChoiceNotification(i18nU('duel'), orgs, i18nU('duel_stake_confirm_msg', stake.amount), "CHAR_ACTING_UP", nil, function()
                proposeDuel(targetServerId, true)
            end, function(expired)
                if not expired then
                    proposeDuel(targetServerId, false)
                end
            end)
            return
        end

        GAME.Notification(i18nU('duel_proposal_sent'))
    end, targetServerId, stakeChoice)
end

m:OnStart(function()
    m.RegisterCombatControls()

    target.Player({ distance = CFG.MaxProposeDistance })
        :AddOption(i18nU('duel_propose'), 'hand-fist')
        :ShowWhen(function(ctx)
            return CPlayer().OnFoot
                and not IsPedInAnyVehicle(ctx.entity, false)
        end)
        :UnlockWhen(function()
            if session then
                return false, i18nU('already_in_progress')
            end

            if parties.GetCurrentParty() then
                return false, i18nU('duel_err_in_party')
            end

            return true
        end)
        :on('select', function(ctx)
            local playerId = NetworkGetPlayerIndexFromPed(ctx.entity)
            if not playerId or playerId == -1 or not NetworkIsPlayerActive(playerId) then
                return
            end

            proposeDuel(GetPlayerServerId(playerId))
        end)
end)
