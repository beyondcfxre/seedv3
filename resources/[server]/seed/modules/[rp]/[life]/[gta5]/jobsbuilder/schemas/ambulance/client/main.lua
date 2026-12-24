--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local s = m.Schema('ambulance')
local CFG = s:Get('cfg')

local postReviveTimeouts = {}
local isInjuredWalkstyleActive, isScreenEffectActive = false, false
local keepEffectsLoopAlive = false

local clothesShops = Modules.Get('clothes-shops-gta5')

s:Def('OpenCloakroomMenu', m.MakeJobWardrobeCloakroomMenu(clothesShops.ShopBrands.AMBULANCE))

m:Thread(function()
    while GlobalState.Hospitals == nil do
        Wait(0)
    end

    s.hospitals = GlobalState.Hospitals
end)

AddStateBagChangeHandler('Hospitals', 'global', function(bagName, key, value)
    s.hospitals = value
end)


local function startInjuredWalkStyle()
    isInjuredWalkstyleActive = true

    CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)

    local animSet <const> = CPlayer.IsPedMale() and 'move_m@injured' or 'move_f@injured'
    local freeAnimSet = GAME.RequestAnimSet(animSet)
    CPlayer.Set('PersistentMovementClipset', animSet)
    SetPedMovementClipset(CPlayer().Ped, animSet, 0.2)
    freeAnimSet()
end

local function removeInjuredWalkStyle()
    ResetPedMovementClipset(CPlayer().Ped, 0.2)
    CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, nil)

    isInjuredWalkstyleActive = false
end

local function removeReviveEffects()
    if isInjuredWalkstyleActive then
        removeInjuredWalkStyle()
    end

    if isScreenEffectActive then
        AnimpostfxStop(CFG.ScreenEffectAfterRevive)
        isScreenEffectActive = false
    end

    if keepEffectsLoopAlive then
        keepEffectsLoopAlive = false
    end
end

function m.IsMedic()
    local currentJobs = m.GetCurrentJobs()
    for i = 1, #currentJobs do
        local job = currentJobs[i]

        if s:IsJobActive(job) then
            return true
        end
    end

    return false
end

local target = Modules.Get('target')

local function pushEntity(entity, isWheelchair)
    m:EmitServerCb("ambulance:push", function(errorCode)
        if errorCode == nil then return end

        GAME.Notification({ s.Errors[errorCode] })
    end, NetworkGetNetworkIdFromEntity(entity), isWheelchair)
end

local function takeEntity(entity, isWheelchair)
    local wishCoords = GetOffsetFromEntityInWorldCoords(entity, 0.0, -6.0, 0.0)
    m:EmitServerCb("ambulance:take", function(errorCode)
        if errorCode == nil then return end

        GAME.Notification({ s.Errors[errorCode] })
    end, NetworkGetNetworkIdFromEntity(entity), wishCoords, isWheelchair)
end

local sitprops = Modules.Get("sitprops")

local firefighterSchema = m.Schema('firefighter')

local function isMedicOrFirefighter()
    if m.IsMedic() then
        return true
    end

    local currentJobs = m.GetCurrentJobs()
    for i = 1, #currentJobs do
        if firefighterSchema:IsJobActive(currentJobs[i]) then
            return true
        end
    end

    return false
end

m:OnStart(function()
    local wheelchairTarget = target.Model(s.WheelchairModel, { distance = 2.0 })

    local pushWheelchair = wheelchairTarget:AddOption(i18n("push"), 'move')
    pushWheelchair:ShowWhen(function(ctx)
        return NetworkGetEntityIsNetworked(ctx.entity) and not sitprops.IsInUse()
    end)

    pushWheelchair:on('select', function(ctx)
        pushEntity(ctx.entity, true)
    end)

    local stretcherTarget = target.Model(s.StretcherModel, { distance = 2.0 })

    local pushStretcher = stretcherTarget:AddOption(i18n("push"), 'move')
    pushStretcher:ShowWhen(function(ctx)
        return NetworkGetEntityIsNetworked(ctx.entity) and not sitprops.IsInUse()
    end)

    pushStretcher:on('select', function(ctx)
        pushEntity(ctx.entity, false)
    end)

    local vehicleTarget = target.Vehicle({ distance = 2.0 })

    local interaction = vehicleTarget:AddOption(i18n("ambulance_interaction"), 'users')
    interaction:ShowWhen(function(ctx)
        return s.VehicleOffsets[GetEntityModel(ctx.entity)] ~= nil and isMedicOrFirefighter()
    end)

    local takeStretcher = interaction:AddOption(i18n("take_stretcher"), 'bed')
    takeStretcher:on('select', function(ctx)
        takeEntity(ctx.entity, false)
    end)

    local takeWheelchair = interaction:AddOption(i18n("take_wheelchair"), 'accessibility')
    takeWheelchair:on('select', function(ctx)
        takeEntity(ctx.entity, true)
    end)
end)

local animDict <const> = "anim@heists@box_carry@"
local animName <const> = "idle"
local stopPushSentence <const> = i18n("press_to_stop_push")
local pushedEntity

local function endPush()
    pushedEntity = nil

    target.Resume('jobsbuilder')
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

    ClearPedTasksImmediately(CPlayer().Ped)
end

local function stopPush(vehicle)
    if pushedEntity == nil then
        return
    end

    m:EmitServerCb("ambulance:stopPush", function(errorCode)
        if errorCode ~= nil then
            GAME.Notification({ s.Errors[errorCode] })
            return
        end

        endPush()
    end, GetEntityCoords(pushedEntity), GetEntityHeading(pushedEntity), vehicle ~= nil and NetworkGetNetworkIdFromEntity(vehicle) or nil)
end

local function storePushed(nodeId)
    m:EmitServerCb("ambulance:storeEquipment", function(errorCode, wasPushed)
        if errorCode ~= nil then
            GAME.Notification({ s.Errors[errorCode] })
            stopPush()
            return
        end

        if wasPushed then
            endPush()
        end
    end, nodeId)
end

local INPUT_JUMP <const> = 22
local INPUT_ENTER <const> = 23
local INPUT_ATTACK <const> = 24
local INPUT_AIM <const> = 25
local INPUT_MELEE_ATTACK_LIGHT <const> = 140

local guardian = Modules.Get("guardian")

local ui = Modules.Get("ui")

local validsGroup <const> = {
    [`wheelchair`] = true,
    [`stretcher`] = true
}

local ambulanceModels = {}
for model, _ in pairs(s.VehicleOffsets) do
    ambulanceModels[model] = true
end

local cam
local animFlags <const> = rageE.AnimationFlags.LOOPING | rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY
SEED.On("netAttachedEntityCreated", function(netAttachedEntity)
    if validsGroup[netAttachedEntity.group] == nil then return end

    local ped = CPlayer().Ped
    local transportedPed = NetworkGetEntityFromNetworkId(netAttachedEntity.state)
    if netAttachedEntity.toEntity == ped then
        pushedEntity = netAttachedEntity.handle

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
        target.Pause('jobsbuilder')

        if guardian and guardian.AllowRemoteAttachment then
            CreateThread(function()
                local deadTime = GetGameTimer() + 1500
                while GetEntityAttachedTo(ped) ~= transportedPed do
                    if GetGameTimer() > deadTime then
                        return
                    end

                    guardian.AllowRemoteAttachment()
                    Wait(0)
                end
            end)
        end

        local freeAnimDict = GAME.RequestAnimDict(animDict)
        m:Thread(function()
            local stopControl <const> = GAME.GetControl('context_primary')

            local function tryStopPush()
                if pushedEntity == nil then
                    return
                end

                local localCoords = CPlayer().Coords
                local shouldStop = true

                local equipmentPointId = s.GetEquipmentPointNear(localCoords)
                if equipmentPointId then
                    shouldStop = false
                    storePushed(equipmentPointId)
                end

                local vehicles = shouldStop and GAME.GetVehiclesInArea(localCoords, 10.0, ambulanceModels) or {}
                for i = 1, #vehicles do
                    local vehicle = vehicles[i]
                    local backwardCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -4.0, 0.0)
                    if #(localCoords - backwardCoords) < 2.0 then
                        shouldStop = false
                        stopPush(vehicle)
                        break
                    end
                end

                if shouldStop then
                    stopPush()
                end
            end

            stopControl:Flush()

            while pushedEntity ~= nil do
                GAME.HelpText(stopPushSentence, nil)

                if not IsEntityPlayingAnim(ped, animDict, animName, animFlags) and not IsPedRagdoll(ped) then
                    TaskPlayAnim(ped, animDict, animName, 8.0, 8.0, -1, animFlags, 0.0, false, false, false)
                end

                DisableControlAction(0, INPUT_JUMP, true)
                DisableControlAction(0, INPUT_ENTER, true)
                DisableControlAction(0, INPUT_ATTACK, true)
                DisableControlAction(0, INPUT_AIM, true)
                DisableControlAction(0, INPUT_MELEE_ATTACK_LIGHT, true)

                Wait(0)

                if stopControl:JustReleased() then
                    tryStopPush()
                end
            end

            freeAnimDict()
        end)
    end

    if transportedPed == ped then
        sitprops.StandUp()

        local handle = netAttachedEntity.handle
        local model = GetEntityModel(handle)
        if GetEntityType(netAttachedEntity.toEntity) == 2 then
            local vehicleModel = GetEntityModel(netAttachedEntity.toEntity)
            local pos = s.VehiclePushedOffsets[vehicleModel][model]
            AttachEntityToEntity(ped, netAttachedEntity.toEntity, 0, pos.x, pos.y, pos.z, 0.0, 0.0, 180.0, false, false, false, true, 2, true)

            Wait(0)

            local min, max = GetModelDimensions(vehicleModel)
            local size = max - min
            local offset = s.VehicleCameraOffsets[vehicleModel]
            cam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
            AttachCamToEntity(cam, netAttachedEntity.toEntity, offset.x, -size.y / 2 + offset.y, size.z / 2 + offset.z, true)
            PointCamAtEntity(cam, netAttachedEntity.toEntity, 0.0, -90.0, 0.0, true)

            RenderScriptCams(true, false, 0, true, true)

            DisplayRadar(false)
            ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
        else
            local offsets = s.PushedOffsets[model]
            local pos = offsets[1]
            local rot = offsets[2]
            local boneIndex = GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand)
            AttachEntityToEntity(ped, netAttachedEntity.toEntity, boneIndex, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, false, false, false, true, 2, true)
        end

        sitprops.TriggerAnim({
            id = handle,
            cfgIdx = sitprops.GetObjectIndexFromModel(model),
            dontAttach = true,
            movable = true
        })
    end
end)

SEED.On("netAttachedEntity:deleted", function(netAttachedEntity)
    if validsGroup[netAttachedEntity.group] == nil then return end

    local ped = CPlayer().Ped
    local transportedPed = NetworkGetEntityFromNetworkId(netAttachedEntity.state)
    if transportedPed == ped and cam ~= nil then
        RenderScriptCams(false, true, 1000, true, false)
        GAME.DestroyCam(cam)

        DisplayRadar(true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

        cam = nil
    end
end)

m:OnNet("ambulance:attachToEntity", function(networkId)
    sitprops.StandUp()

    while not NetworkDoesEntityExistWithNetworkId(networkId) do
        Wait(100)
    end

    local wheelchair = NetworkGetEntityFromNetworkId(networkId)
    local model = GetEntityModel(wheelchair)
    sitprops.Enter({
        id = wheelchair,
        cfgIdx = sitprops.GetObjectIndexFromModel(model),
        movable = true,
        direction = model == s.WheelchairModel and 180.0 or 90.0
    })
end)

m:OnNet("ambulance:cancelAnimation", function()
    sitprops.StandUp()
end)

SEED.On("playerDied", function()
    stopPush()
end)

SEED.On('playerSpawned', function(spawn, firstSpawn, reviveSource)
    local character = CPlayer.Get('GM').character

    if not firstSpawn then
        character.timeSinceLastRevive = reviveSource ~= s.E.REVIVE_SOURCES.STAFF and 0 or nil

        if reviveSource == s.E.REVIVE_SOURCES.STAFF then
            removeReviveEffects()
        end

        if #postReviveTimeouts > 0 then
            for i = 1, #postReviveTimeouts do
                SEED.ClearTimeout(postReviveTimeouts[i])
            end

            table.wipe(postReviveTimeouts)
        end
    end

    if s.ShouldSkipRecovery() then
        character.timeSinceLastRevive = nil

        if isInjuredWalkstyleActive then
            CPlayer.Set('PersistentMovementClipset', nil)
        end

        removeReviveEffects()
        return
    end

    if character.timeSinceLastRevive == nil then
        return
    end

    local reviveTimer = GetGameTimer() - character.timeSinceLastRevive

    m:Thread(function()
        local timeSinceLastRevive = GetGameTimer() - reviveTimer

        if timeSinceLastRevive < CFG.InjuredWalkStyleAfterReviveDuration then
            startInjuredWalkStyle()

            postReviveTimeouts[#postReviveTimeouts + 1] = SEED.SetTimeout(CFG.InjuredWalkStyleAfterReviveDuration - timeSinceLastRevive, function()
                removeInjuredWalkStyle()
            end)
        end

        if timeSinceLastRevive < CFG.ScreenEffectAfterReviveDuration then
            isScreenEffectActive = true

            local ANIMPOSTFX_NAME <const> = CFG.ScreenEffectAfterRevive
            AnimpostfxPlay(ANIMPOSTFX_NAME, 0, true)

            postReviveTimeouts[#postReviveTimeouts + 1] = SEED.SetTimeout(CFG.ScreenEffectAfterReviveDuration - timeSinceLastRevive, function()
                AnimpostfxStop(ANIMPOSTFX_NAME)
                isScreenEffectActive = false
            end)
        end

        if timeSinceLastRevive < CFG.SprintingDisabledAfterReviveDuration or
            timeSinceLastRevive < CFG.JumpingDisabledAfterReviveDuration or
            timeSinceLastRevive < CFG.WeaponDisabledAfterReviveDuration
        then
            m:ThreadNow(function()
                keepEffectsLoopAlive = true

                local weaponLocked = timeSinceLastRevive < CFG.WeaponDisabledAfterReviveDuration

                if weaponLocked then
                    ui.SendHud({ action = "hud_setInjury", injury = {
                        remaining = CFG.WeaponDisabledAfterReviveDuration - timeSinceLastRevive,
                        duration = CFG.WeaponDisabledAfterReviveDuration
                    } })
                end

                while not CPlayer().Dead and
                    (timeSinceLastRevive < CFG.SprintingDisabledAfterReviveDuration or
                    timeSinceLastRevive < CFG.JumpingDisabledAfterReviveDuration or
                    timeSinceLastRevive < CFG.WeaponDisabledAfterReviveDuration) and
                    keepEffectsLoopAlive
                do
                    timeSinceLastRevive = GetGameTimer() - reviveTimer

                    if timeSinceLastRevive < CFG.SprintingDisabledAfterReviveDuration then
                        SetPedMaxMoveBlendRatio(CPlayer().Ped, 0.2)
                    end

                    if timeSinceLastRevive < CFG.JumpingDisabledAfterReviveDuration then
                        DisableControlAction(0, 22 , true)
                    end

                    if timeSinceLastRevive < CFG.WeaponDisabledAfterReviveDuration then
                        CPlayer.SetResetFlag(E.PlayerResetFlags.BlockWeaponEquipment, true)
                    elseif weaponLocked then
                        weaponLocked = false
                        ui.SendHud({ action = "hud_setInjury" })
                    end

                    Wait(0)
                end

                if weaponLocked then
                    ui.SendHud({ action = "hud_setInjury" })
                end
            end)
        end
    end)
end)
