--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local netEventMod = Modules.Get("net-event")

local target = Modules.Get("target")

local inventory = Modules.Get("inventory")

local event = m.GetEventFactory(m.AutoEventType.THREATS)

local STEPS <const> = {
    i18n("illegal_events_threats_step_boss"),
    i18n("illegal_events_threats_step_victim"),
    i18n("illegal_events_threats_step_reward"),
}

event:on("started", function()
    local data <const> = event:GetCurrentEventData()
    m.SetMissionText(i18n("illegal_events_threats_see_criminal"), false, STEPS, 1)
    m.SetObjectiveBlip(data.criminal.position.xyz, 280, 1, i18nU("criminal"), true)
end)

local function victimVoice(ped)
    return IsPedMale(ped) and "victimMale" or "victimFemale"
end

local function spawnPed(model, position)
    local ped <const> = GAME.SpawnPed(model, position.xyz, position.w, false, true)

    SetPedDefaultComponentVariation(ped)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)

    return ped
end

local function playAnim(ped, dict, name, flag)
    local freeAnimDict <const> = GAME.RequestAnimDict(dict)

    TaskPlayAnim(ped, dict, name, rageE.BlendSpeed.SLOW_BLEND_IN, rageE.BlendSpeed.SLOW_BLEND_OUT, -1, flag, 0.0, false, false, false)

    freeAnimDict()
end

local _, guardGroup <const> = AddRelationshipGroup("THREATS_GUARDS")

local function setHostile(hostile)
    if hostile then
        SetRelationshipBetweenGroups(rageE.RelationshipType.HATE, guardGroup, `PLAYER`)
        SetRelationshipBetweenGroups(rageE.RelationshipType.HATE, `PLAYER`, guardGroup)
    else
        ClearRelationshipBetweenGroups(rageE.RelationshipType.HATE, guardGroup, `PLAYER`)
        ClearRelationshipBetweenGroups(rageE.RelationshipType.HATE, `PLAYER`, guardGroup)
    end
end

local victimZone, victimPed = nil, nil

local function areGuardsDown()
    local data <const> = victimZone.data

    for index = 1, #data.guardModels do
        if not data.downed[index] then
            return false
        end
    end

    return true
end

local guards = {}

local function forEachGuard(fn)
    for index, guard in pairs(guards) do
        if not victimZone.data.downed[index] and DoesEntityExist(guard) then
            fn(guard)
        end
    end
end

local function aggressorPed()
    local player <const> = GetPlayerFromServerId(victimZone.data.target)

    return player ~= -1 and GetPlayerPed(player)
end

local function alertGuard(guard, aggressor)
    ClearPedTasksImmediately(guard)
    SetCurrentPedWeapon(guard, joaat(CFG.ThreatsGuardWeapon), true)

    if victimZone.data.fighting then
        SetBlockingOfNonTemporaryEvents(guard, aggressor ~= CPlayer().Ped)
        TaskCombatPed(guard, aggressor, rageE.CombatPedFlags.NONE, rageE.ThreatResponseFlags.CAN_FIGHT_ARMED_PEDS_WHEN_NOT_ARMED)
        return
    end

    TaskAimGunAtEntity(guard, aggressor, -1, false)
end

local SHOOT_FIRST_DELAY <const> = 10000
local huntingVictim = false
local appliedAlert = nil
local downAnnounced = false
local nextChatterAt = 0
local shootFirstAt = 0

local function applyGuards()
    local data <const> = victimZone.data

    for index, guard in pairs(guards) do
        if data.downed[index] and DoesEntityExist(guard) and not IsPedDeadOrDying(guard, true) then
            SetEntityHealth(guard, 0)
        end
    end

    if huntingVictim and not downAnnounced and areGuardsDown() then
        downAnnounced = true

        m.SetMissionText(i18n("illegal_events_threats_aim_victim"), false, STEPS, 2)
    end

    local aggressor <const> = data.alerted and aggressorPed()
    local alert <const> = aggressor and ("%s:%s"):format(data.fighting, aggressor) or nil

    if alert == appliedAlert then
        return
    end

    if not appliedAlert then
        nextChatterAt = 0
        shootFirstAt = GetGameTimer() + SHOOT_FIRST_DELAY

        if victimPed then
            playAnim(victimPed, "missminuteman_1ig_2", "handsup_base", rageE.AnimationFlags.LOOPING)
        end
    end

    appliedAlert = alert
    setHostile(data.fighting and aggressor == CPlayer().Ped)

    forEachGuard(function(guard)
        alertGuard(guard, aggressor)
    end)
end

local GUARD_SPACING <const> = 1.4
local GUARD_FORWARD <const> = 0.5
local GUARD_SCENARIOS <const> = { "WORLD_HUMAN_GUARD_STAND", "WORLD_HUMAN_SMOKING" }

local function spawnGuard(victim, index, model, position)
    local spot <const> = GetOffsetFromEntityInWorldCoords(victim, index == 1 and -GUARD_SPACING or GUARD_SPACING, GUARD_FORWARD, 0.0)
    local guard <const> = GAME.SpawnPed(model, vector3(spot.x, spot.y, position.z), position.w, false, true)

    SetBlockingOfNonTemporaryEvents(guard, true)
    TaskStartScenarioInPlace(guard, GUARD_SCENARIOS[index], 0, true)

    return guard
end

local GUARD_ARMOUR <const> = 100
local GUARD_ACCURACY <const> = 25

local function spawnGuards(zone)
    local data <const> = zone.data

    for index, model in ipairs(data.guardModels) do
        if victimZone ~= zone or not victimPed then
            return
        end

        if not (guards[index] and DoesEntityExist(guards[index])) then
            local guard <const> = spawnGuard(victimPed, index, model, data.position)

            if victimZone ~= zone then
                DeleteEntity(guard)
                return
            end

            SetPedRelationshipGroupHash(guard, guardGroup)
            GiveWeaponToPed(guard, joaat(CFG.ThreatsGuardWeapon), 250, false, true)
            SetPedDropsWeaponsWhenDead(guard, false)
            SetPedArmour(guard, GUARD_ARMOUR)
            SetPedAccuracy(guard, GUARD_ACCURACY)
            SetPedCombatAttributes(guard, rageE.CombatAttribute.CAN_FIGHT_ARMED_PEDS_WHEN_NOT_ARMED, true)
            SetPedFleeAttributes(guard, rageE.FleeAttribute.NEVER_FLEE, true)

            guards[index] = guard
        end
    end
end

local LINE_VOICES <const> = {
    boss = "G_M_Y_LOST_01_WHITE_FULL_01",
    victimMale = "A_M_M_BUSINESS_01_WHITE_FULL_01",
    victimFemale = "A_F_Y_BUSINESS_02_WHITE_FULL_01",
    playerMale = "G_M_Y_BALLAORIG_01_BLACK_FULL_01",
    playerFemale = "A_F_Y_HIPSTER_01_WHITE_FULL_01",
    guard = "S_M_Y_COP_01_WHITE_FULL_01",
}

local function spawnVictim(zone)
    local data <const> = zone.data
    if data.leaving or data.scaredBy then
        return
    end

    local ped <const> = spawnPed(data.model, data.position)

    if victimZone ~= zone then
        DeleteEntity(ped)
        return
    end

    victimPed = ped

    SetAmbientVoiceName(ped, LINE_VOICES[victimVoice(ped)])
    SetPedCanBeTargetted(ped, true)
    TaskStartScenarioInPlace(ped, data.scenario, 0, false)

    spawnGuards(zone)

    if victimZone == zone then
        appliedAlert = nil

        applyGuards()
    end
end

local function syncHud(state)
    ui.SendHud({
        action = "hud_setCinematic",
        cinematic = {
            line = state.line,
            target = state.target,
        },
    })
end

local function speak(ped, name, speech)
    PlayPedAmbientSpeechWithVoiceNative(ped, speech, LINE_VOICES[name], "SPEECH_PARAMS_FORCE", false)
end

local scene = nil

local function isLineShown(state, id)
    return scene == state and not state.cancelled and state.line ~= nil and state.line.id == id
end

local function playVoice(state, ped, voice, speeches)
    local id <const> = state.lineId
    local name <const> = voice == "boss" and voice or voice .. (IsPedMale(ped) and "Male" or "Female")

    state.speaking = id

    m:ThreadNow(function()
        StopCurrentPlayingAmbientSpeech(ped)
        CreateNewScriptedConversation()
        AddPedToConversation(0, ped, LINE_VOICES[name])

        for _, speech in ipairs(speeches) do
            AddLineToConversation(0, speech, "", 0, 0, true, true, false, false, 0, false, false, false)
        end

        PlayFacialAnim(ped, "mic_chatter", "mp_facial")
        StartScriptConversation(false, false, false, true)

        while IsScriptedConversationOngoing() and isLineShown(state, id) and DoesEntityExist(ped) do
            Wait(0)
        end

        StopScriptedConversation(false)

        if DoesEntityExist(ped) then
            PlayFacialAnim(ped, "mood_normal_1", IsPedMale(ped) and "facials@gen_male@base" or "facials@gen_female@base")
        end

        if state.speaking == id then
            state.speaking = nil
        end
    end)
end

local function say(state, ped, speaker, text, voice, speeches)
    state.lineId = (state.lineId or 0) + 1
    state.line = { id = state.lineId, speaker = speaker and speaker.name, tone = speaker and speaker.tone, text = text }

    syncHud(state)
    playVoice(state, ped, voice, speeches)
end

local function isCancelled(state)
    state.cancelled = state.cancelled or CPlayer().Dead

    return state.cancelled
end

local function waitUnlessCancelled(state, duration)
    local endTime <const> = GetGameTimer() + duration

    while GetGameTimer() < endTime do
        if isCancelled(state) then
            return false
        end

        Wait(0)
    end

    return true
end

local VOICE_OVERRUN <const> = 6000

local function waitSpeechUnlessCancelled(state, duration)
    if not waitUnlessCancelled(state, duration) then
        return false
    end

    local endTime <const> = GetGameTimer() + VOICE_OVERRUN

    while state.speaking == state.lineId and GetGameTimer() < endTime do
        if state.cancelled then
            return false
        end

        Wait(0)
    end

    return true
end

local function storyLine(line)
    return i18n(("illegal_events_threats_story_%d_%s"):format(event:GetCurrentEventData().story, line))
end

local GIVER_GRIP <const> = { offset = vector3(-0.02, -0.013, -0.02), rotation = vector3(90.0, 0.0, 0.0) }
local TAKER_GRIP <const> = { offset = vector3(0.0, 0.02, 0.0), rotation = vector3(-90.0, 0.0, 0.0) }
local CASH_GRIP <const> = { offset = vector3(0.0, -0.03, 0.0), rotation = vector3(180.0, 180.0, 270.0) }

local function attachToHand(prop, ped, grip)
    DetachEntity(prop, false, false)
    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand), grip.offset.x, grip.offset.y, grip.offset.z, grip.rotation.x, grip.rotation.y, grip.rotation.z, true, true, false, false, rageE.EulerRotOrder.YXZ, true)
end

local function attachProp(state, model, ped)
    local freeModel <const> = GAME.RequestModel(model)
    local coords <const> = GetEntityCoords(ped)
    local prop <const> = CreateObject(joaat(model), coords.x, coords.y, coords.z, false, false, false)

    freeModel()
    attachToHand(prop, ped, GIVER_GRIP)
    state.entities[#state.entities + 1] = prop

    return prop
end

local function stopSound(state)
    if state.sound then
        StopSound(state.sound)
        ReleaseSoundId(state.sound)

        state.sound = nil
    end
end

local function createCam(from, to, fov, shake)
    local cam <const> = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", false)
    local distance <const> = #(to - from)

    SetCamCoord(cam, from.x, from.y, from.z)
    PointCamAtCoord(cam, to.x, to.y, to.z)
    SetCamFov(cam, fov)
    SetCamAffectsAiming(cam, false)
    SetCamUseShallowDofMode(cam, true)
    SetCamNearDof(cam, distance * 0.6)
    SetCamFarDof(cam, distance * 1.6)
    SetCamDofStrength(cam, 0.8)

    if shake then
        ShakeCam(cam, "HAND_SHAKE", shake)
    end

    return cam
end

local function releaseCams(state)
    for _, cam in ipairs(state.cams) do
        GAME.DestroyCam(cam)
    end

    state.cams = {}
end

local function switchCamera(state, shot, duration)
    local cam <const> = createCam(shot.from, shot.to, shot.fov, shot.shake)
    local endCam = shot.endFrom and createCam(shot.endFrom, shot.endTo or shot.to, shot.endFov or shot.fov, shot.shake)

    if shot.ped then
        PointCamAtPedBone(cam, shot.ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0, true)

        if endCam then
            PointCamAtPedBone(endCam, shot.ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0, true)
        end
    end

    SetCamActive(cam, true)
    RenderScriptCams(true, not state.rendering, 700, true, true)
    releaseCams(state)

    state.rendering = true
    state.cams[#state.cams + 1] = cam

    if endCam then
        state.cams[#state.cams + 1] = endCam

        SetCamActiveWithInterp(endCam, cam, duration, 1, 1)
    end
end

local PREVIEW_RADIUS <const> = 6.0

local function previewVictim(state, victimData)
    local coords <const> = victimData.position.xyz

    PlaySoundFrontend(-1, "Hit_In", "PLAYER_SWITCH_CUSTOM_SOUNDSET", true)
    AnimpostfxPlay("CamPushInNeutral", 0, false)
    DoScreenFadeOut(350)

    if not waitUnlessCancelled(state, 400) then
        return
    end

    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)
    NewLoadSceneStartSphere(coords.x, coords.y, coords.z, 80.0, 0)

    local loadEnd <const> = GetGameTimer() + 4000
    while not IsNewLoadSceneLoaded() and GetGameTimer() < loadEnd do
        if isCancelled(state) then
            return
        end

        Wait(0)
    end

    local data <const> = event:GetCurrentEventData()
    local target <const> = spawnPed(victimData.model, victimData.position)
    state.entities[#state.entities + 1] = target

    TaskStartScenarioInPlace(target, m.THREATS_STORIES[data.story].victimScenario, 0, false)

    for index, model in ipairs(data.guardModels) do
        state.entities[#state.entities + 1] = spawnGuard(target, index, model, victimData.position)
    end

    local angle <const> = math.rad(victimData.position.w + 135.0)
    local endAngle <const> = angle + math.rad(35.0)

    switchCamera(state, {
        from = coords + vector3(math.cos(angle) * PREVIEW_RADIUS, math.sin(angle) * PREVIEW_RADIUS, 22.0),
        endFrom = coords + vector3(math.cos(endAngle) * PREVIEW_RADIUS, math.sin(endAngle) * PREVIEW_RADIUS, 18.0),
        to = coords,
        fov = 40.0,
        endFov = 32.0
    }, 5600)

    SetTimecycleModifier("CAMERA_secuirity")
    SetTimecycleModifierStrength(0.55)

    state.target = { label = i18nU("target"), place = ("%s, %s"):format(GAME.GetStreetLabelAtCoord(coords), GAME.GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or "") }
    state.markedPed = target

    syncHud(state)

    state.sound = GetSoundId()
    PlaySoundFrontend(state.sound, "Change_Cam", "MP_CCTV_SOUNDSET", true)
    DoScreenFadeIn(400)

    if not waitUnlessCancelled(state, 5200) then
        return
    end

    stopSound(state)
    DoScreenFadeOut(350)

    if not waitUnlessCancelled(state, 400) then
        return
    end

    state.target = nil
    state.markedPed = nil

    syncHud(state)

    ClearTimecycleModifier()
    NewLoadSceneStop()
    ClearFocus()

    RenderScriptCams(false, false, 0, true, true)
    state.rendering = false
    releaseCams(state)
    DoScreenFadeIn(500)
end

local WALK_TIMEOUT <const> = 10000
local WALK_UP_DISTANCE <const> = 0.95

local function walkUpTo(state, ped, target)
    inventory.ClearHand()

    local arrived <const> = GAME.WalkTo(ped, target, nil, {
        timeout = WALK_TIMEOUT,
        distance = WALK_UP_DISTANCE,
        keepGoing = function()
            return not isCancelled(state)
        end
    })

    if not arrived then
        return false
    end

    FreezeEntityPosition(ped, true)

    return true
end

local function briefing(state, boss, victimData)
    local ped <const> = CPlayer().Ped

    TaskLookAtEntity(boss, ped, -1, rageE.LookAtFlags.WHILE_NOT_IN_FOV, rageE.LookAtPriority.HIGH)

    if not walkUpTo(state, ped, boss) then
        return
    end

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(boss, -0.92, 1.32, 0.75),
        endFrom = GetOffsetFromEntityInWorldCoords(boss, -0.75, 1.15, 0.7),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.0, 0.2, 0.6),
        fov = 42.0,
        shake = 0.3
    }, 3200)

    local bossLabel <const> = { name = i18nU("criminal"), tone = "danger" }
    say(state, boss, bossLabel, i18n("illegal_events_threats_boss_line_1"), "boss", { "GENERIC_HI", "GENERIC_INSULT_MED" })

    if not waitSpeechUnlessCancelled(state, 3200) then
        return
    end

    TaskLookAtEntity(ped, boss, -1, rageE.LookAtFlags.WHILE_NOT_IN_FOV, rageE.LookAtPriority.HIGH)
    playAnim(boss, "misscarsteal4@actor", "actor_berating_loop", rageE.AnimationFlags.LOOPING | rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(ped, 0.4, -0.5, 0.62),
        endFrom = GetOffsetFromEntityInWorldCoords(ped, 0.35, -0.35, 0.62),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.0, 0.0, 0.65),
        fov = 34.0,
        endFov = 30.0,
        shake = 0.2,
        ped = boss
    }, 4600)

    say(state, boss, bossLabel, storyLine(victimData.model:lower():find("_f_", 1, true) and "boss_2_f" or "boss_2_m"), "boss", { "CHAT_STATE", "PROVOKE_GENERIC" })

    if not waitSpeechUnlessCancelled(state, 4600) then
        return
    end

    local card <const> = attachProp(state, "p_ld_id_card_01", boss)
    playAnim(boss, "mp_common", "givetake2_a", rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)
    playAnim(ped, "mp_common", "givetake2_b", rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(boss, -0.6, 0.4, 0.3),
        endFrom = GetOffsetFromEntityInWorldCoords(boss, -0.55, 0.4, 0.25),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.1, 0.4, 0.1),
        fov = 45.0,
        endFov = 40.0,
        shake = 0.25
    }, 3800)

    say(state, boss, bossLabel, storyLine("boss_3"), "boss", { "BLOCKED_GENERIC", "PROVOKE_STARING", "SHOUT_THREATEN_PED" })

    if not waitUnlessCancelled(state, 940) then
        return
    end

    attachToHand(card, ped, TAKER_GRIP)

    if not waitUnlessCancelled(state, 500) then
        return
    end

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(ped, 0.4, -0.5, 0.62),
        endFrom = GetOffsetFromEntityInWorldCoords(ped, 0.35, -0.35, 0.62),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.0, 0.0, 0.65),
        fov = 34.0,
        endFov = 30.0,
        shake = 0.2,
        ped = boss
    }, 2360)

    if not waitSpeechUnlessCancelled(state, 2360) then
        return
    end

    state.line = nil
    syncHud(state)

    TaskClearLookAt(boss)
    TaskClearLookAt(ped)

    previewVictim(state, victimData)
end

local function payout(state, boss)
    local ped <const> = CPlayer().Ped

    TaskLookAtEntity(boss, ped, -1, rageE.LookAtFlags.WHILE_NOT_IN_FOV, rageE.LookAtPriority.HIGH)

    if not walkUpTo(state, ped, boss) then
        return
    end

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(boss, 0.92, 1.32, 0.75),
        endFrom = GetOffsetFromEntityInWorldCoords(boss, 0.75, 1.15, 0.7),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.0, 0.2, 0.6),
        fov = 40.0,
        shake = 0.25
    }, 3000)

    say(state, boss, { name = i18nU("criminal"), tone = "danger" }, storyLine("boss_4"), "boss", { "GENERIC_THANKS", "WON_DISPUTE" })

    if not waitSpeechUnlessCancelled(state, 3000) then
        return
    end

    local cash <const> = attachProp(state, "prop_anim_cash_pile_01", boss)
    playAnim(boss, "mp_common", "givetake2_a", rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)
    playAnim(ped, "mp_common", "givetake2_b", rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)

    switchCamera(state, {
        from = GetOffsetFromEntityInWorldCoords(boss, -0.6, 0.4, 0.3),
        endFrom = GetOffsetFromEntityInWorldCoords(boss, -0.55, 0.4, 0.25),
        to = GetOffsetFromEntityInWorldCoords(boss, 0.1, 0.4, 0.1),
        fov = 45.0,
        endFov = 40.0,
        shake = 0.2
    }, 2800)

    if not waitUnlessCancelled(state, 940) then
        return
    end

    attachToHand(cash, ped, CASH_GRIP)
    PlaySoundFrontend(-1, "LOCAL_PLYR_CASH_COUNTER_INCREASE", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", true)
    waitUnlessCancelled(state, 1860)
end

local AIM_DISTANCE <const> = 12.0

local function isShootingNear(target)
    local player <const> = CPlayer()

    return player.Shooting and #(player.Coords - GetEntityCoords(target)) <= AIM_DISTANCE
end

local function isAttacking(victim)
    if isShootingNear(victim) then
        return true
    end

    for _, guard in pairs(guards) do
        if DoesEntityExist(guard) and HasEntityBeenDamagedByEntity(guard, CPlayer().Ped, true) then
            return true
        end
    end

    return false
end

local GUARD_ALERT_DISTANCE <const> = 8.0

local function isProvoking(victim)
    local player <const> = CPlayer()

    if IsPlayerFreeAimingAtEntity(player.ID, victim) then
        return true
    end

    if IsPedArmed(player.Ped, rageE.WeaponCheckFlags.INCLUDE_GUN) and #(player.Coords - GetEntityCoords(victim)) <= GUARD_ALERT_DISTANCE then
        return true
    end

    for _, guard in pairs(guards) do
        if DoesEntityExist(guard) and IsPlayerFreeAimingAtEntity(player.ID, guard) then
            return true
        end
    end

    return false
end

local function sendGuards(diff)
    local data <const> = victimZone.data

    data.alerted = true
    data.fighting = data.fighting or diff.fighting == true
    data.target = CPlayer().ServerID

    applyGuards()

    event:EmitServer("guards", diff)
end

local STANDOFF_DELAY <const> = { 3500, 6000 }
local CHATTER_REPLY_DELAY <const> = 2500

local function standoff(victim)
    local now <const> = GetGameTimer()

    if now >= shootFirstAt then
        sendGuards({ fighting = true })
        return
    end

    if now < nextChatterAt then
        return
    end

    nextChatterAt = now + math.random(STANDOFF_DELAY[1], STANDOFF_DELAY[2])

    local shouters <const> = {}

    forEachGuard(function(guard)
        shouters[#shouters + 1] = guard
    end)

    if #shouters > 0 then
        speak(shouters[math.random(#shouters)], "guard", "GENERIC_INSULT_HIGH")
    end

    SEED.SetTimeout(CHATTER_REPLY_DELAY, function()
        if victimZone and victimZone.data.alerted and not victimZone.data.fighting and DoesEntityExist(victim) then
            speak(victim, victimVoice(victim), "GENERIC_FRIGHTENED_HIGH")
        end
    end)
end

local function countDownedGuards()
    local downed <const> = victimZone.data.downed

    for index, guard in pairs(guards) do
        if not downed[index] and DoesEntityExist(guard) and IsPedDeadOrDying(guard, true) then
            downed[index] = true
            applyGuards()

            event:EmitServer("guards", { downed = index })
        end
    end
end

local CHATTER_DISTANCE <const> = 30.0
local CHATTER_DELAY <const> = { 6000, 11000 }

local function chatter(victim)
    local now <const> = GetGameTimer()

    if now < nextChatterAt or #(CPlayer().Coords - GetEntityCoords(victim)) > CHATTER_DISTANCE then
        return
    end

    nextChatterAt = now + math.random(CHATTER_DELAY[1], CHATTER_DELAY[2])

    local speakers <const> = { { ped = victim, voice = victimVoice(victim) } }
    forEachGuard(function(guard)
        speakers[#speakers + 1] = { ped = guard, voice = "guard" }
    end)

    local speaker <const> = table.remove(speakers, math.random(#speakers))
    speak(speaker.ped, speaker.voice, "CHAT_STATE")

    if #speakers == 0 then
        return
    end

    local listener <const> = speakers[math.random(#speakers)]
    SEED.SetTimeout(CHATTER_REPLY_DELAY, function()
        if victimZone and not victimZone.data.alerted and DoesEntityExist(listener.ped) then
            speak(listener.ped, listener.voice, "CHAT_RESP")
        end
    end)
end

local function runOverlay(state)
    m:Thread(function()
        while not state.closing do
            DisableAllControlActions(0)
            SetUseHiDof()

            if state.aimTarget and DoesEntityExist(state.aimTarget) then
                local aimAt <const> = GetPedBoneCoords(state.aimTarget, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0) - GetGameplayCamCoord()

                SetGameplayCamRelativeHeading(GetHeadingFromVector_2d(aimAt.x, aimAt.y) - CPlayer().Heading)
                SetGameplayCamRelativePitch(math.deg(math.atan(aimAt.z, #aimAt.xy)), 1.0)
            end

            if state.markedPed and DoesEntityExist(state.markedPed) then
                local head <const> = GetPedBoneCoords(state.markedPed, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
                DrawMarker(rageE.MarkerType.ARROW, head.x, head.y, head.z + 0.55, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.35, 0.35, 0.35, 224, 50, 50, 220, true, true, rageE.EulerRotOrder.YXZ, false, nil, nil, false)
            end

            Wait(0)
        end
    end)
end

local CAMS_EASE_OUT <const> = 900

local function finish(state)
    state.closing = true
    ui.SendHud({ action = "hud_setCinematic" })

    FreezeEntityPosition(CPlayer().Ped, false)

    stopSound(state)

    SetTimeScale(1.0)
    ClearTimecycleModifier()
    NewLoadSceneStop()
    ClearFocus()

    if state.rendering then
        RenderScriptCams(false, true, CAMS_EASE_OUT, true, true)
    end

    SEED.SetTimeout(CAMS_EASE_OUT, function()
        releaseCams(state)
    end)

    for _, entity in ipairs(state.entities) do
        DeleteEntity(entity)
    end

    if IsScreenFadedOut() or IsScreenFadingOut() then
        DoScreenFadeIn(500)

        while IsScreenFadedOut() do
            Wait(0)
        end
    end

    ui.SetHudHiddenBy("illegal-events-threats", false)
    m.HideEventsUI(false)

    if scene == state then
        scene = nil
    end
end

local function playScene(direct, ped, ...)
    if scene then
        return true
    end

    local state <const> = { cams = {}, entities = {} }
    scene = state

    m.SetMissionText(nil)
    m.HideEventsUI(true)
    ui.SetHudHiddenBy("illegal-events-threats", true)

    runOverlay(state)

    local ok <const>, err <const> = pcall(direct, state, ped, ...)
    if not ok then
        IO.Error(err)
    end

    finish(state)

    return m.currentAutoEventFactory == event
end

local function intimidation(state, victim)
    local ped <const> = CPlayer().Ped

    ClearPedTasksImmediately(victim)
    TaskLookAtEntity(victim, ped, -1, rageE.LookAtFlags.WHILE_NOT_IN_FOV, rageE.LookAtPriority.HIGH)
    TaskAimGunAtEntity(ped, victim, -1, false)

    state.aimTarget = victim
    syncHud(state)

    local up <const> = vector3(0.0, 0.0, 1.0)
    local from <const> = GetEntityCoords(ped)
    local to <const> = GetEntityCoords(victim)
    local distance <const> = #(to.xy - from.xy)
    local axis <const> = vector3(to.x - from.x, to.y - from.y, 0.0) / math.max(distance, 0.001)
    local side <const> = vector3(axis.y, -axis.x, 0.0)

    switchCamera(state, {
        from = from - axis * 0.5 + side * 0.3 + up * 0.7,
        endFrom = from - axis * 0.35 + side * 0.28 + up * 0.68,
        to = GetPedBoneCoords(victim, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0),
        fov = distance > 6.0 and 26.0 or 34.0,
        shake = 0.3,
        ped = victim
    }, 3000)

    if not waitUnlessCancelled(state, 900) then
        return
    end

    say(state, ped, nil, storyLine("player_1"), "player", { "PROVOKE_GENERIC", "GENERIC_INSULT_HIGH" })

    if not waitSpeechUnlessCancelled(state, 2100) then
        return
    end

    PlaySoundFrontend(-1, "Hit_In", "PLAYER_SWITCH_CUSTOM_SOUNDSET", true)
    AnimpostfxPlay("CamPushInNeutral", 0, false)
    playAnim(victim, "missminuteman_1ig_2", "handsup_base", rageE.AnimationFlags.LOOPING | rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY)

    local front <const> = math.min(1.0, distance * 0.5)

    switchCamera(state, {
        from = to - axis * front + side * 0.2 + up * 0.7,
        endFrom = to - axis * (front * 0.8) + side * 0.18 + up * 0.68,
        to = GetPedBoneCoords(victim, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0),
        fov = 38.0,
        endFov = 34.0,
        shake = 0.35,
        ped = victim
    }, 3800)

    local victimLabel <const> = { name = i18nU("victim"), tone = "info" }

    say(state, victim, victimLabel, storyLine("victim_1"), "victim", { "GENERIC_SHOCKED_HIGH", "GENERIC_FRIGHTENED_MED", "GUN_BEG" })

    if not waitSpeechUnlessCancelled(state, 3800) then
        return
    end

    playAnim(victim, "missheist_jewel", "manageress_kneel_loop", rageE.AnimationFlags.LOOPING)

    local middle <const> = (from + to) / 2

    switchCamera(state, {
        from = from - axis * 0.3 + up * 1.6,
        endFrom = from - axis * 0.2 + up * 1.4,
        to = middle + up * 0.3,
        fov = 42.0,
        shake = 0.3
    }, 3600)

    say(state, victim, victimLabel, storyLine("victim_2"), "victim", { "GENERIC_SHOCKED_MED", "APOLOGY_NO_TROUBLE" })

    if not waitSpeechUnlessCancelled(state, 3600) then
        return
    end

    local low <const> = math.min(1.0, distance * 0.6)

    switchCamera(state, {
        from = from + axis * low - side * 0.6 + up * 0.6,
        endFrom = from + axis * (low * 0.85) - side * 0.5 + up * 0.62,
        to = from + up * 0.65,
        fov = 36.0,
        endFov = 32.0,
        shake = 0.25,
        ped = ped
    }, 3600)

    say(state, ped, nil, storyLine("player_2"), "player", { "CHALLENGE_THREATEN", "GENERIC_INSULT_MED" })

    if not waitSpeechUnlessCancelled(state, 3600) then
        return
    end

    state.line = nil
    state.aimTarget = nil

    syncHud(state)

    victimPed = nil

    ClearPedTasks(ped)
    FreezeEntityPosition(victim, false)
    SetPedKeepTask(victim, true)
    TaskSmartFleePed(victim, ped, 150.0, -1, false, false)

    speak(victim, victimVoice(victim), "GENERIC_FRIGHTENED_HIGH")
    event:EmitServer("scaredOff")

    switchCamera(state, {
        from = from - axis * 0.3 - side * 0.3 + up * 1.4,
        endFrom = from - axis * 0.4 - side * 0.25 + up * 1.7,
        to = to + axis * 6.0,
        fov = 50.0,
        ped = victim
    }, 3000)

    waitUnlessCancelled(state, 2700)

    SetPedAsNoLongerNeeded(victim)
end

local function comeBack(intimidated)
    if not intimidated then
        return
    end

    m.ClearMissionBlip(1)

    if victimPed and not playScene(intimidation, victimPed) then
        return
    end

    m.SetMissionText(i18n("illegal_events_threats_return_criminal"), false, STEPS, 3)
    m.SetObjectiveBlip(event:GetCurrentEventData().criminal.position.xyz, 280, 1, i18nU("criminal"), true)
end

local function isAimingAt(target)
    local player <const> = CPlayer()

    return IsPedArmed(player.Ped, rageE.WeaponCheckFlags.INCLUDE_GUN) and #(player.Coords - GetEntityCoords(target)) <= AIM_DISTANCE and IsPlayerFreeAimingAtEntity(player.ID, target)
end

local AIM_HOLD <const> = 400

local function watchVictim()
    huntingVictim = true

    if victimZone then
        applyGuards()
    end

    m:Thread(function()
        local aimedSince = nil

        while huntingVictim and m.currentAutoEventFactory == event do
            local victim <const> = victimPed
            local active <const> = victim and DoesEntityExist(victim) and not scene

            if active then
                countDownedGuards()
            end

            if active and not areGuardsDown() then
                local data <const> = victimZone.data

                if not data.fighting and isAttacking(victim) then
                    sendGuards({ fighting = true })
                elseif not data.alerted and isProvoking(victim) then
                    sendGuards({ alerted = true })
                elseif data.alerted and not data.fighting then
                    standoff(victim)
                elseif not data.alerted then
                    chatter(victim)
                end

                aimedSince = nil
            elseif active and isShootingNear(victim) then
                huntingVictim = false

                event:EmitServerCb("intimidate", comeBack)
            elseif active and isAimingAt(victim) then
                local now <const> = GetGameTimer()

                aimedSince = aimedSince or now

                if now - aimedSince >= AIM_HOLD then
                    huntingVictim = false

                    event:EmitServerCb("intimidate", comeBack)
                end
            else
                aimedSince = nil
            end

            Wait(victim and 0 or 500)
        end
    end)
end

local bossZone, bossPed, talkTarget = nil, nil, nil

local function replyToTalk(step)
    local data <const> = event:GetCurrentEventData()

    if step == 1 then
        m.ClearMissionBlip(1)

        if bossPed and not playScene(briefing, bossPed, data.victim) then
            return
        end

        if bossPed then
            playAnim(bossPed, bossZone.data.idle[1], bossZone.data.idle[2], rageE.AnimationFlags.LOOPING)
        end

        m.SetMissionText(i18n("illegal_events_threats_see_victim"), false, STEPS, 2)
        m.SetObjectiveBlip(data.victim.position.xyz, 280, 26, i18n("victim"), true)

        watchVictim()
    elseif step == 2 then
        if bossPed and DoesEntityExist(bossPed) then
            speak(bossPed, "boss", "GENERIC_CURSE_MED")
        end
    elseif step == 3 then
        m.ClearMissionBlip(1)

        if bossPed and not playScene(payout, bossPed) then
            return
        end

        AnimpostfxPlay("SuccessNeutral", 0, false)
        PlaySoundFrontend(-1, "Mission_Pass_Notify", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", true)
        ui.ShowSplash(("~g~%s"):format(i18n("illegal_events_threats_passed")), ("##+%s##"):format(SEED.LocalizeCurrency(data.reward, "cash", true)), 6000)
        event:EmitServer("paidOut")
    end
end

local TALK_DISTANCE <const> = 2.5

local function addTalkPrompt()
    if talkTarget or not bossPed then
        return
    end

    talkTarget = target.Entity(bossPed, { distance = TALK_DISTANCE, mode = "prompt", title = i18n("illegal_events_threats_talk") })
    talkTarget:AddOptions({
        {
            label = i18n("interact"),
            icon = "user",
            showWhen = function()
                return m.currentAutoEventFactory == event and not scene
            end,
            onSelect = function()
                event:EmitServerCb("talk", replyToTalk)
            end
        }
    }, { icon = "hand" })
end

local function spawnBoss(zone)
    local data <const> = zone.data
    if data.leaving then
        return
    end

    local ped <const> = spawnPed(data.model, data.position)

    if bossZone ~= zone then
        DeleteEntity(ped)
        return
    end

    bossPed = ped

    SetAmbientVoiceName(ped, LINE_VOICES.boss)
    SetPedCanBeTargetted(ped, false)

    playAnim(ped, data.idle[1], data.idle[2], rageE.AnimationFlags.LOOPING)

    addTalkPrompt()
end

local function removeTalkPrompt()
    if talkTarget then
        talkTarget:Destroy()
        talkTarget = nil
    end
end

local function clearBoss()
    removeTalkPrompt()
    DeleteEntity(bossPed)

    bossPed = nil
end

local function clearVictim()
    DeleteEntity(victimPed)

    for _, guard in pairs(guards) do
        DeleteEntity(guard)
    end

    setHostile(false)
    victimPed, guards, appliedAlert, downAnnounced = nil, {}, nil, false
end

local function onZone(zone, kind)
    zone:on("subscribed", function()
        m:Thread(function()
            if kind == "boss" then
                bossZone = zone

                clearBoss()
                spawnBoss(zone)
            else
                victimZone = zone

                clearVictim()
                spawnVictim(zone)
            end
        end)
    end)

    local function unload()
        if kind == "boss" and bossZone == zone then
            bossZone = nil

            clearBoss()
        elseif kind == "victim" and victimZone == zone then
            victimZone = nil

            clearVictim()
        end
    end

    zone:on("unsubscribed", unload)
    zone:on("destroyed", unload)
end

netEventMod:On("netEventReplicatedCreated", function(zone)
    local kind <const> = zone.id:match("^illegal_events_threats:%d+:(%a+)$")

    if kind then
        onZone(zone, kind)
    end
end)

local function releaseToGame(ped, task)
    if not ped or not DoesEntityExist(ped) then
        return
    end

    FreezeEntityPosition(ped, false)

    if task then
        task(ped)
        SetPedKeepTask(ped, true)
    end

    SetPedAsNoLongerNeeded(ped)
end

local function updateBoss()
    if bossZone.data.leaving then
        removeTalkPrompt()

        releaseToGame(bossPed)

        bossPed = nil
    end
end

local function updateVictim()
    local data <const> = victimZone.data

    if data.leaving then
        releaseToGame(victimPed)

        for _, guard in pairs(guards) do
            releaseToGame(guard)
        end

        setHostile(false)

        victimPed, guards = nil, {}

        return
    end

    if data.scaredBy and victimPed then
        local player <const> = GetPlayerFromServerId(data.scaredBy)
        local from <const> = player ~= -1 and GetPlayerPed(player) or CPlayer().Ped

        releaseToGame(victimPed, function(ped)
            TaskSmartFleePed(ped, from, 150.0, -1, false, false)
        end)

        victimPed = nil
    end

    applyGuards()
end

netEventMod:OnNet("illegalEventsThreatsState", function(zoneId, data)
    local zone <const> = netEventMod.NetEvent.List[zoneId]
    if not zone then
        return
    end

    zone.data = data

    if zone == bossZone then
        updateBoss()
    elseif zone == victimZone then
        updateVictim()
    end
end)

event:on("stopped", function()
    huntingVictim = false

    if scene then
        scene.cancelled = true
    end
end)
