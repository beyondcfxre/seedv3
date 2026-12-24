--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local eAF <const> = rageE.AF

local STRIKE_FLAGS <const> = eAF.NOT_INTERRUPTABLE
local REACTION_FLAGS <const> = eAF.DEFAULT
local REACTION_BLEND_IN <const> = 16.0
local GUARD_FLAGS <const> = eAF.UPPERBODY | eAF.SECONDARY
local SCENE_FLAGS <const> = eAF.OVERRIDE_PHYSICS | eAF.NOT_INTERRUPTABLE
local SCENE_BLEND_IN <const> = 1000.0

local STRIKES_DICT <const> = m.StrikesDict

local CLIPSET_LOAD_TIMEOUT_MS <const> = 3000
local ANIMS_LOAD_TIMEOUT_MS <const> = CFG.SplashDurationMs + CFG.ReadyTimeoutMs

local CLIP_START_GRACE_MS <const> = 300
local CLIP_SCAN_INTERVAL_MS <const> = 50

local MAX_ROOT_HEIGHT <const> = 1.2
local STANDING_ROOT_HEIGHT <const> = 1.0

local movesByInput = {}

local combatClips = {}
local combatClipKeys = {}

local function addCombatClip(dict, clip)
    local key = dict .. '/' .. clip

    if not combatClipKeys[key] then
        combatClipKeys[key] = true
        combatClips[#combatClips + 1] = { dict = dict, clip = clip }
    end
end

for id, move in pairs(m.Moves) do
    move.id = id

    local entry = movesByInput[move.input]
    if not entry then
        entry = { openers = {}, moves = {} }
        movesByInput[move.input] = entry
    end

    local list = move.opener and entry.openers or entry.moves
    list[#list + 1] = move

    addCombatClip(STRIKES_DICT, move.clip)
    addCombatClip(STRIKES_DICT, move.react)
    addCombatClip(STRIKES_DICT, move.block)
    addCombatClip(STRIKES_DICT, move.slip)
end

for _, dodges in pairs(m.Dodges) do
    for i = 1, #dodges do
        addCombatClip(dodges[i].dict, dodges[i].clip)
    end
end

local fastClips = {}
local nextScanAt = {}
local playingScenes = {}

local function setFastClip(ped, dict, clip, speed)
    fastClips[ped] = speed ~= 1.0 and { dict = dict, clip = clip, speed = speed, startedAt = GetGameTimer() } or nil
end

local freeAnims = nil

function m.LoadAnims()
    if freeAnims then
        return
    end

    local frees = {}

    for i = 1, #m.Dicts do
        local dict = m.Dicts[i]

        if DoesAnimDictExist(dict) then
            RequestAnimDict(dict)
        else
            IO.Warn(("Duel: anim dictionary %s is not streamed"):format(dict))
        end
    end

    RequestClipSet(CFG.StrafeClipset)

    local timeoutAt = GetGameTimer() + ANIMS_LOAD_TIMEOUT_MS

    for i = 1, #m.Dicts do
        local dict = m.Dicts[i]

        if DoesAnimDictExist(dict) then
            while not HasAnimDictLoaded(dict) and GetGameTimer() < timeoutAt do
                Wait(0)
            end

            if not HasAnimDictLoaded(dict) then
                IO.Warn(("Duel: anim dictionary %s did not load in time"):format(dict))
            end

            frees[#frees + 1] = function()
                RemoveAnimDict(dict)
            end
        end
    end

    local clipSetTimeout = GetGameTimer() + CLIPSET_LOAD_TIMEOUT_MS
    while not HasClipSetLoaded(CFG.StrafeClipset) and GetGameTimer() < clipSetTimeout do
        Wait(0)
    end

    if HasClipSetLoaded(CFG.StrafeClipset) then
        frees[#frees + 1] = function()
            RemoveClipSet(CFG.StrafeClipset)
        end
    else
        IO.Warn(("Duel: clip set %s did not load"):format(CFG.StrafeClipset))
    end

    freeAnims = function()
        for i = 1, #frees do
            frees[i]()
        end
    end
end

function m.UnloadAnims()
    if freeAnims then
        freeAnims()
        freeAnims = nil
    end
end

function m.ApplyStance(ped)
    if HasClipSetLoaded(CFG.StrafeClipset) then
        SetPedStrafeClipset(ped, CFG.StrafeClipset)
    end
end

function m.ResetStance(ped)
    ResetPedStrafeClipset(ped)
end

local function getClipDurationMs(dict, clip, speed)
    return GetAnimDuration(dict, clip) * 1000 / (speed or 1.0)
end

function m.PickMove(input, comboDepth, distance, lastMoveId)
    local entry = movesByInput[input]

    if not comboDepth and distance > CFG.OpenerMinDistance and #entry.openers > 0 then
        return entry.openers[math.random(#entry.openers)]
    end

    local maxTier = m.GetMaxTier(comboDepth)
    local candidates, totalWeight = {}, 0

    for i = 1, #entry.moves do
        local move = entry.moves[i]

        if move.tier <= maxTier and move.id ~= lastMoveId then
            local weight = 4 - move.tier
            candidates[#candidates + 1] = { move = move, weight = weight }
            totalWeight += weight
        end
    end

    local roll = math.random() * totalWeight
    for i = 1, #candidates do
        roll -= candidates[i].weight
        if roll <= 0 then
            return candidates[i].move
        end
    end

    return candidates[#candidates].move
end

function m.UpdateAnimSpeed(ped, remote)
    local now = GetGameTimer()
    local fast = fastClips[ped]

    if fast then
        if IsEntityPlayingAnim(ped, fast.dict, fast.clip, 3) then
            SetEntityAnimSpeed(ped, fast.dict, fast.clip, fast.speed)
            return
        end

        if (now - fast.startedAt) < CLIP_START_GRACE_MS then
            return
        end

        fastClips[ped] = nil
    end

    if not remote or now < (nextScanAt[ped] or 0) then
        return
    end

    nextScanAt[ped] = now + CLIP_SCAN_INTERVAL_MS

    for i = 1, #combatClips do
        local entry = combatClips[i]

        if IsEntityPlayingAnim(ped, entry.dict, entry.clip, 3) then
            setFastClip(ped, entry.dict, entry.clip, CFG.AnimSpeed)
            SetEntityAnimSpeed(ped, entry.dict, entry.clip, CFG.AnimSpeed)
            return
        end
    end
end

function m.ResetAnimSpeeds()
    fastClips = {}
    nextScanAt = {}
    playingScenes = {}
end

function m.AreStrikesLoaded()
    if HasAnimDictLoaded(STRIKES_DICT) then
        return true
    end

    IO.Warn(("Duel: anim dictionary %s is not loaded anymore, requested again"):format(STRIKES_DICT))
    RequestAnimDict(STRIKES_DICT)

    return false
end

function m.PlayStrike(ped, move)
    TaskPlayAnim(ped, STRIKES_DICT, move.clip, 8.0, -4.0, -1, STRIKE_FLAGS, 0.0, false, false, false)
    setFastClip(ped, STRIKES_DICT, move.clip, CFG.AnimSpeed)

    return m.GetStrikeDurationMs(move)
end

function m.IsPlayingStrike(ped, move)
    return IsEntityPlayingAnim(ped, STRIKES_DICT, move.clip, 3)
end

function m.PlayReaction(ped, clip, upperBody)
    local startPhase = m.ReactionSnaps[clip] or 0.0
    local durationMs = getClipDurationMs(STRIKES_DICT, clip, CFG.AnimSpeed) * (1.0 - startPhase)

    if not m.AreStrikesLoaded() then
        return durationMs
    end

    TaskPlayAnim(ped, STRIKES_DICT, clip, REACTION_BLEND_IN, -4.0, -1, upperBody and GUARD_FLAGS or REACTION_FLAGS, startPhase,
        false, false, false)
    setFastClip(ped, STRIKES_DICT, clip, CFG.AnimSpeed)

    return durationMs
end

function m.PlayGuard(ped)
    TaskPlayAnim(ped, STRIKES_DICT, m.GuardClip, 8.0, 8.0, -1, GUARD_FLAGS | eAF.LOOPING, 0.0, false, false, false)
end

function m.StopGuard(ped)
    StopAnimTask(ped, STRIKES_DICT, m.GuardClip, 4.0)
end

function m.GetPlayingStrike(ped)
    for _, move in pairs(m.Moves) do
        if IsEntityPlayingAnim(ped, STRIKES_DICT, move.clip, 3) then
            return move
        end
    end

    return nil
end

function m.PlayDodge(ped, direction)
    local dodges = m.Dodges[direction]
    local dodge = dodges[math.random(#dodges)]

    TaskPlayAnim(ped, dodge.dict, dodge.clip, 8.0, -4.0, -1, REACTION_FLAGS, 0.0, false, false, false)
    setFastClip(ped, dodge.dict, dodge.clip, CFG.AnimSpeed)

    return getClipDurationMs(dodge.dict, dodge.clip, CFG.AnimSpeed)
end

local function rotateOffset(right, ahead, heading)
    local h = math.rad(heading)
    return right * math.cos(h) - ahead * math.sin(h), right * math.sin(h) + ahead * math.cos(h)
end

local function getSceneOrigin(dict, attackerClip, placement, attackerPed, victimPed)
    local coords = GetEntityCoords(attackerPed)
    local victimCoords = victimPed and DoesEntityExist(victimPed) and GetEntityCoords(victimPed)
    local heading, centerX, centerY

    if victimCoords then
        local toVictim = victimCoords - coords
        heading = GetHeadingFromVector_2d(toVictim.x, toVictim.y) - GetHeadingFromVector_2d(placement[1], placement[2])
        centerX, centerY = (coords.x + victimCoords.x) / 2, (coords.y + victimCoords.y) / 2
    else
        local startRot = GetAnimInitialOffsetRotation(dict, attackerClip, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2)
        heading = GetEntityHeading(attackerPed) - startRot.z
    end

    local startPos = GetAnimInitialOffsetPosition(dict, attackerClip, 0.0, 0.0, 0.0, 0.0, 0.0, heading, 0.0, 2)

    local x, y = coords.x - startPos.x, coords.y - startPos.y
    if victimCoords then
        local halfX, halfY = rotateOffset(placement[1] / 2, placement[2] / 2, heading)
        x, y = centerX - halfX - startPos.x, centerY - halfY - startPos.y
    end

    local rootZ = coords.z
    local foundGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
    if foundGround and (rootZ - groundZ) > MAX_ROOT_HEIGHT then
        rootZ = groundZ + STANDING_ROOT_HEIGHT
    end

    return vector4(x, y, rootZ - startPos.z, heading)
end

local function getVictimOrigin(origin, placement)
    local offsetX, offsetY = rotateOffset(placement[1], placement[2], origin.w)

    return vector4(origin.x + offsetX, origin.y + offsetY, origin.z, origin.w + placement[3])
end

function m.TrackScene(ped, kind, index, isAttacker)
    local scene = m.Scenes[kind]
    local dict = m.GetSceneDict(index)
    local clip = (isAttacker and scene.attackerClip or scene.victimClip):format(index)

    playingScenes[ped] = { dict = dict, clip = clip }
    setFastClip(ped, dict, clip, CFG.SceneAnimSpeed[kind])
end

function m.StopScene(ped)
    local playing = playingScenes[ped]
    if not playing then
        return
    end

    playingScenes[ped] = nil
    StopAnimTask(ped, playing.dict, playing.clip, 2.0)
end

function m.PlayScene(kind, index, attackerPed, victimPed, isAttacker, ped)
    local scene = m.Scenes[kind]
    local dict = m.GetSceneDict(index)
    local attackerClip = scene.attackerClip:format(index)
    local clip = isAttacker and attackerClip or scene.victimClip:format(index)
    local placement = scene.victims[index]
    local origin = getSceneOrigin(dict, attackerClip, placement, attackerPed, victimPed)

    if not isAttacker then
        origin = getVictimOrigin(origin, placement)
    end

    ped = ped or CPlayer().Ped

    TaskPlayAnimAdvanced(ped, dict, clip, origin.x, origin.y, origin.z, 0.0, 0.0, origin.w, SCENE_BLEND_IN, -8.0, -1,
        SCENE_FLAGS, 0.0, 0, 0)
    m.TrackScene(ped, kind, index, isAttacker)

    return m.GetSceneDurationMs(kind, index)
end

function m.PlayCelebration(ped)
    local celebration = CFG.WinCelebrations[math.random(#CFG.WinCelebrations)]
    local dict = celebration.dict:format(IsPedMale(ped) and 'male' or 'female')

    if not DoesAnimDictExist(dict) then
        IO.Warn(("Duel: anim dictionary %s does not exist"):format(dict))
        return
    end

    m:Thread(function()
        local freeDict = GAME.RequestAnimDict(dict)

        if DoesEntityExist(ped) and IsPedOnFoot(ped) and not IsEntityDead(ped) and not IsPedRagdoll(ped) then
            TaskPlayAnim(ped, dict, celebration.clip, 4.0, -4.0, CFG.ResultDurationMs,
                celebration.loop and eAF.LOOPING or eAF.DEFAULT, 0.0, false, false, false)
        end

        Wait(CFG.ResultDurationMs)
        freeDict()
    end)
end
