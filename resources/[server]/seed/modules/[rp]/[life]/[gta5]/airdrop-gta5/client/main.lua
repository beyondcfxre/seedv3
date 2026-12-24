--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("airdrop-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")

local netEvents = Modules.Get("net-event")

local inventory = Modules.Get("inventory")

local ui = Modules.Get("ui")

local PILOT_MODEL <const> = `s_m_y_pilot_01`
local SEARCH_ANIM_DICT <const> = "amb@prop_human_bum_bin@base"
local STAGE_NEAR <const> = 1
local STAGE_INSIDE <const> = 2
local MISSION_CARD_MS <const> = 5000
local MISSION_APPROACH <const> = 1
local MISSION_OVER_ZONE <const> = 2
local MISSION_DESCENT <const> = 3
local MISSION_LANDED <const> = 4
local MISSION_CARDS <const> = {
    [MISSION_APPROACH] = { step = 1, objective = "airdrop_approach_subtitle" },
    [MISSION_OVER_ZONE] = { step = 1, objective = "airdrop_enter_subtitle" },
    [MISSION_DESCENT] = { step = 2, objective = "airdrop_drop_subtitle" },
    [MISSION_LANDED] = { step = 3, objective = "airdrop_landed_subtitle" },
}

local current

local function removePlane(event)
    local plane <const> = event.plane

    if not plane then
        return
    end

    event.plane = nil
    GAME.DeleteEntity(plane.pilot)
    GAME.DeleteEntity(plane.vehicle)
end

local function removePlaneBlip(event)
    if event.planeBlip then
        event.planeBlip:Remove()
        event.planeBlip = nil
    end
end

local function removeCrate(event)
    local crate <const> = event.crate

    if not crate then
        return
    end

    event.crate = nil

    if crate.zone then
        crate.zone:Destroy()
    end

    if crate.flare then
        StopParticleFxLooped(crate.flare, false)
    end

    if crate.trail then
        StopParticleFxLooped(crate.trail, false)
    end

    if crate.parachute then
        GAME.DeleteEntity(crate.parachute)
    end

    GAME.DeleteEntity(crate.entity)
end

local freeSearchAnimDict

local function stopCrateSearch()
    if not freeSearchAnimDict then
        return
    end

    ClearPedTasks(CPlayer().Ped)

    freeSearchAnimDict()
    freeSearchAnimDict = nil
end

local function startCrateSearch(crate)
    stopCrateSearch()

    freeSearchAnimDict = GAME.RequestAnimDict(SEARCH_ANIM_DICT)

    GAME.StartPedSequenceTask(CPlayer().Ped, function(sequenceId)
        TaskTurnPedToFaceEntity(sequenceId, crate.entity, 600)
        TaskPlayAnim(sequenceId, SEARCH_ANIM_DICT, "base", 8.0, -8.0, -1, 1)
    end)
end

local function clearMissionCard(event)
    if event.missionCardUntil and GetGameTimer() < event.missionCardUntil then
        GAME.ClearMissionText()
    end

    event.missionCardUntil = nil
end

local function clearEvent()
    local event <const> = current
    if not event then
        return
    end

    current = nil
    if event.blip then
        event.blip:Remove()
    end

    clearMissionCard(event)
    stopCrateSearch()

    removePlane(event)
    removePlaneBlip(event)
    removeCrate(event)

    netEvents.NetEvent.List[event.netEvent:GetId()] = nil
end

local function createZoneBlip(center, radius)
    return GAME.RegisterBlip(vec3(center.x, center.y, 0.0), true)
        :SetRadius(radius)
        :SetColour(1)
        :SetAlpha(110)
        :SetDisplay(8)
        :SetAsShortRange(false)
        :SetFlashes(true)
    :Init()
end

local function spawnPlane(event, position)
    local planeModel <const> = GetHashKey(event.models.plane)
    if not IsModelInCdimage(planeModel) then
        event.planeUnavailable = true
        return
    end

    local freePlane <const> = GAME.RequestModel(planeModel)
    local freePilot <const> = GAME.RequestModel(PILOT_MODEL)

    if current == event and not event.plane then
        local vehicle <const> = CreateVehicle(planeModel, position.x, position.y, position.z, event.heading, false, false)

        if vehicle == 0 then
            event.planeUnavailable = true
        else
            SetEntityAsMissionEntity(vehicle, true, true)
            SetEntityLodDist(vehicle, 0xFFFF)
            SetEntityInvincible(vehicle, true)
            SetEntityCollision(vehicle, false, false)
            SetVehicleEngineOn(vehicle, true, true, false)
            SetVehicleLights(vehicle, 2)
            ControlLandingGear(vehicle, 3)

            local pilot <const> = CreatePedInsideVehicle(vehicle, 0, PILOT_MODEL, -1, false, false)

            SetEntityAsMissionEntity(pilot, true, true)
            SetEntityInvincible(pilot, true)
            SetBlockingOfNonTemporaryEvents(pilot, true)

            event.plane = { vehicle = vehicle, pilot = pilot }
        end
    end

    freePlane()
    freePilot()
end

local function updatePlane(event, elapsed, playerCoords)
    local path <const> = event.path
    if elapsed >= path.flightMs then
        removePlane(event)
        return false
    end

    local position <const> = m.GetPlanePosition(path, elapsed)
    local distance <const> = #(playerCoords - position)
    local plane <const> = event.plane

    if not plane then
        if distance < 1800.0 and not event.planeUnavailable then
            spawnPlane(event, position)
        end

        return event.plane ~= nil
    end

    if distance > 2300.0 then
        removePlane(event)
        return false
    end

    SetEntityCoordsNoOffset(plane.vehicle, position.x, position.y, position.z, false, false, false)
    SetEntityRotation(plane.vehicle, 0.0, 0.0, event.heading, rageE.EulerRotOrder.YXZ, true)
    SetEntityVelocity(plane.vehicle, path.dx * path.speed, path.dy * path.speed, 0.0)

    return true
end

local function spawnCrate(event, position)
    local crateModel <const> = GetHashKey(event.models.crate)
    if not IsModelInCdimage(crateModel) then
        event.crateUnavailable = true
        return
    end

    local freeCrate <const> = GAME.RequestModel(crateModel)
    if current == event and not event.crate then
        local entity <const> = CreateObjectNoOffset(crateModel, position.x, position.y, position.z, false, false, false)
        SetEntityAsMissionEntity(entity, true, true)
        SetEntityLodDist(entity, 1000)
        SetEntityCollision(entity, false, false)
        FreezeEntityPosition(entity, true)

        local minimum <const> = GetModelDimensions(crateModel)
        event.crate = { entity = entity, baseOffset = -minimum.z }
    end

    freeCrate()
end

local function spawnParachute(event, crate)
    local parachuteModel <const> = GetHashKey(event.models.parachute)
    if not IsModelInCdimage(parachuteModel) then
        crate.parachuteUnavailable = true

        return
    end

    local freeParachute <const> = GAME.RequestModel(parachuteModel)
    if current == event and event.crate == crate and not crate.parachute then
        local coords <const> = GetEntityCoords(crate.entity)
        local parachute <const> = CreateObjectNoOffset(parachuteModel, coords.x, coords.y, coords.z + 0.1, false, false, false)

        SetEntityAsMissionEntity(parachute, true, true)
        SetEntityLodDist(parachute, 1000)
        SetEntityCollision(parachute, false, false)
        AttachEntityToEntity(parachute, crate.entity, 0, 0.0, 0.0, 0.1, 0.0, 0.0, 0.0, false, false, false, false, 2, true)

        crate.parachute = parachute
    end

    freeParachute()
end

local function releaseParachute(crate)
    local parachute <const> = crate.parachute
    if not parachute then
        return
    end

    crate.parachute = nil
    DetachEntity(parachute, true, false)
    SetEntityAlpha(parachute, 120, false)

    SEED.SetTimeout(1500, function()
        GAME.DeleteEntity(parachute)
    end)
end

local function openCrate(event)
    m:EmitServerCb("open", function(errorCode, inventoryId)
        if errorCode then
            GAME.Notification(i18n(m.ErrorsMessage[errorCode] or "generic_error"))

            return
        end

        local crate <const> = event.crate
        if crate then
            startCrateSearch(crate)
        end

        inventory.OpenInventory({
            target = {
                id = inventoryId,
                name = i18n("airdrop_crate"),
            },
            hooks = {
                ["removeTargetItem"] = function(data, cb)
                    m:EmitServer("takeItem", event.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["dropTargetItem"] = function(data, cb)
                    m:EmitServer("dropItem", event.id, data.name, data.amount, data.uniqueId, data.fromSlot)
                    cb()
                end,
                ["closed"] = function()
                    stopCrateSearch()
                    m:EmitServer("close", event.id)
                end,
            },
        })
    end, event.id)
end

local function ensurePrompt(event, crate)
    if crate.zone or event.emptied then
        return
    end

    crate.zone = target.Circle({ coords = GetEntityCoords(crate.entity), radius = event.reach, z = { -2.0, 2.5 } }, { mode = "prompt" })
    crate.zone:AddOption(i18n("airdrop_open"), "package-open"):on("select", function()
        openCrate(event)
    end)
end

local function useCoreParticles()
    GAME.RequestNamedPtfxAsset("core")
    UseParticleFxAsset("core")
end

local function ensureFlare(crate)
    if crate.flare then
        return
    end

    local coords <const> = GetEntityCoords(crate.entity)
    useCoreParticles()

    crate.flare = StartParticleFxLoopedAtCoord("exp_grd_flare", coords.x, coords.y, coords.z + 0.4, 0.0, 0.0, 0.0, 2.5, false, false, false, false)
    SetParticleFxLoopedColour(crate.flare, 1.0, 0.1, 0.1, false)
end

local function startTrail(crate)
    useCoreParticles()

    crate.trail = StartParticleFxLoopedOnEntity("exp_grd_flare", crate.entity, 0.0, 0.0, 0.4, 0.0, 0.0, 0.0, 1.2, false, false, false)
    SetParticleFxLoopedColour(crate.trail, 1.0, 0.2, 0.1, false)
end

local function landCrate(event, crate, fresh, distance)
    crate.landed = true

    if crate.trail then
        StopParticleFxLooped(crate.trail, false)
        crate.trail = nil
    end

    SetEntityRotation(crate.entity, 0.0, 0.0, event.crateHeading, rageE.EulerRotOrder.YXZ, true)
    SetEntityCollision(crate.entity, true, true)

    releaseParachute(crate)

    if fresh then
        local coords <const> = GetEntityCoords(crate.entity)

        useCoreParticles()
        StartParticleFxNonLoopedAtCoord("ent_dst_concrete_large", coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 2.0, false, false, false)

        if distance < 80.0 then
            ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 0.03)
        end
    end
end

local function updateCrate(event, now, playerCoords)
    local drop <const> = event.drop

    if drop.groundZ then
        local seconds <const> = math.min((now - drop.lastBlendAt) / 1000.0, event.crate and 0.05 or 1.0)

        drop.landingZ = drop.landingZ + (drop.groundZ - drop.landingZ) * math.min(1.0, seconds * 3.0)
    end

    drop.lastBlendAt = now

    local dropElapsed <const> = now - drop.localStart
    local landed <const> = dropElapsed >= drop.descentMs
    local position <const>, roll <const>, pitch <const> = m.GetCrateTransform(drop.release, vec3(drop.landing.x, drop.landing.y, drop.landingZ), dropElapsed, drop.descentMs)
    local distance <const> = #(playerCoords - position)
    local viewDistance <const> = landed and 200.0 or 700.0
    local settled <const> = drop.groundZ ~= nil and math.abs(drop.groundZ - drop.landingZ) < 0.02
    local crate = event.crate

    if not crate then
        if distance < viewDistance and not event.crateUnavailable and (not landed or drop.groundZ) then
            spawnCrate(event, position)
        end

        return event.crate ~= nil and not landed
    end

    if distance > viewDistance * 1.3 then
        removeCrate(event)

        return false
    end

    if not landed then
        SetEntityCoordsNoOffset(crate.entity, position.x, position.y, position.z + crate.baseOffset, false, false, false)
        SetEntityRotation(crate.entity, pitch, roll, event.crateHeading, rageE.EulerRotOrder.YXZ, true)

        if not crate.trail then
            startTrail(crate)
        end

        if dropElapsed >= 1200 and not crate.parachute and not crate.parachuteUnavailable then
            spawnParachute(event, crate)
        end

        return true
    end

    if crate.placedZ ~= position.z then
        crate.placedZ = position.z

        SetEntityCoordsNoOffset(crate.entity, position.x, position.y, position.z + crate.baseOffset, false, false, false)
    end

    if not crate.landed then
        landCrate(event, crate, dropElapsed - drop.descentMs < 2000, distance)
    end

    if settled and not event.emptied then
        ensureFlare(crate)

        if dropElapsed >= drop.descentMs + 1000 then
            ensurePrompt(event, crate)
        end
    end

    return drop.groundZ ~= nil and not settled
end

local function applyDrop(event, release, landing, descentMs, elapsedMs)
    if event.drop then
        return false
    end

    event.drop = {
        release = release,
        landing = landing,
        landingZ = landing.z,
        descentMs = descentMs,
        localStart = GetGameTimer() - elapsedMs,
        nextProbeAt = 0,
        lastBlendAt = GetGameTimer(),
        landedAnnounced = elapsedMs >= descentMs,
    }

    return true
end

local function probeGround(event, now, playerCoords)
    local drop <const> = event.drop
    local landing <const> = drop.landing

    if now < drop.nextProbeAt or #(vec2(playerCoords.x, playerCoords.y) - vec2(landing.x, landing.y)) > 1500.0 then
        return
    end

    drop.nextProbeAt = now + 250

    local crate <const> = event.crate
    local solid <const> = crate ~= nil and crate.landed

    RequestCollisionAtCoord(landing.x, landing.y, landing.z)

    if solid then
        SetEntityCollision(crate.entity, false, false)
    end

    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(landing.x, landing.y, landing.z + 60.0, false)

    if solid then
        SetEntityCollision(crate.entity, true, true)
    end

    if found then
        drop.groundZ = groundZ
    end
end

local function isInZone(event, playerCoords)
    return #(vec2(playerCoords.x, playerCoords.y) - vec2(event.center.x, event.center.y)) <= event.radius
end

local function getPlaneOffset(event, elapsed)
    local position <const> = m.GetPlanePosition(event.path, elapsed)
    return (position.x - event.center.x) * event.path.dx + (position.y - event.center.y) * event.path.dy
end

local function getPlaneStage(event, elapsed)
    local offset <const> = getPlaneOffset(event, elapsed)
    if math.abs(offset) <= event.radius then
        return STAGE_INSIDE
    end

    if offset < 0.0 and offset >= -(event.radius + 1000.0) then
        return STAGE_NEAR
    end

    return 0
end

local function announceAirdrop(event)
    GAME.ChoiceNotification(i18n("airdrop_incoming_title"), i18n("airdrop_notification_subject"), i18n("airdrop_notification_text"), "DIA_SHOP", nil, function()
        SetNewWaypoint(event.center.x, event.center.y)
    end, nil, i18n("airdrop_set_gps"), nil, 15 * 1000)

    SEED.PlayUiSound("notify")
end

local function announceApproach()
    PlaySoundFrontend(-1, "Oneshot_Final", "MP_MISSION_COUNTDOWN_SOUNDSET", true)
    ui.ShowSplash(i18n("airdrop_approach_title"), i18n("airdrop_approach_subtitle"), 6000)
end

local function announceEntry()
    ui.ShowSplash(i18n("airdrop_enter_title"), i18n("airdrop_enter_subtitle"), 6000)
end

local function announceRelease()
    PlaySoundFrontend(-1, "LOOSE_MATCH", "HUD_MINI_GAME_SOUNDSET", true)
    ui.ShowSplash(i18n("airdrop_drop_title"), i18n("airdrop_drop_subtitle"), 6000)
end

local function announceLanding()
    PlaySoundFrontend(-1, "CONFIRM_BEEP", "HUD_MINI_GAME_SOUNDSET", true)
    ui.ShowSplash(i18n("airdrop_landed_title"), i18n("airdrop_landed_subtitle"), 6000)
end

local function checkPlane(event, elapsed, playerCoords)
    local stage <const> = getPlaneStage(event, elapsed)
    if stage <= event.planeStage or not isInZone(event, playerCoords) then
        return
    end

    event.planeStage = stage

    if stage == STAGE_INSIDE then
        announceEntry()
    else
        announceApproach()
    end
end

local function checkLanding(event, now, playerCoords)
    local drop <const> = event.drop
    if not drop or drop.landedAnnounced or now - drop.localStart < drop.descentMs then
        return
    end

    drop.landedAnnounced = true

    if isInZone(event, playerCoords) then
        announceLanding()
    end
end

local function getMissionState(event, now, elapsed)
    local drop <const> = event.drop
    if drop then
        return now - drop.localStart >= drop.descentMs and MISSION_LANDED or MISSION_DESCENT
    end

    return getPlaneStage(event, elapsed) == STAGE_INSIDE and MISSION_OVER_ZONE or MISSION_APPROACH
end

local function updateMissionCard(event, now, elapsed, playerCoords)
    local state <const> = not event.emptied and isInZone(event, playerCoords) and getMissionState(event, now, elapsed) or nil
    if state == event.missionState then
        return
    end

    event.missionState = state

    if state then
        local card <const> = MISSION_CARDS[state]
        event.missionCardUntil = now + MISSION_CARD_MS
        GAME.MissionText(i18n(card.objective), MISSION_CARD_MS, { i18n("airdrop_step_plane"), i18n("airdrop_step_descent"), i18n("airdrop_step_find") }, card.step)
    else
        clearMissionCard(event)
    end
end

local function isInsideMap(position)
    local bounds <const> = m.MapBounds
    return position.x >= bounds.minX and position.x <= bounds.maxX and position.y >= bounds.minY and position.y <= bounds.maxY
end

local function updatePlaneBlip(event, now, elapsed)
    if now < event.nextBlipAt then
        return
    end

    event.nextBlipAt = now + event.blipRefreshMs

    local position <const> = m.GetPlanePosition(event.path, elapsed)
    if elapsed >= event.path.flightMs or not isInsideMap(position) then
        removePlaneBlip(event)
        return
    end

    if event.planeBlip then
        event.planeBlip:SetCoords(position)
    else
        local blip <const> = GAME.RegisterBlip(position)

        blip:SetSprite(307)
        blip:SetColour(1)
        blip:SetScale(1.0)
        blip:SetName(i18n("airdrop_plane_blip"))
        blip:SetAsShortRange(false)
        blip:SetFlashes(true)
        blip:Init()

        ShowHeadingIndicatorOnBlip(blip.Handle, true)
        event.planeBlip = blip
    end

    SetBlipRotation(event.planeBlip.Handle, math.ceil(event.heading))
    event.planeBlip:Pulse()
end

local function run(event)
    while current == event do
        local now <const> = GetGameTimer()
        local elapsed <const> = now - event.localStart
        local playerCoords <const> = CPlayer().Coords
        local busy = updatePlane(event, elapsed, playerCoords)

        updatePlaneBlip(event, now, elapsed)
        checkPlane(event, elapsed, playerCoords)
        checkLanding(event, now, playerCoords)
        updateMissionCard(event, now, elapsed, playerCoords)

        if event.drop and not event.drop.groundZ then
            probeGround(event, now, playerCoords)
        end

        if event.drop and updateCrate(event, now, playerCoords) then
            busy = true
        end

        Wait(busy and 0 or 500)
    end
end

m:OnNet("started", function(id, centerX, centerY, radius, heading, speed, altitude, before, flightMs, elapsedMs, phase)
    clearEvent()

    local center <const> = vec3(centerX, centerY, 0.0)
    local event <const> = {
        id = id,
        path = m.MakeFlightPath(centerX, centerY, heading, speed, altitude, before, flightMs),
        heading = heading % 360.0,
        crateHeading = (id * 37) % 360 + 0.0,
        models = { plane = CFG.PlaneModel, crate = CFG.CrateModel, parachute = CFG.ParachuteModel },
        reach = CFG.InteractDistance,
        center = center,
        radius = radius,
        localStart = GetGameTimer() - elapsedMs,
        nextBlipAt = 0,
        blipRefreshMs = CFG.PlaneBlipRefresh * 1000,
        planeStage = 0,
        emptied = phase == m.Phase.EMPTIED,
        netEvent = netEvents.NetEvent(m.NetEventId(id), center, 0, {}, radius + m.SYNC_MARGIN),
    }

    current = event

    if not event.emptied then
        event.blip = createZoneBlip(event.center, event.radius)
    end

    if elapsedMs < 5000 then
        announceAirdrop(event)
    else
        event.planeStage = getPlaneStage(event, elapsedMs)
    end

    m:Thread(function()
        run(event)
    end)
end)

netEvents:OnNet("airdrop:dropped", function(id, landingX, landingY, landingZ, dropMs, descentMs, elapsedMs, emptied)
    local event <const> = current
    if not event or event.id ~= id then
        return
    end

    if applyDrop(event, m.GetPlanePosition(event.path, dropMs), vec3(landingX, landingY, landingZ), descentMs, elapsedMs) and elapsedMs < 1000 and isInZone(event, CPlayer().Coords) then
        announceRelease()
    end

    if emptied then
        event.emptied = true

        if event.blip then
            event.blip:Remove()
            event.blip = nil
        end
    end
end)

m:OnNet("emptied", function(id)
    local event <const> = current
    if not event or event.id ~= id then
        return
    end

    event.emptied = true

    if event.blip then
        event.blip:Remove()
        event.blip = nil
    end

    local crate <const> = event.crate
    if crate then
        if crate.zone then
            crate.zone:Destroy()
            crate.zone = nil
        end

        if crate.flare then
            StopParticleFxLooped(crate.flare, false)
            crate.flare = nil
        end
    end

    if isInZone(event, CPlayer().Coords) then
        PlaySoundFrontend(-1, "TIMER_STOP", "HUD_MINI_GAME_SOUNDSET", true)
        GAME.Notification(i18n("airdrop_emptied"))
    end
end)

m:OnNet("ended", function(id, reason)
    if not current or current.id ~= id then
        return
    end

    clearEvent()

    if reason == m.EndReason.EXPIRED then
        PlaySoundFrontend(-1, "LOSER", "HUD_AWARDS", true)
        GAME.Notification(i18n("airdrop_expired"))
    elseif reason == m.EndReason.STOPPED then
        PlaySoundFrontend(-1, "CANCEL", "HUD_FREEMODE_SOUNDSET", true)
        GAME.Notification(i18n("airdrop_stopped"))
    end
end)

m:OnNet("forceClose", function(inventoryId)
    inventory.CloseInventory(inventoryId)
end)

m:OnStop(clearEvent)