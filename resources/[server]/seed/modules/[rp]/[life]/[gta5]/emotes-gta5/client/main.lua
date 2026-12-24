--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

local inventoryMod = Modules.Get("inventory")

local items = Modules.Get('items')

local ui = Modules.Get('ui')

local WRITING_EMOTE <const> = 'notepad'

local currentAnimation = nil
local currentSmoking = nil

local playerProps, playerPtfxs = {}, {}
local activeExhales, exhaleIds, exhaleAssetUsers = {}, IID.NewFactory(), 0
local currentPtfx = nil

local emotePedOverride = nil
local emotePedPlayHandler = nil

local MIN_DELAY_EMOTE_AFTER_SHOOT <const> = 10000

local EXHALE_MAX_DISTANCE <const> = 40.0
local EXHALE_ATTACK <const> = 0.2
local EXHALE_RELEASE <const> = 0.45
local EXHALE_MIN_SCALE <const> = 0.35
local EXHALE_STEP <const> = 50
local EXHALE_ASSET_LINGER <const> = 3000
local EXHALE_WITH_NOSE <const> = 2
local FIRST_PERSON_VIEW_MODE <const> = 4
local WHEEL_HOLD_DELAY <const> = 200

local EMOTE_TYPE_CFG_KEYS <const> = {
    dances = 'Dances',
    poses = 'Poses',
    emotes = 'Emotes',
    propEmotes = 'PropEmotes',
    expressions = 'Expressions'
}

local PED_PROP_OPTIONS <const> = {
    { model = 'propModel', bone = 'propBone', placement = 'propPlacement' },
    { model = 'secondPropModel', bone = 'secondPropBone', placement = 'secondPropPlacement' }
}

local resolvedEmotes = {}

function m.GetEmote(emoteName)
    if type(emoteName) ~= 'string' then
        return nil, nil
    end

    local cached = resolvedEmotes[emoteName]
    if cached ~= nil then
        if cached == false then
            return nil, nil
        end

        return cached[1], cached[2]
    end

    local hadLazyConfigs = m.HasAnyLazyEmoteConfigLoaded and m.HasAnyLazyEmoteConfigLoaded() or false
    local emote, emoteType = nil, nil

    emote = CFG.Emotes[emoteName]
    if emote then
        emoteType = 'emotes'
    else
        emote = CFG.PropEmotes[emoteName]
        if emote then
            emoteType = 'propEmotes'
        else
            emote = CFG.SharedEmotes[emoteName]
            if emote then
                emoteType = 'sharedemotes'
            else
                emote = CFG.Dances[emoteName]
                if emote then
                    emoteType = 'dances'
                else
                    emote = CFG.Poses[emoteName]
                    if emote then
                        emoteType = 'poses'
                    else
                        emote = CFG.SmokingEmotes and CFG.SmokingEmotes[emoteName]
                        if emote then
                            emoteType = 'smoking'
                        end
                    end
                end
            end
        end
    end

    resolvedEmotes[emoteName] = emote and { emote, emoteType } or false

    if not m.isMenuOpen and not hadLazyConfigs and m.ReleaseLazyEmoteConfigs then
        m.ReleaseLazyEmoteConfigs()
    end

    return emote, emoteType
end

local function noAnimNotification()
    GAME.Notification(i18n("emotes_target_no_anim"))
end

local function getEmotePed()
    if emotePedOverride then
        return emotePedOverride
    end

    return CPlayer().Ped
end

local function blockDoorArm(ped)
    SetPedResetFlag(ped, rageE.PedResetFlags.OnlyAllowLeftArmDoorIk, true)
    SetPedResetFlag(ped, rageE.PedResetFlags.OnlyAllowRightArmDoorIk, true)
end

function m.CopyTargetEmote(playerServerId)
    local emoteId = m.GetPlayerCurrentEmoteId(playerServerId)
    if not emoteId then
        noAnimNotification()
        return
    end

    local emote = m.GetEmote(emoteId)
    if not emote then
        noAnimNotification()
        return
    end

    local emoteAnimDict = emote[1]
    local emoteAnimName = emote[2]
    local emoteCurrentTime = m.GetPlayerCurrentEmoteTime(playerServerId, emoteAnimDict, emoteAnimName)
    if emoteCurrentTime == -1 then
        noAnimNotification()
        return
    end

    m.PlayEmote(getEmotePed(), emote, emoteId, emoteCurrentTime, true)
end

function m.GetPlayerCurrentEmoteId(targetPlayerServerId)
    local p = promise.new()
    local targetPlayerId = GetPlayerFromServerId(targetPlayerServerId)
    local targetPlayerPed = GetPlayerPed(targetPlayerId)

    m:TriggerServerCallback('getTargetPlayerCurrentEmote', function(emoteId)
        if not emoteId then
            p:resolve(nil)
        end

        local emoteCfg = m.GetEmote(emoteId)
        local animDict, animName = emoteCfg[1], emoteCfg[2]
        local isPlayingAnim = IsEntityPlayingAnim(targetPlayerPed, animDict, animName, 3)

        p:resolve(isPlayingAnim and emoteId or nil)
    end, targetPlayerServerId)

    return Citizen.Await(p)
end

function m.GetPlayerCurrentEmoteTime(targetPlayerServerId, emoteAnimDict, emoteAnimName)
    local targetPlayerId = GetPlayerFromServerId(targetPlayerServerId)
    local targetPlayerPed = GetPlayerPed(targetPlayerId)
    local animCurrentTime = GetEntityAnimCurrentTime(targetPlayerPed, emoteAnimDict, emoteAnimName)

    return animCurrentTime or -1
end

function m.GetCurrentAnimation()
    return currentAnimation
end

function m.GetSharedEmote(emoteName)
    return CFG.SharedEmotes[emoteName]
end

function m.IsSharedEmote(emoteName)
    return CFG.SharedEmotes[emoteName] ~= nil
end

function m.GetEmoteAnimFlags(emoteOptions)
    local pedInVehicle = IsPedInAnyVehicle(getEmotePed(), false)

    if pedInVehicle then
        if emoteOptions and emoteOptions.vehicleFullBody then
            return rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.SECONDARY
        end

        return rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
    end

    if emoteOptions then
        if emoteOptions.moving then
            return rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
        elseif emoteOptions.loop then
            return rageE.AF.LOOPING
        elseif emoteOptions.stuck then
            return rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
        end
    end

    return 0
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `propEmotes` then
        return
    end
    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    playerProps[#playerProps + 1] = netAttachedEntity
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= `propEmotes` then
        return
    end
    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    local playerPropsLen = #playerProps
    for i = 1, playerPropsLen do
        if playerProps[i].id == netAttachedEntity.id then
            playerPropsLen = playerPropsLen - 1
            table.remove(playerProps, i)
            break
        end
    end
end)

function m.DestroyAllProps()
    m:EmitServer('destroyAllProps')
    table.wipe(playerProps)
end

local function emoteChatMessage(message)
    TriggerEvent("chatMessage", "^5" .. i18n("help") .. " ^0", { 0, 0, 0 }, message)
end

local function ptfxStart()
    local ptfxAt = currentPtfx.noProp and getEmotePed() or playerProps[1]?.handle

    UseParticleFxAsset(currentPtfx.asset)

    local offset = currentPtfx.offset
    local rot = currentPtfx.rotation
    local ptfx = StartParticleFxLoopedOnEntityBone(currentPtfx.name, ptfxAt, offset.x, offset.y, offset.z, rot.x, rot.y, rot.z, GetEntityBoneIndexByName(currentPtfx.name, "VFX"), 1.0, false, false, false)
    SetParticleFxLoopedColour(ptfx, 1.0, 1.0, 1.0, false)

    playerPtfxs[#playerPtfxs + 1] = ptfx
end

local function ptfxStop()
    if #playerPtfxs > 0 then
        for i = #playerPtfxs, 1, -1 do
            StopParticleFxLooped(playerPtfxs[i], false)
            table.remove(playerPtfxs, i)
        end
    end
end

local wakeEmoteWatch = SEED.WakeThread(function()
    while currentAnimation or currentPtfx do
        if currentAnimation and (CPlayer().Shooting or GAME.IsPressingAimControl()) then
            m.CancelEmote()
        end

        if currentAnimation and m.VehicleBlacklist[currentAnimation.id] and CPlayer().InVehicle then
            m.CancelEmote()
        end

        local emotePed = getEmotePed()

        if currentAnimation and IsEntityPlayingAnim(emotePed, currentAnimation.dict, currentAnimation.anim, 3) then
            blockDoorArm(emotePed)
        end

        if currentPtfx then
            if not currentPtfx.notif then
                GAME.Notification(i18n("emotes_ptfx_" .. currentPtfx.info))
                currentPtfx.notif = true
            end
        end

        Wait(0)
    end
end)

local isPtfxPlaying = false

GAME.GetControl('context_secondary'):on('released', function()
    if not currentPtfx or isPtfxPlaying then
        return
    end

    isPtfxPlaying = true
    ptfxStart()
    Wait(currentPtfx.wait)
    ptfxStop()
    isPtfxPlaying = false
end)

local function clearCurrentAnimation()
    currentAnimation = nil

    m:Emit("currentAnimationChanged")
end

function m.CancelEmote()
    m.EndPlacedEmote()

    local emotePed = getEmotePed()

    if currentAnimation?.dict == 'MaleScenario' or currentAnimation?.dict == 'Scenario' then
        ClearPedTasksImmediately(emotePed)
        clearCurrentAnimation()
    end

    if currentPtfx then
        ptfxStop()
        currentPtfx = nil
    end

    if currentAnimation then
        DetachEntity(emotePed, true, false)
        m.CancelSharedEmote()
        ClearPedTasks(emotePed)
        m.DestroyAllProps()
        clearCurrentAnimation()
        m:EmitServer('syncEmote')
    end
end

inventoryMod:On("overloadUpdated", function(level)
    if level > 0 then
        m.CancelEmote()
    end
end)

function m.PlayEmoteOnPed(ped, emoteName, emoteType)
    local cfgKey <const> = EMOTE_TYPE_CFG_KEYS[emoteType]
    local emote <const> = cfgKey and CFG[cfgKey][emoteName]
    if not emote then
        return
    end

    m.PlayEmote(ped, emote, emoteName)
end

function m.SetExpressionOnPed(ped, expressionId)
    local expression <const> = CFG.Expressions[expressionId]
    if not expression then
        return false
    end

    SetFacialIdleAnimOverride(ped, expression[2], 0)

    return true
end

local selfiePoses = nil

function m.GetSelfiePoses()
    if not selfiePoses then
        local hadLazyConfigs = m.HasAnyLazyEmoteConfigLoaded and m.HasAnyLazyEmoteConfigLoaded() or false
        selfiePoses = {}

        for _, emote in pairs(CFG.Emotes) do
            if emote.options?.selfiePose then
                selfiePoses[#selfiePoses + 1] = { name = emote[3]:match('^%s*(.-)%s*$'), dict = emote[1], anim = emote[2] }
            end
        end

        table.sort(selfiePoses, function(a, b)
            return a.name:lower() < b.name:lower()
        end)

        if not m.isMenuOpen and not hadLazyConfigs and m.ReleaseLazyEmoteConfigs then
            m.ReleaseLazyEmoteConfigs()
        end
    end

    return selfiePoses
end

local LATIN1_BASES <const> = 'aaaaaaaceeeeiiiidnooooo*ouuuuyts' .. 'aaaaaaaceeeeiiiidnooooo/ouuuuyty'

local function nameSortKey(name)
    local folded <const> = name:gsub('\xC3([\x80-\xBF])', function(byte)
        local index <const> = byte:byte() - 0x7F
        return LATIN1_BASES:sub(index, index)
    end):gsub('\xC5[\x92\x93]', 'oe')

    return folded:lower()
end

local sortedExpressions = nil

function m.GetSortedExpressions()
    if not sortedExpressions then
        local keys <const> = {}
        sortedExpressions = {}

        for name in pairs(CFG.Expressions) do
            sortedExpressions[#sortedExpressions + 1] = name
            keys[name] = nameSortKey(name)
        end

        table.sort(sortedExpressions, function(a, b)
            return keys[a] < keys[b] or (keys[a] == keys[b] and a < b)
        end)
    end

    return sortedExpressions
end

function m.RestoreExpression()
    local saved <const> = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('facial_idle_anim'))
    local ped <const> = CPlayer().Ped

    if saved then
        SetFacialIdleAnimOverride(ped, saved, 0)
    else
        ClearFacialIdleAnimOverride(ped)
    end
end

local function attachPropToPed(ped, model, boneTag, placement)
    local offset <const>, rotation <const> = m.GetPropPlacement(placement)
    local prop <const> = GAME.SpawnObject(model, GetEntityCoords(ped), false, false, true, true)

    if not DoesEntityExist(ped) then
        GAME.DeleteEntity(prop)
        return nil
    end

    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, boneTag), offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, false, false, false, false, rageE.EulerRotOrder.XZY, true)

    return prop
end

function m.LoopEmoteOnPed(ped, emoteId, isStillValidFn)
    local emote <const> = m.GetEmote(emoteId)
    if not emote then
        return nil
    end

    local props <const> = {}
    local function stop()
        for i = 1, #props do
            GAME.DeleteEntity(props[i])
        end

        table.wipe(props)
    end

    local dict <const>, anim <const> = emote[1], emote[2]
    if dict == 'Scenario' or dict == 'MaleScenario' or dict == 'ScenarioObject' then
        if not DoesEntityExist(ped) or (isStillValidFn and not isStillValidFn()) then
            return nil
        end
        ClearPedTasks(ped)
        TaskStartScenarioInPlace(ped, anim, 0, true)
        return stop
    end

    local freeAnimDict <const> = GAME.RequestAnimDict(dict)
    if not DoesEntityExist(ped) or (isStillValidFn and not isStillValidFn()) then
        freeAnimDict()
        return nil
    end
    TaskPlayAnim(ped, dict, anim, 2.0, 2.0, -1, rageE.AF.LOOPING, 0.0, false, false, false)
    freeAnimDict()

    local options <const> = emote.options or {}
    for i = 1, #PED_PROP_OPTIONS do
        local keys <const> = PED_PROP_OPTIONS[i]

        if options[keys.model] then
            if not DoesEntityExist(ped) or (isStillValidFn and not isStillValidFn()) then
                stop()
                return nil
            end
            local prop = attachPropToPed(ped, options[keys.model], options[keys.bone], options[keys.placement])
            if prop then
                props[#props + 1] = prop
            end
            if not DoesEntityExist(ped) or (isStillValidFn and not isStillValidFn()) then
                stop()
                return nil
            end
        end
    end

    return stop
end

function m.StartEmoteFromMenu(emoteName, emoteType)
    if emotePedPlayHandler then
        emotePedPlayHandler(emoteName, emoteType)
        return
    end

    m.PlayEmoteOnPed(getEmotePed(), emoteName, emoteType)
end

local function getPtfxPlacement(placement)
    local idx = 1
    local offset, rotation, scale = nil, nil, nil

    if type(placement[idx]) == 'vector3' then
        offset = placement[idx]
        idx = idx + 1
    else
        offset = vec3(placement[idx] or 0.0, placement[idx + 1] or 0.0, placement[idx + 2] or 0.0)
        idx = idx + 3
    end

    if type(placement[idx]) == 'vector3' then
        rotation = placement[idx]
        idx = idx + 1
    else
        rotation = vec3(placement[idx] or 0.0, placement[idx + 1] or 0.0, placement[idx + 2] or 0.0)
        idx = idx + 3
    end

    scale = placement[idx] or 1.0

    return offset, rotation, scale
end

function m.StopEmoteExpression()
    ClearFacialIdleAnimOverride(getEmotePed())
    DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('facial_idle_anim'))
end

function m.IsEmoteBlocked(emote)
    if emote.options?.scripted then
        return false
    end

    local weaponsMod = Modules.Get('weapons')

    return CPlayer.GetFlag(E.PlayerFlags.BlockAnimations)
        or inventoryMod.IsOverloaded()
        or (weaponsMod ~= nil and weaponsMod.GetTimeSinceLastShoot() < MIN_DELAY_EMOTE_AFTER_SHOOT)
end

local function setCurrentAnimation(dict, anim, emoteId)
    currentAnimation = {
        anim = anim,
        dict = dict,
        id = emoteId
    }

    wakeEmoteWatch()
    m:Emit("currentAnimationChanged")
end

function m.PlayEmote(ped, emote, emoteId, currentTime, isCopy)
    if not ped then
        return
    end
    if not emote.allowDead and IsEntityDead(ped) or IsPedRagdoll(ped) then
        return
    end

    local isPlayer = ped == getEmotePed()
    if isPlayer and (CPlayer().Shooting or GAME.IsPressingAimControl()) then
        return
    end

    local animOptions = emote.options
    local chosenDict, chosenAnimation = table.unpack(emote)

    if chosenDict == "Expression" then
        if isPlayer then
            SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('facial_idle_anim'), chosenAnimation)
        end

        SetFacialIdleAnimOverride(ped, chosenAnimation, 0)
        return
    end

    if isPlayer and m.IsEmoteBlocked(emote) then
        GAME.Notification(i18n("emotes_blocked"))
        return
    end

    if isPlayer and emoteId then
        m.SetEmotePreset(emoteId)
    end

    local sitprops = Modules.Get('sitprops')

    if isPlayer and animOptions?.preset == 'sit' and sitprops and sitprops.RefreshSeat(emote) then
        return
    end

    local pedInVehicle = IsPedInAnyVehicle(ped, false)
    if pedInVehicle and m.VehicleBlacklist[emoteId] then
        GAME.Notification(i18n("emotes_blocked_vehicle"))
        return
    end

    local animDuration = -1
    local attachWait = 0

    if animOptions then
        if animOptions.duration then
            animDuration = animOptions.duration
            attachWait = animDuration >= 0 and animDuration or 0
        else
            animOptions.duration = -1
        end
    end

    if chosenDict == "MaleScenario" or chosenDict == "Scenario" or chosenDict == "ScenarioObject" then
        animDuration = animDuration ~= -1 and animDuration or 0

        if chosenDict == "MaleScenario" then
            if pedInVehicle then
                return
            end

            if not isPlayer then
                return
            end

            if CPlayer.IsPedMale() then
                ClearPedTasks(ped)
                TaskStartScenarioInPlace(ped, chosenAnimation, animDuration, true)

                setCurrentAnimation(chosenDict, chosenAnimation, emoteId)
            else
                emoteChatMessage(i18n("emotes_male_only"))
            end

            return
        elseif chosenDict == "ScenarioObject" then
            if pedInVehicle then
                return
            end

            local behindPlayer = GetOffsetFromEntityInWorldCoords(ped, 0.0, -0.5, -0.5)
            ClearPedTasks(ped)
            TaskStartScenarioAtPosition(ped, chosenAnimation, behindPlayer.x, behindPlayer.y, behindPlayer.z, GetEntityHeading(ped), animDuration, 1, false)

            if not isPlayer then
                return
            end

            setCurrentAnimation(chosenDict, chosenAnimation, emoteId)

            return
        elseif chosenDict == "Scenario" then
            if pedInVehicle then
                return
            end

            ClearPedTasks(ped)
            TaskStartScenarioInPlace(ped, chosenAnimation, animDuration, true)

            if not isPlayer then
                return
            end

            setCurrentAnimation(chosenDict, chosenAnimation, emoteId)

            return
        end
    end

    if animOptions and animOptions.startDelay then
        Wait(animOptions.startDelay)
    end

    local animFlags = m.GetEmoteAnimFlags(animOptions)

    if animOptions then
        if isPlayer then
            if animOptions.ptfxAsset then
                local offset, rotation, scale = getPtfxPlacement(animOptions.ptfxPlacement)

                currentPtfx = {
                    asset = animOptions.ptfxAsset,
                    name = animOptions.ptfxName,
                    offset = offset,
                    rotation = rotation,
                    scale = scale,
                    info = animOptions.ptfxInfo,
                    wait = animOptions.ptfxWait,
                    noProp = not not animOptions.ptfxNoProp,
                    notif = false,
                }

                wakeEmoteWatch()

                local freePtfxAsset = GAME.RequestNamedPtfxAsset(currentPtfx.asset)
                UseParticleFxAsset(currentPtfx.asset)
            else
                currentPtfx = nil
            end
        end
    end

    local freeAnimDict = GAME.RequestAnimDict(chosenDict)

    blockDoorArm(ped)

    if not isCopy then
        TaskPlayAnim(ped, chosenDict, chosenAnimation, 2.0, 2.0, animDuration, animFlags, currentTime, false, false, false)
    else
        local coords = CPlayer().Coords
        local rot = GetEntityRotation(ped, 2)

        TaskPlayAnimAdvanced(ped, chosenDict, chosenAnimation, coords.x, coords.y, coords.z, rot.x, rot.y, rot.z, 2.0, 2.0, animDuration, animFlags, currentTime, 2, 0)
    end

    if isPlayer then
        if emoteId then
            m:EmitServer('syncEmote', emoteId)
        end

        if animOptions and animOptions?.duration and animDuration >= 0 then
            SetTimeout(animDuration, function()
                m:EmitServer('syncEmote')
            end)
        end
    end

    freeAnimDict()

    if not isPlayer then
        return
    end

    setCurrentAnimation(chosenDict, chosenAnimation, emoteId)

    if animOptions and animOptions.propModel then
        Wait(attachWait)
        m:EmitServer('spawnAnimProps', emoteId)
    else
        if #playerProps > 0 then
            m.DestroyAllProps()
        end
    end
end

local function isSmokingBlocked(ped)
    local player <const> = CPlayer()

    return player.Dead
        or player.Weapon ~= `weapon_unarmed`
        or IsPedInAnyVehicle(ped, true)
        or IsPedRagdoll(ped)
        or IsPedFalling(ped)
        or IsPedSwimming(ped)
        or IsPedSwimmingUnderWater(ped)
        or IsPedBeingStunned(ped, 0)
        or items.IsPlayerCuffed()
end

local function isSmokingBroken(ped, smokingId)
    return currentAnimation?.id ~= smokingId or isSmokingBlocked(ped)
end

local function getPuffPhase(smoking, elapsed)
    local raiseEnd <const> = smoking.raiseTime
    local holdEnd <const> = raiseEnd + smoking.holdTime

    if elapsed < raiseEnd then
        return Utils.Math.Lerp(smoking.restPhase, smoking.mouthPhase, Utils.Math.SmoothStep(elapsed / raiseEnd)), false
    end

    if elapsed < holdEnd then
        return smoking.mouthPhase, false
    end

    if elapsed < holdEnd + smoking.lowerTime then
        return Utils.Math.Lerp(smoking.mouthPhase, smoking.restPhase, Utils.Math.SmoothStep((elapsed - holdEnd) / smoking.lowerTime)), false
    end

    return smoking.restPhase, true
end

local function takeSmokingPuff()
    local state <const> = currentSmoking
    if not state or state.puffStartedAt or state.remaining <= 0 or CPlayer().Dead then
        return
    end

    state.puffStartedAt = GetGameTimer()
    state.remaining = state.remaining - state.smoking.puffCost
end

SEED.On('inventory:handTaken', function(by)
    if currentSmoking and by ~= m.SMOKING_HAND_TAKER then
        currentSmoking.stowed = true
    end
end)

local function dropSmokingProp(state)
    local ped <const> = CPlayer().Ped
    local held <const> = playerProps[1]?.handle
    local heldExists <const> = held ~= nil and DoesEntityExist(held)
    local coords <const> = heldExists and GetEntityCoords(held) or nil
    local rotation <const> = heldExists and GetEntityRotation(held, 2) or nil

    m.DestroyAllProps()

    if not heldExists then
        return
    end

    local butt <const> = GAME.SpawnObject(state.propModel, coords, false, true, true, true)
    local forward <const> = GetEntityForwardVector(ped)

    SetEntityRotation(butt, rotation.x, rotation.y, rotation.z, 2, true)
    SetEntityDynamic(butt, true)
    ActivatePhysics(butt)
    SetEntityVelocity(butt, forward.x * 1.5, forward.y * 1.5, 0.5)

    SetTimeout(8000, function()
        GAME.DeleteEntity(butt)
    end)
end

local function getExhaleEnvelope(progress)
    local rise <const> = Utils.Math.SmoothStep(math.min(1.0, progress / EXHALE_ATTACK))
    local fall <const> = Utils.Math.SmoothStep(math.min(1.0, (1.0 - progress) / EXHALE_RELEASE))

    return math.min(rise, fall)
end

local function startExhaleLayer(ped, effect, offset, exhale)
    local head <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
    local position <const> = GetOffsetFromEntityGivenWorldCoords(ped, head.x, head.y, head.z) + offset

    UseParticleFxAsset(CFG.SmokeExhale.asset)

    local handle <const> = StartParticleFxLoopedOnEntity(effect, ped, position.x, position.y, position.z, 0.0, 0.0, 0.0, exhale.scale, false, false, false)

    SetParticleFxLoopedColour(handle, exhale.color.x, exhale.color.y, exhale.color.z, false)
    SetParticleFxLoopedAlpha(handle, exhale.alpha)

    return handle
end

local function releaseExhaleAsset()
    exhaleAssetUsers = exhaleAssetUsers - 1

    if exhaleAssetUsers > 0 then
        return
    end

    SetTimeout(EXHALE_ASSET_LINGER, function()
        if exhaleAssetUsers == 0 then
            RemoveNamedPtfxAsset(CFG.SmokeExhale.asset)
        end
    end)
end

local function playExhale(ped, smokingId, variant)
    local emote <const> = CFG.SmokingEmotes[smokingId]
    local exhale <const> = emote and emote.smoking.exhale
    if not exhale or not DoesEntityExist(ped) then
        return
    end

    local cfg <const> = CFG.SmokeExhale
    local inVehicle <const> = IsPedInAnyVehicle(ped, false)
    local exhaleId <const> = exhaleIds:NextId()

    activeExhales[ped] = exhaleId
    exhaleAssetUsers = exhaleAssetUsers + 1
    GAME.RequestNamedPtfxAsset(cfg.asset)

    local layers <const> = {}

    for _ = 1, exhale.density do
        layers[#layers + 1] = { handle = startExhaleLayer(ped, inVehicle and cfg.mouthCar or cfg.mouth, cfg.mouthOffset, exhale), scale = exhale.scale, duration = exhale.duration }

        if variant == EXHALE_WITH_NOSE then
            layers[#layers + 1] = { handle = startExhaleLayer(ped, inVehicle and cfg.noseCar or cfg.nose, cfg.noseOffset, exhale), scale = exhale.scale, duration = exhale.noseDuration }
        end
    end

    local function stopLayer(layer)
        if layer.handle then
            StopParticleFxLooped(layer.handle, false)
            layer.handle = nil
        end
    end

    local startedAt <const> = GetGameTimer()

    while activeExhales[ped] == exhaleId and DoesEntityExist(ped) and not IsEntityDead(ped) do
        local elapsed <const> = GetGameTimer() - startedAt

        if elapsed >= exhale.duration then
            break
        end

        for i = 1, #layers do
            local layer <const> = layers[i]

            if layer.handle and elapsed >= layer.duration then
                stopLayer(layer)
            elseif layer.handle then
                SetParticleFxLoopedScale(layer.handle, layer.scale * Utils.Math.Lerp(EXHALE_MIN_SCALE, 1.0, getExhaleEnvelope(elapsed / layer.duration)))
            end
        end

        Wait(EXHALE_STEP)
    end

    for i = 1, #layers do
        stopLayer(layers[i])
    end

    if activeExhales[ped] == exhaleId then
        activeExhales[ped] = nil
    end

    releaseExhaleAsset()
end

local function exhaleSmoke(smokingId)
    local exhale <const> = CFG.SmokingEmotes[smokingId].smoking.exhale
    local variant <const> = math.random() < exhale.noseChance and EXHALE_WITH_NOSE or 1
    local ped <const> = CPlayer().Ped

    m:EmitServer('smokingExhale', variant)

    if GetFollowPedCamViewMode() == FIRST_PERSON_VIEW_MODE then
        return
    end

    m:Thread(function()
        playExhale(ped, smokingId, variant)
    end)
end

AddStateBagChangeHandler(m.SMOKE_EXHALE_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)
    local localPlayer <const> = CPlayer()

    if not value or serverId == 0 or serverId == localPlayer.ServerID then
        return
    end

    local player <const> = GetPlayerFromServerId(serverId)
    local ped <const> = player ~= -1 and GetPlayerPed(player) or 0

    if ped == 0 or #(GetEntityCoords(ped) - localPlayer.Coords) > EXHALE_MAX_DISTANCE then
        return
    end

    m:Thread(function()
        playExhale(ped, value.id, value.variant)
    end)
end)

local function throwSmokingAway(state, smokingId)
    local throw <const> = state.smoking.throw
    local ped <const> = CPlayer().Ped
    local dict <const> = throw.dict:format(IsPedMale(ped) and 'male' or 'female')
    local freeAnimDict <const> = GAME.RequestAnimDict(dict)

    TaskPlayAnim(ped, dict, throw.clip, 3.0, 4.0, throw.duration, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    freeAnimDict()

    local requestedAt <const> = GetGameTimer()
    while not IsEntityPlayingAnim(ped, dict, throw.clip, 3) and GetGameTimer() - requestedAt < 500 do
        Wait(0)
    end

    SetEntityAnimCurrentTime(ped, dict, throw.clip, throw.startPhase)

    local startedAt <const> = GetGameTimer()
    local released = false

    while currentSmoking == state and GetGameTimer() - startedAt < throw.duration and not isSmokingBroken(ped, smokingId) do
        if not released and GetGameTimer() - startedAt >= throw.releaseTime then
            released = true
            dropSmokingProp(state)
        end

        Wait(0)
    end
end

function m.StartSmoking(smokingId, remaining)
    local emote <const> = CFG.SmokingEmotes[smokingId]
    if not emote or isSmokingBlocked(CPlayer().Ped) then
        return false
    end

    m.PlayEmote(CPlayer().Ped, emote, smokingId)

    if currentAnimation?.id ~= smokingId then
        return false
    end

    local smoking <const> = emote.smoking
    local state <const> = { smoking = smoking, dict = emote[1], clip = emote[2], propModel = emote.options.propModel, remaining = remaining or smoking.lifetime, kept = remaining ~= nil }
    local hints <const> = ui.Hints.New()
    local sharedKeyControls <const> = GAME.GetAddonControlIdsSharingKey('context_secondary')
    local puffControl <const> = GAME.GetControl('context_secondary')

    currentSmoking = state

    hints:Set({
        { i18n('emotes_smoking_puff'), 'context_secondary' },
        { i18n(state.kept and smoking.keepHint or 'emotes_smoking_stop'), 'cancel_emote' }
    }):Show()

    m:Thread(function()
        local lastTickAt = GetGameTimer()
        local lastPlayingAt = lastTickAt
        local burntOut = false
        local interrupted = false
        local headCos <const>, headSin <const> = math.cos(math.rad(smoking.headTurn or 0.0)), math.sin(math.rad(smoking.headTurn or 0.0))

        while currentSmoking == state do
            if puffControl:JustPressed() then
                takeSmokingPuff()
            end

            local ped <const> = CPlayer().Ped
            local now <const> = GetGameTimer()

            state.remaining = state.remaining - (now - lastTickAt)
            lastTickAt = now

            if state.stowed or isSmokingBroken(ped, smokingId) then
                interrupted = not state.stowed and isSmokingBlocked(ped)
                break
            end

            if state.remaining <= 0 and not state.puffStartedAt then
                burntOut = true
                break
            end

            if IsEntityPlayingAnim(ped, state.dict, state.clip, 3) then
                lastPlayingAt = now

                local phase = smoking.restPhase

                if state.puffStartedAt then
                    local over
                    phase, over = getPuffPhase(smoking, now - state.puffStartedAt)

                    if over then
                        state.puffStartedAt = nil
                        exhaleSmoke(smokingId)
                    end
                end

                SetEntityAnimSpeed(ped, state.dict, state.clip, 0.0)
                SetEntityAnimCurrentTime(ped, state.dict, state.clip, phase)
            elseif now - lastPlayingAt > 1500 then
                break
            end

            SetPedMaxMoveBlendRatio(ped, 1.0)

            for i = 1, #sharedKeyControls do
                GAME.DisableAddonControlAction(sharedKeyControls[i])
            end

            if smoking.lockHead then
                local head <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
                local forward <const> = GetEntityForwardVector(ped)
                local target <const> = head + vec3(forward.x * headCos - forward.y * headSin, forward.y * headCos + forward.x * headSin, 0.0) * 2.0

                SetIkTarget(ped, 1, 0, 0, target.x, target.y, target.z, 0, -1, -1)
            end

            Wait(0)
        end

        hints:Destroy()

        if state.kept then
            m:EmitServer('smokingEnded', not burntOut and not interrupted and state.remaining > 0 and state.remaining or nil)
        end

        if burntOut and smoking.burntOutHint then
            GAME.Notification(i18n(smoking.burntOutHint))
        end

        if burntOut and currentSmoking == state then
            throwSmokingAway(state, smokingId)
        end

        if currentSmoking == state then
            currentSmoking = nil

            if currentAnimation?.id == smokingId then
                m.CancelEmote()
            end
        end
    end)

    return true
end

m:OnNet('startSmoking', function(smokingId, remaining)
    if m.StartSmoking(smokingId, remaining) then
        m:EmitServer('smokingStarted')
        return
    end

    GAME.Notification(i18n('emotes_smoking_failed'))
end)

function m.StartWritingEmote()
    local emote <const> = CFG.PropEmotes[WRITING_EMOTE]
    if not emote then
        return false
    end

    m.PlayEmote(CPlayer().Ped, emote, WRITING_EMOTE)

    return currentAnimation?.id == WRITING_EMOTE
end

function m.StopWritingEmote()
    if currentAnimation?.id == WRITING_EMOTE then
        m.CancelEmote()
    end
end

function m.PlayEmoteAnim(emoteId)
    local emote = m.GetEmote(emoteId)
    if not emote then
        return
    end

    local dict, anim = emote[1], emote[2]
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, anim, 2.0, 2.0, -1, m.GetEmoteAnimFlags(emote.options), 0.0, false, false, false)
    freeAnimDict()
end

function m.StopEmoteAnim(emoteId)
    local emote = m.GetEmote(emoteId)
    if not emote then
        return
    end

    StopAnimTask(CPlayer().Ped, emote[1], emote[2], -4.0)

    local currentEmote = currentAnimation and m.GetEmote(currentAnimation.id)
    if not currentEmote or not currentEmote.options?.loop or IsEntityPlayingAnim(CPlayer().Ped, currentEmote[1], currentEmote[2], 3) then
        return
    end

    local freeAnimDict = GAME.RequestAnimDict(currentEmote[1])

    TaskPlayAnim(CPlayer().Ped, currentEmote[1], currentEmote[2], 2.0, 2.0, -1, m.GetEmoteAnimFlags(currentEmote.options), 0.0, false, false, false)
    freeAnimDict()
end

m:Thread(function()
    TriggerEvent('chat:addSuggestion', '/e', i18n("emotes_command_help"), { { name = i18n("emotes_command_param"), help = i18n("emotes_command_param_help") } })
    TriggerEvent('chat:addSuggestion', '/emote', i18n("emotes_command_help"), { { name = i18n("emotes_command_param"), help = i18n("emotes_command_param_help") } })
end)

local function emoteCommand(source, args, raw)
    if #args == 0 then
        return
    end

    local emoteName = string.lower(args[1])

    if emoteName == "c" then
        if currentAnimation then
            m.CancelEmote()
        else
            emoteChatMessage(i18n("emotes_none_playing"))
        end

        return
    end

    local emote = m.GetEmote(emoteName)

    if emote then
        m.PlayEmote(getEmotePed(), emote, emoteName)
    else
        emoteChatMessage(i18n("emotes_invalid", emoteName))
    end
end

local cancelControl <const> = GAME.RegisterControl('cancel_emote', i18n("emotes_control_cancel"), 'x')

cancelControl:on('pressed', function()
    local Player = CPlayer()
    if Player.Dead or not Player.OnFoot or IsPedRagdoll(Player.Ped) then
        return
    end

    local isShiftPressed = IsControlPressed(0, 21 )
    if isShiftPressed then
        return
    end

    if LocalPlayer.state.dancing then
        Modules.Get('dance-gta5').ToggleDancing()
    elseif currentAnimation then
        m.CancelEmote()
    end

    if not cancelControl:Wait('released', WHEEL_HOLD_DELAY) then
        m.ToggleWheel(true)
    end
end):on('released', function()
    if not m.IsWheelOpened() then
        return
    end

    m.ToggleWheel(false)
end)

RegisterCommand('e', emoteCommand)
RegisterCommand('emote', emoteCommand)

m:OnNet('setVehicleBlacklisted', function(emoteId, blacklisted)
    m.VehicleBlacklist[emoteId] = blacklisted or nil
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    m.ApplyWalkStyle()
    m.RestoreExpression()

    local lastSaluteEmotes = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('last_played_salute_anim'))
    local lastCarryEmotes = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('last_played_carry_anim'))

    m.lastPlayedSaluteEmotes = lastSaluteEmotes and json.decode(lastSaluteEmotes) or {  }
    m.lastPlayedCarryEmotes = lastCarryEmotes and json.decode(lastCarryEmotes) or {  }
end)

function m.AskForSharedEmote(animation)
    if CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) or CPlayer().InVehicle then
        GAME.Notification(i18n("emotes_shared_blocked"))
        return
    end

    local closestPlayer, closestDistance = GAME.GetClosestPlayer()
    if closestDistance == -1 or closestDistance > 3.0 then
        GAME.Notification(i18n("emotes_no_player_nearby"))
        return
    end

    local emote = CFG.SharedEmotes[animation]
    local closestPlayerPed = GetPlayerPed(closestPlayer)
    if (CHECK_SERVER_ID("hurricane") or not emote?.allowDead) and IsEntityDead(closestPlayerPed) then
        GAME.Notification(i18n("emotes_player_dead"))
        return
    end

    m:EmitServer("sharedEmoteRequest", GetPlayerServerId(closestPlayer), animation, nil)
    GAME.Notification(i18n("emotes_request_sent"))
end

function m.OverrideEmotePed(ped, playHandler)
    emotePedOverride = ped
    emotePedPlayHandler = ped and playHandler or nil
end

function m.GetEmotePedOverride()
    return emotePedOverride
end

m:OnStop(function()
    m.DestroyAllProps()
    local PlayerPed = CPlayer().Ped
    ClearPedTasksImmediately(PlayerPed)
    DetachEntity(PlayerPed, true, false)
    ResetPedMovementClipset(PlayerPed, 0.0)
end)
