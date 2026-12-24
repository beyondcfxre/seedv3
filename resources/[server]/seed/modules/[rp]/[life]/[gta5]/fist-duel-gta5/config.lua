--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.MaxProposeDistance = 3.0
CFG.ProposalTimeoutMs = 30000
CFG.ProposeCooldownMs = 15000
CFG.MaxStartDistance = 10.0

CFG.ArenaRadius = 20.0
CFG.OutOfBoundsGraceMs = 8000
CFG.OutOfBoundsForfeitRatio = 1.6
CFG.MaxDuelDurationMs = 180000

CFG.SplashDurationMs = 3500
CFG.CountdownDurationMs = 3600
CFG.ResultDurationMs = 4000
CFG.ReadyTimeoutMs = 5000

CFG.KickKey = { 'keyboard', 'r' }
CFG.KickPadKey = { 'PAD_ANALOGBUTTON', 'RRIGHT_INDEX' }
CFG.LowKickKey = { 'keyboard', 'q' }
CFG.LowKickPadKey = { 'PAD_ANALOGBUTTON', 'RUP_INDEX' }
CFG.GuardKey = { 'keyboard', 'LCONTROL' }
CFG.GuardPadKey = { 'PAD_ANALOGBUTTON', 'R1_INDEX' }
CFG.SlipKey = { 'keyboard', 'SPACE' }
CFG.SlipPadKey = { 'PAD_ANALOGBUTTON', 'RLEFT_INDEX' }

CFG.StrafeClipset = 'clipset@seed@fist_duel@strafe'

CFG.MinHealthClamp = 110
CFG.KoHealthThreshold = 115
CFG.DamageScale = 1.0

CFG.AnimSpeed = 1.4
CFG.SceneAnimSpeed = { counter = 1.4, finisher = 1.0 }

CFG.SfxDistance = 25.0
CFG.SfxVolume = 1.0

CFG.HitTolerance = 0.45
CFG.HitFacingDot = 0.35
CFG.NetSendLeadMs = 120
CFG.ChainPhase = 0.7
CFG.MinStrikeGapMs = 150
CFG.SpacingMaxSpeed = 6.0
CFG.SpacingTolerance = 0.1
CFG.OpenerMinDistance = 1.6
CFG.StrikeStaminaCost = { punch = 6, elbow = 9, knee = 10, kick = 12, low = 7 }
CFG.TierStaminaBonus = 4

CFG.ReactMaxLockMs = 600

CFG.ComboWindowMs = 2500
CFG.ComboDamageBonus = 0.1
CFG.ComboMaxStacks = 5

CFG.GuardDamageMult = 0.3
CFG.GuardHitStaminaCost = 12
CFG.GuardHoldDrainPerSecond = 8.0
CFG.GuardMoveRate = 0.6
CFG.NextGuardDelayMs = 250
CFG.GuardBreakDamageMult = 1.25
CFG.GuardBreakRagdollMs = 1500

CFG.ParryWindowMs = 350
CFG.ParryCooldownMs = 1000
CFG.ParryStaminaReward = 20
CFG.CounterStaminaPenalty = 25
CFG.ParryStaggerMs = 800
CFG.CounterScene = false
CFG.CounterDamage = 18

CFG.SlipWindowMs = 450
CFG.SlipStaminaCost = 15
CFG.SlipCooldownMs = 900

CFG.FinisherEnabled = true
CFG.FreeFinishers = { 1 }

CFG.ServerReachSlack = 1.5
CFG.ServerStrikeGapRatio = 0.5
CFG.ServerSceneGraceMs = 300
CFG.ServerLatencyToleranceMs = 150
CFG.ServerStaminaTolerance = 5

CFG.MaxStamina = 100
CFG.StaminaRegenPerSecond = 12.0
CFG.StaminaRegenDelayMs = 1000
CFG.ExhaustedThreshold = 10
CFG.ExhaustedMoveRate = 0.8
CFG.ExhaustedDamageMult = 0.5

CFG.LoserKoDurationMs = 10000
CFG.WinCelebrations = {
    { dict = 'rcmfanatic1celebrate', clip = 'celebrate', loop = true },
    { dict = 'anim@mp_player_intcelebration%s@shadow_boxing', clip = 'shadow_boxing' },
    { dict = 'anim@arena@celeb@podium@no_prop@', clip = 'regal_a_1st', loop = true },
}

CFG.InfluenceStake = 25
CFG.InfluenceStakePermission = E.SGPermissions.MANAGE_TREASURY
CFG.InfluenceStakePairCooldownMs = 60 * 60 * 1000
CFG.InfluenceStakeDailyCap = 100

CFG.Errors = {
    [0x1] = "generic_error",
    [0x2] = "duel_err_too_far",
    [0x3] = "pl_alr_party",
    [0x4] = "duel_err_not_able",
    [0x5] = "duel_err_in_vehicle",
    [0x6] = "duel_err_cooldown",
    [0x7] = "duel_err_pending",
}

Modules.Get("fist-duel-gta5"):CFG(CFG)
