--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CFG = m:CFG()

local NET_EVENT_PREFIX <const> = 'jammer:'

local inventory = Modules.Get('inventory')

local target = Modules.Get('target')

local rageMenu = Modules.Get('rage-menu')

local voice = Modules.Get('voice')

local netEventMod = Modules.Get('net-event')

local phone = Modules.Get('phone-gta5')

local INPUT_CURSOR_X <const> = 239
local INPUT_CURSOR_Y <const> = 240
local INPUT_ATTACK <const> = 24
local INPUT_FRONTEND_CANCEL <const> = 194
local PLACEMENT_MOVEMENT_CONTROLS <const> = { 21, 30, 31, 32, 33, 34, 35 }
local ACTION_BLOCKED_CONTROLS <const> = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 37, 73, 140, 141, 142, 143, 177, 194, 257, 263, 264 }

local PLACE_ANIM_DICT <const> = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@'
local PLACE_ANIM <const> = 'machinic_loop_mechandplayer'
local PLACE_ANIM_DURATION <const> = 4000
local PLACE_ANIM_FLAGS <const> = 17

local STAND_DISTANCE <const> = 0.9
local STAND_PROBE_HEIGHTS <const> = { -0.1, 0.3, 0.65 }
local STAND_PROBE_SIDES <const> = { -0.25, 0.0, 0.25 }
local STAND_PROBE_REACH <const> = 1.2
local SLIDE_SPEED <const> = 1.0
local SLIDE_REACHED_DISTANCE <const> = 0.03
local SLIDE_REACHED_HEADING <const> = 5.0
local SLIDE_TIMEOUT <const> = 3500

local TAMPER_ANIM_DICT <const> = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@'
local TAMPER_ANIM <const> = 'machinic_loop_mechandplayer'

local SHAPE_TEST_FLAGS <const> = 1 | 8 | 16 | 64
local SHAPE_TEST_OPTIONS <const> = 7

local PREVIEW_ALPHA_VALID <const> = 180
local PREVIEW_ALPHA_INVALID <const> = 80
local PREVIEW_DISTANCE <const> = 10.0

local TARGET_DISTANCE <const> = 2.0

local BROKEN_STATE <const> = 'jammerBroken'
local BROKEN_FX_ASSET <const> = 'core'
local BROKEN_SMOKE_FX <const> = 'ent_amb_smoke_scrap'
local BROKEN_SPARK_FX <const> = 'ent_sht_electrical_box'
local BROKEN_SMOKE_HEIGHT <const> = 0.35
local BROKEN_SPARK_HEIGHT <const> = 0.3
local BROKEN_SPARK_MIN_INTERVAL <const> = 600
local BROKEN_SPARK_MAX_INTERVAL <const> = 1800
local BROKEN_ENTITY_TIMEOUT <const> = 5000

local isPlacing = false
local isDestroying = false

local isJammed = false
local jamGeneration = 0
local jammerSoundId = nil
local jammerSoundZone = nil

local function stopJammerSound()
    if jammerSoundId then
        StopSound(jammerSoundId)
        ReleaseSoundId(jammerSoundId)
        jammerSoundId = nil
        jammerSoundZone = nil
    end
end

local jammedZones = {}
local jammerNetworkIds = {}
local damagedZones = {}

local lastShotReportAt = 0
local SHOT_REPORT_INTERVAL <const> = 100

local ARMED_WITH_FIREARM <const> = 4
local UNARMED_POLL_INTERVAL <const> = 500

local function canKeepActing()
    local player = CPlayer()
    return not player.Dead and player.OnFoot and not IsPedRagdoll(player.Ped) and not IsPedBeingStunned(player.Ped, 0) and not m.IsPlayerCuffed()
end

local function waitForJammerAction(progressBar, duration, canContinue)
    local cancelled = false
    progressBar:on('cancel', function()
        cancelled = true
    end)

    local finishAt = GetGameTimer() + duration
    while GetGameTimer() < finishAt do
        for i = 1, #ACTION_BLOCKED_CONTROLS do
            DisableControlAction(0, ACTION_BLOCKED_CONTROLS[i], true)
        end
        GAME.DisableAddonControlAction('cancel_emote')

        if cancelled or not canKeepActing() or (canContinue and not canContinue()) then
            return false
        end
        Wait(0)
    end

    return not cancelled and canKeepActing() and (not canContinue or canContinue())
end

local function getFlushOffset(model, normal, entityHeading)
    local min, max = GetModelDimensions(model)

    local radians = math.rad(entityHeading)
    local forwardDot = -math.sin(radians) * normal.x + math.cos(radians) * normal.y
    local rightDot = math.cos(radians) * normal.x + math.sin(radians) * normal.y

    local rearProjection = (rightDot >= 0.0 and min.x or max.x) * rightDot + (forwardDot >= 0.0 and min.y or max.y) * forwardDot

    return -rearProjection
end

local function aimAtWall()
    local jammerCfg = CFG.Jammer
    local player = CPlayer()
    local playerCoords = player.Coords

    local cursorX = GetDisabledControlNormal(0, INPUT_CURSOR_X)
    local cursorY = GetDisabledControlNormal(0, INPUT_CURSOR_Y)

    local rayStart, rayDirection = GAME.ScreenPositionToCameraRay(cursorX, cursorY)
    local rayLength = PREVIEW_DISTANCE + #(rayStart - playerCoords)
    local rayEnd = rayStart + glm.normalize(rayDirection) * rayLength

    local shapeTestHandle = StartExpensiveSynchronousShapeTestLosProbe(
        rayStart.x, rayStart.y, rayStart.z,
        rayEnd.x, rayEnd.y, rayEnd.z,
        SHAPE_TEST_FLAGS, player.Ped, SHAPE_TEST_OPTIONS
    )

    local status, hit, hitCoords, surfaceNormal = GetShapeTestResult(shapeTestHandle)
    if status ~= 2 or not hit or hit == 0 or #surfaceNormal <= 0.0 then
        return false, false
    end

    local distance = #(hitCoords - playerCoords)
    if distance > PREVIEW_DISTANCE then
        return false, false
    end

    local normal = glm.normalize(surfaceNormal)
    local isValid = math.abs(normal.z) <= jammerCfg.MaxSurfaceSlope and distance <= jammerCfg.MaxPlacementDistance

    local heading = GetHeadingFromVector_2d(normal.x, normal.y)
    local offset = getFlushOffset(jammerCfg.Model, normal, heading + jammerCfg.HeadingOffset) + jammerCfg.SurfaceOffset

    return true, isValid, hitCoords + normal * offset, normal, heading
end

local function createPreview(model)
    local freeModel = GAME.RequestModel(model)
    local preview = CreateObject(model, 0.0, 0.0, 0.0, false, false, false)

    DisableCamCollisionForObject(preview)
    FreezeEntityPosition(preview, true)
    SetEntityCollision(preview, false, false)
    SetEntityAlpha(preview, PREVIEW_ALPHA_VALID, false)
    SetEntityVisible(preview, false, false)

    return preview, freeModel
end

local function updatePreview(preview, hasSurface, isValid, coords, heading)
    if hasSurface then
        SetEntityCoordsNoOffset(preview, coords.x, coords.y, coords.z, false, false, false)
        SetEntityHeading(preview, heading + CFG.Jammer.HeadingOffset)
    end

    SetEntityVisible(preview, hasSurface, false)
    SetEntityAlpha(preview, isValid and PREVIEW_ALPHA_VALID or PREVIEW_ALPHA_INVALID, false)
    SetEntityDrawOutlineColor(isValid and 0 or 255, isValid and 255 or 0, 0, 255)
    SetEntityDrawOutline(preview, hasSurface)
end

local function createPlacementButtons()
    local buttons = rageMenu.InstructionalButton.New()

    buttons:Add(i18nU('place'), INPUT_ATTACK)
    buttons:Add(i18nU('cancel'), INPUT_FRONTEND_CANCEL)
    buttons:Refresh()
    buttons:Visible(true)

    return buttons
end

local function pickWallTarget(preview, buttons)
    while true do
        if CPlayer().Dead then
            return nil
        end

        buttons:Draw()
        SetMouseCursorActiveThisFrame()
        DisableAllControlActions(0)

        for i = 1, #PLACEMENT_MOVEMENT_CONTROLS do
            EnableControlAction(0, PLACEMENT_MOVEMENT_CONTROLS[i], true)
        end

        local hasSurface, isValid, coords, normal, heading = aimAtWall()
        updatePreview(preview, hasSurface, isValid, coords, heading)

        if isValid and IsDisabledControlJustReleased(0, INPUT_ATTACK) then
            return coords, normal, heading
        end

        if IsDisabledControlJustReleased(0, INPUT_FRONTEND_CANCEL) then
            return nil
        end

        Wait(0)
    end
end

local function getStandCoords(ped, coords, normal)
    local flat = glm.normalize(vec3(normal.x, normal.y, 0.0))
    local side = vec3(-flat.y, flat.x, 0.0)
    local pedZ = GetEntityCoords(ped).z
    local front = 0.0

    for i = 1, #STAND_PROBE_HEIGHTS do
        for j = 1, #STAND_PROBE_SIDES do
            local probeEnd = vec3(coords.x, coords.y, pedZ + STAND_PROBE_HEIGHTS[i]) + side * STAND_PROBE_SIDES[j]
            local probeStart = probeEnd + flat * STAND_PROBE_REACH

            local shapeTestHandle = StartExpensiveSynchronousShapeTestLosProbe(
                probeStart.x, probeStart.y, probeStart.z,
                probeEnd.x, probeEnd.y, probeEnd.z,
                SHAPE_TEST_FLAGS, ped, SHAPE_TEST_OPTIONS
            )

            local status, hit, hitCoords = GetShapeTestResult(shapeTestHandle)
            if status == 2 and hit and hit ~= 0 then
                front = math.max(front, glm.dot(hitCoords - coords, flat))
            end
        end
    end

    local stand = coords + flat * (front + STAND_DISTANCE)

    return vec3(stand.x, stand.y, pedZ)
end

local function walkToWall(ped, standCoords, facing)
    local jammerCfg = CFG.Jammer

    TaskGoStraightToCoord(ped, standCoords.x, standCoords.y, GetEntityCoords(ped).z, jammerCfg.ApproachSpeed, jammerCfg.ApproachTimeout, facing, 0.0)

    local deadline = GetGameTimer() + jammerCfg.ApproachTimeout

    while canKeepActing() do
        local pedCoords = GetEntityCoords(ped)

        if #(vec2(pedCoords.x, pedCoords.y) - vec2(standCoords.x, standCoords.y)) <= jammerCfg.ApproachReachedDistance then
            ClearPedTasks(ped)
            return true
        end

        if GetGameTimer() > deadline then
            return false
        end

        Wait(50)
    end

    return false
end

local function slideToSpot(ped, standCoords, facing)
    TaskPedSlideToCoord(ped, standCoords.x, standCoords.y, GetEntityCoords(ped).z, facing, SLIDE_SPEED)

    local deadline = GetGameTimer() + SLIDE_TIMEOUT

    while canKeepActing() and GetGameTimer() < deadline do
        local pedCoords = GetEntityCoords(ped)
        local headingDelta = math.abs((GetEntityHeading(ped) - facing + 180.0) % 360.0 - 180.0)

        if #(vec2(pedCoords.x, pedCoords.y) - vec2(standCoords.x, standCoords.y)) <= SLIDE_REACHED_DISTANCE and headingDelta <= SLIDE_REACHED_HEADING then
            break
        end

        Wait(0)
    end

    ClearPedTasks(ped)
    ForcePedMotionState(ped, `MotionState_Idle`, false, 0, false)

    return canKeepActing()
end

local function playPlacementAnim(ped)
    local freeDict = GAME.RequestAnimDict(PLACE_ANIM_DICT)
    TaskPlayAnim(ped, PLACE_ANIM_DICT, PLACE_ANIM, 4.0, -4.0, PLACE_ANIM_DURATION, PLACE_ANIM_FLAGS, 0.0, false, false, false)
    freeDict()

    return PLACE_ANIM_DURATION
end

local function placeJammer(coords, normal, heading)
    local ped = CPlayer().Ped
    local standCoords = getStandCoords(ped, coords, normal)
    local facing = GetHeadingFromVector_2d(-normal.x, -normal.y)

    if not walkToWall(ped, standCoords, facing) or not slideToSpot(ped, standCoords, facing) then
        ClearPedTasks(ped)
        return false
    end

    SetEntityHeading(ped, facing)

    local animDuration = playPlacementAnim(ped)
    local progressBar = SEED.Classes.ProgressBar(i18n('jammer_place'), animDuration, { cancelable = true })
    if not progressBar then
        ClearPedTasks(ped)
        return false
    end

    local completed = waitForJammerAction(progressBar, animDuration)
    progressBar:Cancel()
    ClearPedTasks(ped)
    if not completed then
        return false
    end

    m:EmitServerCb('jammer:place', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
        end
    end, coords, normal, heading)

    return true
end

m:OnNet('jammer:startPlacement', function()
    if isPlacing or isDestroying then
        return
    end

    if CPlayer().Dead or m.IsPlayerCuffed() then
        m:EmitServer('jammer:cancelPlacement')
        return
    end

    inventory.CloseInventory()

    local preview, freeModel = createPreview(CFG.Jammer.Model)
    local buttons = createPlacementButtons()

    isPlacing = true
    local coords, normal, heading = pickWallTarget(preview, buttons)

    buttons:Destroy()
    SetEntityDrawOutline(preview, false)
    SetEntityDrawOutlineColor(255, 0, 255, 255)
    GAME.DeleteEntity(preview)
    freeModel()

    if not coords or not placeJammer(coords, normal, heading) then
        m:EmitServer('jammer:cancelPlacement')
    end
    isPlacing = false
end)

local function playTamperAnim(ped)
    local freeDict = GAME.RequestAnimDict(TAMPER_ANIM_DICT)

    TaskPlayAnim(ped, TAMPER_ANIM_DICT, TAMPER_ANIM, 1.0, 1.0, -1, 49, 0.0, false, false, false)
    freeDict()
end

local function destroyJammer(entity)
    if isDestroying or isPlacing or not canKeepActing() or not DoesEntityExist(entity) then
        return
    end

    if SEED.Classes.ProgressBar.Current then
        return
    end

    local ped = CPlayer().Ped
    local networkId = NetworkGetNetworkIdFromEntity(entity)

    isDestroying = true

    local started = promise.new()
    m:EmitServerCb('jammer:startDestroy', function(errorCode, duration)
        started:resolve({ errorCode = errorCode, duration = duration })
    end, networkId)

    local result = Citizen.Await(started)
    if result.errorCode then
        isDestroying = false
        GAME.Notification(m.GetErrorMessage(result.errorCode))
        return
    end

    if not canKeepActing() or not DoesEntityExist(entity) then
        m:EmitServer('jammer:cancelDestroy')
        isDestroying = false
        return
    end

    local progressBar = SEED.Classes.ProgressBar(i18n('jammer_destroying'), result.duration, { cancelable = true })
    if not progressBar then
        m:EmitServer('jammer:cancelDestroy')
        isDestroying = false
        return
    end

    playTamperAnim(ped)

    local completed = waitForJammerAction(progressBar, result.duration, function()
        return DoesEntityExist(entity) and #(GetEntityCoords(entity) - CPlayer().Coords) <= CFG.Jammer.MaxDestroyDistance
    end)

    progressBar:Cancel()
    ClearPedTasks(ped)

    if not completed then
        m:EmitServer('jammer:cancelDestroy')
        isDestroying = false
        GAME.Notification(i18n('jammer_destroy_cancelled'))
        return
    end

    m:EmitServerCb('jammer:destroy', function(errorCode)
        isDestroying = false
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
        end
    end, networkId)
end

local function reportJammerShot(entity)
    if not DoesEntityExist(entity) or ujoaat(GetEntityModel(entity)) ~= ujoaat(CFG.Jammer.Model) then
        return
    end

    local now = GetGameTimer()
    if now - lastShotReportAt < SHOT_REPORT_INTERVAL then
        return
    end

    lastShotReportAt = now
    m:EmitServer('jammer:shot', NetworkGetNetworkIdFromEntity(entity))
end

AddEventHandler('entityDamaged', function(victim, culprit)
    if culprit ~= CPlayer().Ped then
        return
    end

    reportJammerShot(victim)
end)

local function isJammerBroken(entity)
    return Entity(entity).state[BROKEN_STATE] == true
end

local function getFrontFace(model)
    local min, max = GetModelDimensions(model)
    local radians = math.rad(CFG.Jammer.HeadingOffset)
    local dx, dy = math.sin(radians), math.cos(radians)
    local depth = (dx >= 0.0 and max.x or min.x) * dx + (dy >= 0.0 and max.y or min.y) * dy

    return dx * depth, dy * depth
end

local brokenEffects = {}

local function playBrokenEffects(netId)
    local freeAsset = GAME.RequestNamedPtfxAsset(BROKEN_FX_ASSET)
    local entity, smoke, frontX, frontY = nil, nil, 0.0, 0.0

    while NetworkDoesEntityExistWithNetworkId(netId) do
        local current = NetworkGetEntityFromNetworkId(netId)
        if not isJammerBroken(current) then
            break
        end

        UseParticleFxAsset(BROKEN_FX_ASSET)

        if current ~= entity then
            if smoke then
                StopParticleFxLooped(smoke, false)
            end

            entity = current
            frontX, frontY = getFrontFace(GetEntityModel(entity))
            smoke = StartParticleFxLoopedOnEntity(BROKEN_SMOKE_FX, entity, frontX, frontY, BROKEN_SMOKE_HEIGHT, 0.0, 0.0, 0.0, 1.0, false, false, false)
        end

        StartParticleFxNonLoopedOnEntity(BROKEN_SPARK_FX, current, frontX, frontY, BROKEN_SPARK_HEIGHT, 0.0, 0.0, 0.0, 1.0, false, false, false)
        Wait(math.random(BROKEN_SPARK_MIN_INTERVAL, BROKEN_SPARK_MAX_INTERVAL))
    end

    if smoke then
        StopParticleFxLooped(smoke, false)
    end

    freeAsset()
end

AddStateBagChangeHandler(BROKEN_STATE, nil, function(bagName, _, value)
    if not value then
        return
    end

    local netId = SEED.GetEntityNetIdFromStateBagName(bagName)
    if netId == 0 or brokenEffects[netId] then
        return
    end

    brokenEffects[netId] = true

    m:Thread(function()
        local deadline = GetGameTimer() + BROKEN_ENTITY_TIMEOUT

        while not NetworkDoesEntityExistWithNetworkId(netId) and GetGameTimer() <= deadline do
            Wait(100)
        end

        if NetworkDoesEntityExistWithNetworkId(netId) then
            playBrokenEffects(netId)
        end

        brokenEffects[netId] = nil
    end)
end)

local function getJammerSoundEntity(zoneId)
    local networkId = jammerNetworkIds[zoneId]
    if not networkId or damagedZones[zoneId] or not NetworkDoesEntityExistWithNetworkId(networkId) then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(networkId)
    if IsEntityDead(entity) or HasObjectBeenBroken(entity, 0) then
        damagedZones[zoneId] = true
        return nil
    end

    return entity
end

local function runJammerSoundWatchLoop(generation)
    m:Thread(function()
        while jamGeneration == generation do
            for zoneId in pairs(jammerNetworkIds) do
                if not getJammerSoundEntity(zoneId) and jammerSoundZone == zoneId then
                    stopJammerSound()
                end
            end
            Wait(100)
        end
    end)
end

local function getClosestJammerCoords()
    local playerCoords = CPlayer().Coords
    local closestCoords, closestDistance, closestId, closestEntity

    for id, coords in pairs(jammedZones) do
        local distance = #(coords - playerCoords)
        local entity = getJammerSoundEntity(id)

        if entity and (not closestDistance or distance < closestDistance) then
            closestCoords, closestDistance = coords, distance
            closestId = id
            closestEntity = entity
        end
    end

    return closestCoords, closestId, closestEntity
end

local function runJammingLoop(generation)
    m:Thread(function()
        local soundCfg = CFG.Jammer.Sound

        while jamGeneration == generation do
            if phone then
                phone.ToggleDisabled(true)
            end

            local coords, zoneId, entity = getClosestJammerCoords()
            stopJammerSound()

            if coords and #(coords - CPlayer().Coords) <= soundCfg.range then
                jammerSoundId = GetSoundId()
                jammerSoundZone = zoneId
                PlaySoundFromEntity(jammerSoundId, soundCfg.name, entity, soundCfg.soundSet, false, 0)
            end

            Wait(soundCfg.interval)
        end
    end)
end

local function refreshJamming()
    local state = next(jammedZones) ~= nil
    if isJammed == state then
        return
    end

    isJammed = state
    jamGeneration = jamGeneration + 1
    if not state then
        stopJammerSound()
    end

    voice.SetRadioJammed(state)

    if phone then
        phone.SetServiceBars(state and 0 or false)

        if state then
            if phone.IsOpen() then
                phone.ToggleOpen(false)
            end

            phone.ToggleDisabled(true)
        elseif not m.IsPlayerCuffed() and not CPlayer().Dead then
            phone.ToggleDisabled(false)
        end
    end

    if state then
        runJammingLoop(jamGeneration)
        runJammerSoundWatchLoop(jamGeneration)
    end
end

netEventMod:On('netEventReplicatedCreated', function(netEvent)
    local prefix = NET_EVENT_PREFIX
    if netEvent.id:sub(1, #prefix) ~= prefix then
        return
    end

    netEvent:on('subscribed', function()
        jammedZones[netEvent.id] = netEvent.coords
        jammerNetworkIds[netEvent.id] = netEvent.data.networkId
        refreshJamming()
    end)

    local function leaveZone()
        jammedZones[netEvent.id] = nil
        jammerNetworkIds[netEvent.id] = nil
        damagedZones[netEvent.id] = nil
        if jammerSoundZone == netEvent.id then
            stopJammerSound()
        end
        refreshJamming()
    end

    netEvent:on('unsubscribed', leaveZone)
    netEvent:on('destroyed', leaveZone)
end)

m:OnStop(stopJammerSound)

m:OnStart(function()
    target.Model(CFG.Jammer.Model, { distance = TARGET_DISTANCE })
        :AddOption(i18nU('jammer_destroy'), 'wrench')
        :ShowWhen(function(ctx)
            return not CPlayer().InVehicle and not isJammerBroken(ctx.entity)
        end)
        :UnlockWhen(function()
            return not isDestroying, i18n('jammer_destroy_in_progress')
        end)
        :on('select', function(ctx)
            destroyJammer(ctx.entity)
        end)
end)
