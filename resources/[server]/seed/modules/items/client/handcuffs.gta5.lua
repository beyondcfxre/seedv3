--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local guardian = Modules.Get('guardian')
local REMOTE_ATTACHMENT_TIMEOUT <const> = 5 * 1000

local inventoryMod = Modules.Get('inventory')
local phone = Modules.Get('phone-gta5')
local audio = Modules.Get('audio')

local CFG = m:CFG()

local ui <const> = Modules.Get('ui')

local pauseMenu <const> = Modules.Get('pausemenu')

local peds <const> = Modules.Get('peds')

local sitprops <const> = Modules.Get('sitprops')

local isCuffed = false
local isPoseReady = false
local isArresting = false
local isEscaping = false
local isEscapeClip = false
local isWriggling = false
local escapeUsed = false
local poseResources = nil
local releaseWalkStyle = nil
local escapeGeneration = 0
local escapeGame = nil
local lastPedArrested = -1
local arrestEndsAt = 0

local MAX_CUFF_TARGET_SPEED <const> = 3.0
local CUFF_DISTANCE <const> = 1.5
local ARREST_DURATION <const> = 4300
local ESCORT_PROMPT_LEAD <const> = 2500
local SURRENDER_BEHIND_COS <const> = 0.5

local CUFF_DICT <const> = 'mp_arrest_paired'
local CUFF_ANIM <const> = 'cop_p2_back_left'

local CUFFED_ANIM <const> = 'crook_p2_back_left'

local UNCUFF_DICT <const> = 'mp_arresting'
local UNCUFF_ANIM <const> = 'a_uncuff'

local POSE_DICT <const> = 'police_cuffed'
local POSE_IDLE <const> = 'police_cuffed_idle_mobile'
local POSE_STRUGGLE <const> = 'police_cuffed_struggle'
local POSE_THUMB_LOOP <const> = 'police_cuffed_thumb_loop'
local POSE_THUMB_ESCAPE <const> = 'police_cuffed_thumb_escape'
local POSE_CLIPSET <const> = 'clipset@move@binbag'
local POSE_CLIPSET_BLEND <const> = 0.25
local UPPERBODY_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
local STRUGGLE_FLAGS_STILL <const> = rageE.AF.LOOPING
local STRUGGLE_RESTART_DELAY <const> = 300
local ESCAPE_CLIP_START_DELAY <const> = 150
local ESCAPE_CLIP_DURATION <const> = 1500
local WRIGGLE_CONTROL <const> = rageE.Controls.INPUT_RELOAD
local WRIGGLE_DURATION <const> = 2200
local WRIGGLE_ANIM_SPEED <const> = 1.6
local ESCAPE_PRESS_CONTROL <const> = rageE.Controls.INPUT_ATTACK
local ESCAPE_CANCEL_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE

local prevDrawable, prevTexture, prevPalette = 0, 0, 0

local CUFFED_POSE_CHECK <const> = 0
local IDLE_BLEND_IN <const> = 8.0
local IDLE_RESTORE_BLEND_IN <const> = 1000.0

local CUFF_SOUND_FILES <const> = { cuff = 'cuff.ogg', uncuff = 'uncuff.ogg', locked = 'uncuff_failed.ogg' }
local CUFF_SOUND_DISTANCE <const> = 15.0
local CUFF_SOUND_VOLUME <const> = 0.8
local CUFF_SOUND_MAX_AGE <const> = 5

AddStateBagChangeHandler('cuffSound', nil, function(bagName, _, value)
    if type(value) ~= 'table' or not CUFF_SOUND_FILES[value.kind] or GetCloudTimeAsInt() - value.at > CUFF_SOUND_MAX_AGE then
        return
    end

    Wait(0)

    local ped <const> = GetEntityFromStateBagName(bagName)

    if ped == 0 or not DoesEntityExist(ped) then
        return
    end

    audio.PlaySound(('cuff_sound:%d'):format(value.n), ('%s/sounds/%s'):format(m:GetCfxNuiPath(), CUFF_SOUND_FILES[value.kind]), E.SoundTypes.EFFECT, GetEntityCoords(ped), {
        volume = CUFF_SOUND_VOLUME,
        distance = CUFF_SOUND_DISTANCE,
        spatial = true
    })
end)

function m.IsPedCuffed(ped)
    local playerIndex <const> = NetworkGetPlayerIndexFromPed(ped)
    if playerIndex == -1 then
        return false
    end

    return SEED.GetPlayerState(GetPlayerServerId(playerIndex)).cuffs ~= nil
end

function m.RequestCuffChange(targetServerId, wannaCuff, method)
    local targetPlayer = GetPlayerFromServerId(targetServerId)
    if targetPlayer == -1 then
        return false
    end

    local targetPed = GetPlayerPed(targetPlayer)

    if IsPedInAnyVehicle(targetPed, true) then
        GAME.Notification(i18n('items_cuffs_target_in_vehicle'))
        return false
    end

    if wannaCuff and #(GetEntityVelocity(targetPed)) > MAX_CUFF_TARGET_SPEED then
        GAME.Notification(i18n('items_cuffs_target_too_fast'))
        return false
    end

    lastPedArrested = targetPed

    if wannaCuff then
        arrestEndsAt = GetGameTimer() + ARREST_DURATION
    end

    m:EmitServer('handcuffs:handcuff', targetServerId, wannaCuff, method)

    return true
end

function m.IsCuffingAlmostDone(ped)
    return ped ~= lastPedArrested or GetGameTimer() >= arrestEndsAt - ESCORT_PROMPT_LEAD
end

local function isPedSurrendering(ped)
    local playerIndex <const> = NetworkGetPlayerIndexFromPed(ped)
    return playerIndex ~= -1 and SEED.GetPlayerState(GetPlayerServerId(playerIndex)).surrender == true
end

local function isBehindPed(ped)
    local toPlayer <const> = CPlayer().Coords - GetEntityCoords(ped)
    local flat <const> = vec3(toPlayer.x, toPlayer.y, 0.0)
    local length <const> = #flat

    if length < 0.01 then
        return false
    end

    local forward <const> = GetEntityForwardVector(ped)
    return (forward.x * flat.x + forward.y * flat.y) / length <= -SURRENDER_BEHIND_COS
end

function m.GetCuffedPlayerTargets(coords, reach, distance)
    local found, playerId = {}, PlayerId()

    for _, otherId in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(otherId)

        if otherId ~= playerId and ped ~= 0 and #(GetEntityCoords(ped) - coords) <= reach and m.IsPedCuffed(ped) then
            local hands = (GetPedBoneCoords(ped, 0xDEAD, 0.0, 0.0, 0.0) + GetPedBoneCoords(ped, 0x49D9, 0.0, 0.0, 0.0)) / 2.0

            found[otherId] = {
                entity = ped,
                offset = GetOffsetFromEntityGivenWorldCoords(ped, hands.x, hands.y, hands.z),
                distance = distance,
                data = GetPlayerServerId(otherId)
            }
        end
    end

    return found
end

m:OnStart(function()
    inventoryMod.RegisterHandContext('handcuffs', function(wannaCuff, method)
        if isArresting then
            return
        end

        if isCuffed then
            GAME.Notification(i18n('items_cuffs_cannot_while_cuffed'))
            return
        end

        return {
            label = wannaCuff and i18n('items_cuff') or i18n('uncuff'),
            distance = CUFF_DISTANCE,
            canTarget = function(ped)
                if m.IsPedCuffed(ped) == wannaCuff then
                    return false
                end

                return not wannaCuff or not isPedSurrendering(ped) or isBehindPed(ped)
            end,
            onInteract = function(targetServerId)
                return m.RequestCuffChange(targetServerId, wannaCuff, method)
            end
        }
    end)
end)

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if escapeGame and (data.action == 'cuffs_escape_success' or data.action == 'cuffs_escape_failed') then
            local ended <const> = escapeGame
            escapeGame = nil
            ended:resolve(data.action == 'cuffs_escape_success')
            cb('ok')
        end
    end)
end)

local function isStruggleBlocked(ped)
    local player <const> = CPlayer()
    return player.Dead or player.KnockedOut or IsEntityDead(ped) or IsPedRagdoll(ped)
        or peds.AttachInfos.isHolded or GAME.IsPedAttachedToAnyPlayerPed(ped)
        or IsPedInAnyVehicle(ped, true) or GetIsTaskActive(ped, rageE.TaskTypes.EnterVehicle)
        or IsPedFalling(ped) or IsPedSwimming(ped) or IsPedClimbing(ped)
        or CPlayer.GetFlag(E.PlayerFlags.BlockAnimations) or CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations)
        or CPlayer.GetFlag(E.PlayerFlags.SeatSwapInProgress)
        or (sitprops and sitprops.IsHeld())
end

local function canAct()
    local ped <const> = CPlayer().Ped
    return isCuffed and isPoseReady and not isEscaping and not isEscapeClip and not isWriggling and not isStruggleBlocked(ped) and not IsPauseMenuActive() and not IsNuiFocused()
end

local function canStruggle()
    return not escapeUsed and canAct()
end

local function loadPose()
    if poseResources or not DoesAnimDictExist(POSE_DICT) then
        return
    end

    poseResources = { GAME.RequestAnimDict(POSE_DICT), GAME.RequestClipSet(POSE_CLIPSET) }
end

local function unloadPose()
    if not poseResources then
        return
    end

    for i = 1, #poseResources do
        poseResources[i]()
    end

    poseResources = nil
end

local function applyCuffedMovement(ped)
    if releaseWalkStyle then
        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)
        SetPedMovementClipset(ped, POSE_CLIPSET, POSE_CLIPSET_BLEND)
    else
        releaseWalkStyle = SEED.ForcePlayerPedWalkStyle(POSE_CLIPSET)
    end

    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    SetPedCanPlayGestureAnims(ped, false)
end

local function playIdle(ped, blendIn)
    TaskPlayAnim(ped, POSE_DICT, POSE_IDLE, blendIn, -8.0, -1, UPPERBODY_FLAGS, 0.0, false, false, false)
end

local function stopIdle(ped)
    StopAnimTask(ped, POSE_DICT, POSE_IDLE, 1.0)
end

local function clearCuffedMovement(ped)
    SetPedCanPlayGestureAnims(ped, true)

    if releaseWalkStyle then
        releaseWalkStyle()
        releaseWalkStyle = nil
    end
end

local function playClip(ped, clip)
    if not poseResources then
        return
    end

    stopIdle(ped)
    TaskPlayAnim(ped, POSE_DICT, clip, 8.0, -8.0, -1, STRUGGLE_FLAGS_STILL, 0.0, false, false, false)
end

local function stopClip(ped, clip)
    StopAnimTask(ped, POSE_DICT, clip, 1.0)
end

local function playEscape()
    local game <const> = CFG.CuffsEscape
    local ended <const> = promise.new()
    escapeGame = ended

    ui.vueUi:Focus(false, true)
    ui.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'cuffsEscape',
        data = {
            visible = true,
            rounds = game.Rounds,
            zoneSize = game.ZoneSize,
            riseSpeed = game.RiseSpeed,
            mistakes = game.Mistakes,
            timeLimit = game.TimeLimit
        }
    })

    local hints <const> = ui.Hints.New()
    hints:Set({
        { i18n('cancel'), ESCAPE_CANCEL_CONTROL },
        { i18n('items_cuffs_force'), { mouse = 'left' } }
    }):Show()

    local interrupted = false

    m:Thread(function()
        local isPressing = false
        local animStartedAt = 0
        local startPed <const> = CPlayer().Ped
        local lastHealth = GetEntityHealth(startPed)
        local lastArmour = GetPedArmour(startPed)

        while escapeGame == ended do
            local ped <const> = CPlayer().Ped
            local now <const> = GetGameTimer()

            if now - animStartedAt > STRUGGLE_RESTART_DELAY and not isStruggleBlocked(ped) and not IsEntityPlayingAnim(ped, POSE_DICT, POSE_THUMB_LOOP, 3) then
                animStartedAt = now
                playClip(ped, POSE_THUMB_LOOP)
            end

            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            pauseMenu.CaptureMenuKeys()

            local pressing <const> = IsDisabledControlPressed(0, ESCAPE_PRESS_CONTROL)

            if pressing ~= isPressing then
                isPressing = pressing
                ui.vueUi:SendMessage({ action = 'cuffs_escape_press', pressing = pressing })
            end

            local health <const> = GetEntityHealth(ped)
            local armour <const> = GetPedArmour(ped)
            local wasHurt <const> = health < lastHealth or armour < lastArmour

            lastHealth = health
            lastArmour = armour

            if IsDisabledControlJustReleased(0, ESCAPE_CANCEL_CONTROL) or not isCuffed then
                escapeGame = nil
                ended:resolve(nil)
            elseif ped ~= startPed or wasHurt or isStruggleBlocked(ped) then
                interrupted = true
                escapeGame = nil
                ended:resolve(nil)
            end

            Wait(0)
        end
    end)

    local won <const> = Citizen.Await(ended)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'cuffsEscape', data = { visible = false } })
    ui.vueUi:Unfocus()
    hints:Destroy()

    return won, interrupted
end

local function playEscapeClip()
    local ped <const> = CPlayer().Ped

    if isEscapeClip or not poseResources then
        return
    end

    isEscapeClip = true
    stopIdle(ped)
    TaskPlayAnim(ped, POSE_DICT, POSE_THUMB_ESCAPE, 8.0, -8.0, -1, 0, 0.0, false, false, false)

    m:Thread(function()
        local endsAt <const> = GetGameTimer() + ESCAPE_CLIP_DURATION

        Wait(ESCAPE_CLIP_START_DELAY)

        while GetGameTimer() < endsAt and IsEntityPlayingAnim(ped, POSE_DICT, POSE_THUMB_ESCAPE, 3) do
            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            Wait(0)
        end

        stopClip(ped, POSE_THUMB_ESCAPE)
        isEscapeClip = false
    end)
end

local function struggle()
    local accepted <const> = promise.new()

    m:EmitServerCb('handcuffs:escapeStart', function(answer)
        accepted:resolve(answer)
    end)

    local answer <const> = Citizen.Await(accepted)

    if answer ~= true then
        escapeUsed = answer == false
        return
    end

    isEscaping = true

    local won <const>, interrupted <const> = playEscape()

    isEscaping = false
    stopClip(CPlayer().Ped, POSE_THUMB_LOOP)

    if won == nil then
        m:EmitServer('handcuffs:escapeCancel')

        if interrupted then
            GAME.Notification(i18n('items_cuffs_struggle_interrupted'))
        end

        return
    end

    m:EmitServer('handcuffs:escapeEnd', won)

    if won then
        playEscapeClip()
    else
        escapeUsed = true
    end
end

local function startStrugglePrompt()
    escapeGeneration = escapeGeneration + 1
    escapeUsed = false
    isWriggling = false

    local generation <const> = escapeGeneration
    local escapeEnabled <const> = CFG.CuffsEscape ~= nil and CFG.CuffsEscape.Enabled == true

    local escapeControl <const> = GAME.GetControl('context_secondary')

    m:Thread(function()
        local escapeHints <const> = ui.Hints.New()
        escapeHints:Set({ { i18n('items_cuffs_struggle'), 'context_secondary' } })

        local wriggleHints <const> = ui.Hints.New()
        wriggleHints:Set({ { i18n('items_cuffs_wriggle'), WRIGGLE_CONTROL } })

        local wriggleUntil = 0

        while isCuffed and generation == escapeGeneration do
            local ped <const> = CPlayer().Ped

            if isWriggling and (GetGameTimer() >= wriggleUntil or isEscaping or isEscapeClip or isStruggleBlocked(ped)) then
                isWriggling = false
                stopClip(ped, POSE_STRUGGLE)
            elseif isWriggling then
                SetEntityAnimSpeed(ped, POSE_DICT, POSE_STRUGGLE, WRIGGLE_ANIM_SPEED)
            end

            local canMove <const> = canAct()
            local canEscape <const> = escapeEnabled and canStruggle()

            escapeHints:Show(canEscape)
            wriggleHints:Show(canMove)

            local escapeAsked <const> = escapeControl:JustPressed()

            if canEscape and escapeAsked then
                escapeHints:Show(false)
                wriggleHints:Show(false)
                struggle()
            elseif canMove and IsDisabledControlJustPressed(0, WRIGGLE_CONTROL) then
                isWriggling = true
                wriggleUntil = GetGameTimer() + WRIGGLE_DURATION
                playClip(ped, POSE_STRUGGLE)
            end

            Wait(0)
        end

        if isWriggling then
            isWriggling = false
            stopClip(CPlayer().Ped, POSE_STRUGGLE)
        end

        escapeHints:Destroy()
        wriggleHints:Destroy()
    end)
end

m:OnNet('handcuffs:thecuff', function(wannaCuff, cufferPlayerSId, restored)
    local PlayerPed = CPlayer().Ped

    if wannaCuff then
        if isCuffed then
            return
        end

        isCuffed = true

        if phone then
            if phone.IsOpen() then
                phone.ToggleOpen(false)
            end

            phone.ToggleDisabled(true)
        end

        SEED.Emit('handcuffs:cuffed')

        startStrugglePrompt()

        m:ThreadNow(function()
            local DISABLED_CONTROLS <const> = {
                14, 15, 16, 17, 21, 22, 23, 24, 25, 26, 38, 44, 45, 50, 51, 52, 58,
                59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 86, 91, 92, 257, 140, 141, 142, 263, 264
            }

            while isCuffed do
                DisablePlayerFiring(PlayerId(), true)

                for i = 1, #DISABLED_CONTROLS do
                    DisableControlAction(0, DISABLED_CONTROLS[i], true)
                end

                Wait(0)
            end
        end)

        if restored then
            loadPose()
        else
            local freeCuffDict <const> = GAME.RequestAnimDict(CUFF_DICT)

            local cufferPlayer = GetPlayerFromServerId(cufferPlayerSId)
            if cufferPlayer ~= CPlayer().ID and cufferPlayer ~= -1 then
                AttachEntityToEntity(PlayerPed, GetPlayerPed(cufferPlayer), -1, -0.1, 0.45, 0.0, 0.0, 0.0, 20.0, false, false, false, false, 20, false)
            end

            TaskPlayAnim(PlayerPed, CUFF_DICT, CUFFED_ANIM, 8.0, -8.0, 4300, 32, 0.0, false, false, false)
            freeCuffDict()
            loadPose()

            Wait(2000)

            DetachEntity(CPlayer().Ped, true, false)

            Wait(2300)
        end

        PlayerPed = CPlayer().Ped

        prevDrawable, prevTexture, prevPalette = GetPedDrawableVariation(PlayerPed, 7), GetPedTextureVariation(PlayerPed, 7), GetPedPaletteVariation(PlayerPed, 7)

        if not MATCH_PROJECT('rp:ninja') then
            CPlayer.SetPedComponentVariation(7, GetEntityModel(PlayerPed) == `mp_m_freemode_01` and 41 or 25, 0, 0)
        end

        SetEnableHandcuffs(PlayerPed, true)

        StopAnimTask(PlayerPed, CUFF_DICT, CUFFED_ANIM, 1.0)
        isPoseReady = isCuffed

        local styledPed = nil
        local isStyleBroken = false
        local isIdleStarted = false

        while isCuffed do
            local ped <const> = CPlayer().Ped

            if IsPedRagdoll(ped) or IsEntityDead(ped) or IsPedInAnyVehicle(ped, true) then
                isStyleBroken = true
            elseif poseResources then
                if ped ~= styledPed or isStyleBroken then
                    applyCuffedMovement(ped)
                    styledPed = ped
                    isStyleBroken = false
                end

                if not isEscaping and not isWriggling and not isEscapeClip and not CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) and not IsEntityPlayingAnim(ped, POSE_DICT, POSE_IDLE, 3) then
                    SetEnableHandcuffs(ped, true)
                    playIdle(ped, isIdleStarted and IDLE_RESTORE_BLEND_IN or IDLE_BLEND_IN)
                    isIdleStarted = true
                end
            end

            Wait(CUFFED_POSE_CHECK)
        end

        unloadPose()
    else
        if not isCuffed then
            return
        end

        DetachEntity(PlayerPed, true, false)
        StopAnimTask(PlayerPed, CUFF_DICT, CUFFED_ANIM, 1.0)
        stopIdle(PlayerPed)
        clearCuffedMovement(PlayerPed)

        if not isEscapeClip then
            stopClip(PlayerPed, POSE_STRUGGLE)
            ClearPedTasks(PlayerPed)
        end

        SetEnableHandcuffs(PlayerPed, false)
        UncuffPed(PlayerPed)

        CPlayer.SetPedComponentVariation(7, prevDrawable, prevTexture, prevPalette)

        if phone then
            phone.ToggleDisabled(false)
        end

        isPoseReady = false
        isCuffed = false
    end
end)

m:OnNet('handcuffs:arresting', function()
    local freeDict = GAME.RequestAnimDict(CUFF_DICT)

    isArresting = true
    TaskPlayAnim(CPlayer().Ped, CUFF_DICT, CUFF_ANIM, 8.0, -8.0, ARREST_DURATION, 32, 0.0, false, false, false)
    freeDict()

    if guardian and guardian.AllowRemoteAttachment then
        CreateThread(function()
            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(lastPedArrested) ~= CPlayer().Ped do
                if GetGameTimer() > deadTime then
                    return
                end

                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    Wait(ARREST_DURATION)
    isArresting = false
end)

m:OnNet('handcuffs:unarresting', function()
    local freeDict = GAME.RequestAnimDict(UNCUFF_DICT)

    isArresting = true
    TaskPlayAnim(CPlayer().Ped, UNCUFF_DICT, UNCUFF_ANIM, 8.0, -8.0, -1, 2, 0.0, false, false, false)
    freeDict()

    Wait(2200)

    ClearPedTasksImmediately(CPlayer().Ped)
    isArresting = false
end)

function m.IsPlayerCuffed()
    return isCuffed
end
