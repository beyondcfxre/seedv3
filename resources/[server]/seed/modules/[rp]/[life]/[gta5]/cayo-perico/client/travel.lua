--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("cayo-perico")
local CFG = m:CFG()

local ui = Modules.Get('ui')

local paymentGateway = Modules.Get('payment-gateway-gta5')

local audio = Modules.Get('audio')

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local ERRORS <const> = {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_money'
}

local travelingNpcs = {}
local camsByPlaneModel = {}

local TO_ISLAND_TIPS <const> = {
    { image = "pesos", title = i18n("pesos"), description = i18n("cayo_tip_pesos") },
    { image = "garages", title = i18nU("garages"), description = i18n("cayo_tip_garages") },
}
local FROM_ISLAND_TIPS <const> = {
    { image = "jobs", title = i18n("odd_jobs"), description = i18n("cayo_tip_jobs") },
    { image = "driving_school", title = i18n("layouts.words.driving_school"), description = i18n("cayo_tip_driving_school") },
    { image = "radar", title = i18n("speed_cameras"), description = i18n("cayo_tip_radars") },
}

local travelTips = TO_ISLAND_TIPS

local function getTravelTip()
    local tip = travelTips[math.random(#travelTips)]
    return { title = tip.title, description = tip.description, bgImg = 'cayo-perico/' .. tip.image }
end

local function indexSettings()
    table.wipe(camsByPlaneModel)

    for _, entry in ipairs(CFG.FlightCams or {}) do
        camsByPlaneModel[entry.model] = entry.cams
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

local function getFlightCams(planeModel)
    if camsByPlaneModel[planeModel] then
        return camsByPlaneModel[planeModel]
    end

    local _, defaultCams = next(camsByPlaneModel)
    return defaultCams
end

local function getFlightDestination(flightNode)
    local manager = worldEditorMod.GetNodeManager('flights')
    return manager and flightNode.to and manager:GetNode(flightNode.to) or nil
end

local function getForwardVelocity(entity, speed)
    local forwardVector = GetEntityForwardVector(entity) * speed
    return forwardVector.xy
end

local function setupInitialTravel()
    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    SEED.DoScreenFadeOut(1000)
    Wait(1000)
end

local function setupPlaneAndCamera(planeModel, planeCoords, playerPed, passengerModel)
    local takeoffCoords = planeCoords.takeoff
    local planeHeading = takeoffCoords.w

    audio.CPlayUrlPos("plane_seabelt", ('%s/client/sounds/plane-seabelt.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.6, nil, false, nil, 1.0)

    SetFocusPosAndVel(takeoffCoords.x, takeoffCoords.y, takeoffCoords.z, 0.0, 0.0, 0.0)
    RenderScriptCams(true, false, 0, true, true)

    local plane = GAME.SpawnVehicle(planeModel, takeoffCoords.xyz, planeHeading, false, true)
    SetEntityInvincible(plane, true)
    SetFocusEntity(plane)
    ControlLandingGear(plane, 2)

    local cam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA")
    SetCamCoord(cam, takeoffCoords.x, takeoffCoords.y, takeoffCoords.z)

    local clonePed = ClonePed(playerPed, false, false, true)
    SetEntityCoords(clonePed, takeoffCoords.x, takeoffCoords.y, takeoffCoords.z)
    GAME.TaskWarpPedIntoVehicle(clonePed, plane, 3)

    local driverPed = GAME.SpawnPed(`mp_m_boatstaff_01`, planeCoords, false)
    GAME.TaskWarpPedIntoVehicle(driverPed, plane, -1)
    travelingNpcs[#travelingNpcs + 1] = driverPed

    Wait(0)
    for seatIdx = 1, GetVehicleModelNumberOfSeats(GetHashKey(planeModel)) do
        if IsVehicleSeatFree(plane, seatIdx) and math.random() > 0.15 then
            local travelingNpc = GAME.SpawnPed(passengerModel, planeCoords, false)

            SetPedRandomComponentVariation(travelingNpc, true)

            GAME.TaskWarpPedIntoVehicle(travelingNpc, plane, seatIdx)
            travelingNpcs[#travelingNpcs + 1] = travelingNpc
        end
    end

    AttachCamToEntity(cam, plane, 8.0, -10.0, 5.0, true)
    PointCamAtEntity(cam, plane, -0.7, -0.2, 0.85, true)
    SetCamFov(cam, 80.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)

    Wait(500)
    SEED.DoScreenFadeIn(1000)

    return plane, cam, clonePed, planeHeading
end

local function getRandomCamIdx(cams, ignoreCamIdx)
    local randomCamIdx = math.random(1, #cams)

    if ignoreCamIdx and randomCamIdx == ignoreCamIdx and #cams > 1 then
        return getRandomCamIdx(cams, ignoreCamIdx)
    end

    return randomCamIdx
end

local function playFlightCameras(cam, entities, cams, lastCamIdx, timeLeft)
    local randomCamIdx = getRandomCamIdx(cams, lastCamIdx)
    local camCfg = cams[randomCamIdx]
    local camEntity = entities[camCfg.target]
    local camAttachOffset = camCfg.attachOffset
    local camPointedOffset = camCfg.pointedOffset

    AttachCamToEntity(cam, camEntity, camAttachOffset.x, camAttachOffset.y, camAttachOffset.z, true)
    PointCamAtEntity(cam, camEntity, camPointedOffset.x, camPointedOffset.y, camPointedOffset.z, true)

    if camCfg.fov then
        SetCamFov(cam, camCfg.fov)
    else
        SetCamFov(cam, 70.0)
    end

    local camDurations = CFG.FlightCamDurations
    local minCamDuration = camDurations.min
    local maxCamDuration = math.max(math.min(camDurations.max, timeLeft), minCamDuration)
    local camDuration = math.random(minCamDuration, maxCamDuration)
    Wait(camDuration)

    timeLeft = timeLeft - camDuration
    if timeLeft <= minCamDuration then
        Wait(timeLeft)
        return
    end

    playFlightCameras(cam, entities, cams, randomCamIdx, timeLeft)
end

local function controlPlaneMovement(plane, planeHeading, speed, takeoffTime)
    local forwardVel = getForwardVelocity(plane, speed)

    m:Thread(function()
        local timeoutDrive = GetGameTimer() + takeoffTime + 1000
        SetEntityHeading(plane, planeHeading)

        local planeRot = GetEntityRotation(plane, rageE.EulerRotOrder.YXZ)
        local currentX = 0.0

        while GetGameTimer() < timeoutDrive do
            SetEntityHeading(plane, planeHeading)

            if GetGameTimer() > timeoutDrive - 2000 then
                currentX += 0.04
                SetEntityVelocity(plane, forwardVel.x, forwardVel.y, currentX)
                SetEntityRotation(plane, planeRot.x + currentX, planeRot.y, planeRot.z, rageE.EulerRotOrder.YXZ, true)
            else
                SetEntityVelocity(plane, forwardVel.x, forwardVel.y, 0.0)
            end

            Wait(0)
        end
    end)
end

local function executeTakeoff(takeoffTime, plane, planeHeading)
    audio.CPlayUrlPos("plane_takeoff", ('%s/client/sounds/plane-takeoff.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.6, nil, false, nil, 1.0)
    Wait(0)
    audio.CPlayUrlPos("plane_theme", ('%s/client/sounds/planePart.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.MUSIC, 0.6, nil, false, nil, 1.0)

    controlPlaneMovement(plane, planeHeading, 50.0, takeoffTime)
    Wait(takeoffTime)
    ControlLandingGear(plane, 1)
    SEED.DoScreenFadeOut(2000)
    Wait(2000)
end

local function executeFlight(flightTime, plane, planeCoords, clonePed, cam, planeModel)
    local flightCoords = planeCoords.flight
    GAME.Teleport(plane, flightCoords.xyz)

    local animDict = 'amb@prop_human_seat_chair@male@elbows_on_knees@react_shock'
    local animName = 'left'
    local freeDict = GAME.RequestAnimDict(animDict)

    local pedCloneCoords = GetEntityCoords(clonePed)
    local pedCloneRot = GetEntityRotation(clonePed, rageE.EulerRotOrder.YXZ)

    TaskPlayAnimAdvanced(
        clonePed, animDict, animName,
        pedCloneCoords.x, pedCloneCoords.y, pedCloneCoords.z,
        pedCloneRot.x, pedCloneRot.y, pedCloneRot.z,
        8.0, -8.0, -1, rageE.AnimationFlags.UPPERBODY, 0.4, false, false
    )

    Wait(0)
    SetEntityAnimCurrentTime(clonePed, animDict, animName, 0.5)
    SetEntityAnimSpeed(clonePed, animDict, animName, 0.0)

    audio.CPlayUrlPos("plane_ambiant", ('%s/client/sounds/plane.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.MUSIC, 1, nil, false, nil, 1.0)

    local baseHeading = flightCoords.w
    local baseSpeed = 40.0

    local rollAmplitude = 4.5
    local pitchAmplitude = 3.2
    local yawVariation = 3.0
    local altitudeVariation = 2.0

    m:Thread(function()
        local startTime = GetGameTimer()
        local timeoutDrive = startTime + flightTime + 2000

        local targetRoll = 0.0
        local targetPitch = 0.0
        local targetYaw = baseHeading
        local targetAltitude = 10.0

        while GetGameTimer() < timeoutDrive do
            local currentTime = GetGameTimer()
            local elapsedTime = currentTime - startTime
            local time = elapsedTime / 1000

            local primaryRoll = math.sin(time * 0.55) * rollAmplitude
            local primaryPitch = math.sin(time * 0.45) * pitchAmplitude
            local primaryYaw = math.sin(time * 0.38) * yawVariation

            local secondaryRoll = math.sin(time * 1.2) * (rollAmplitude * 0.25)
            local secondaryPitch = math.sin(time * 0.85) * (pitchAmplitude * 0.2)

            local tertiaryRoll = math.sin(time * 3.5) * (rollAmplitude * 0.1)
            local tertiaryPitch = math.sin(time * 3.2) * (pitchAmplitude * 0.1)

            local rollOffset = primaryRoll + secondaryRoll + tertiaryRoll
            local pitchOffset = primaryPitch + secondaryPitch + tertiaryPitch
            local yawOffset = primaryYaw
            local altitudeOffset = math.sin(time * 0.3) * altitudeVariation +
                    math.sin(time * 0.7) * (altitudeVariation * 0.15)

            local currentRotation = GetEntityRotation(plane, rageE.EulerRotOrder.YXZ)

            targetRoll = targetRoll + (rollOffset - targetRoll) * 0.15
            targetPitch = targetPitch + (pitchOffset - targetPitch) * 0.15
            targetYaw = baseHeading + yawOffset
            targetAltitude = 10.0 + altitudeOffset

            SetEntityRotation(
                plane,
                currentRotation.x + (targetPitch - currentRotation.x) * 0.15,
                currentRotation.y + (targetRoll - currentRotation.y) * 0.15,
                targetYaw,
                rageE.EulerRotOrder.YXZ,
                true
            )

            local forwardVel = getForwardVelocity(plane, baseSpeed)
            SetEntityVelocity(plane, forwardVel.x, forwardVel.y, targetAltitude)

            Wait(0)
        end
    end)

    Wait(100)
    SEED.DoScreenFadeIn(2000)

    local entities = {
        ped = clonePed,
        plane = plane
    }


    playFlightCameras(cam, entities, getFlightCams(planeModel), nil, flightTime)

    SEED.DoScreenFadeOut(2000)
    Wait(2000)

    freeDict()
end

local function calculateVerticalVelocity(height)
    return math.max(-4.0 * math.exp(height / 10.0), -4.0)
end

local function executeLanding(landingTime, plane, destination, playerPed, cam)
    local landingCoords = destination.landing
    GAME.Teleport(plane, landingCoords)
    GAME.Teleport(playerPed, destination.spawnCoords)

    local landingCamCoords = destination.landingCamCoords
    SetCamCoord(cam, landingCamCoords.x, landingCamCoords.y, landingCamCoords.z)
    PointCamAtEntity(cam, plane, 4.0, 2.7, 0.45, true)

    DetachCam(cam)
    SetCamFov(cam, 70.0)
    SetCamActive(cam, true)

    ControlLandingGear(plane, 2)
    SetVehicleBrake(plane, true)
    SetDisableVehicleWindowCollisions(plane, true)

    audio.CPlayUrlPos("plane_landing", ('%s/client/sounds/plane-landing.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.6, nil, false, nil, 1.0)
    SEED.DoScreenFadeIn(3000)

    local speed = 20.0
    local planeHeading = landingCoords.w

    local velZ = 0.0
    local lastFrameTime = GetGameTimer()

    m:Thread(function()
        local timeoutLanding = GetGameTimer() + landingTime + 1000

        while GetGameTimer() < timeoutLanding do
            SetEntityHeading(plane, planeHeading)

            local height = GetEntityHeightAboveGround(plane)
            if height < 1.5 then
                velZ = 0.0
            else
                velZ = calculateVerticalVelocity(height)
            end

            local forwardVel = getForwardVelocity(plane, speed)
            SetEntityVelocity(plane, forwardVel.x, forwardVel.y, velZ)

            local currentTime = GetGameTimer()
            local deltaTime = (currentTime - lastFrameTime) / 1000.0
            speed = math.max(speed - (0.12 * deltaTime), 0.0)
            lastFrameTime = currentTime

            Wait(0)
        end
    end)

    Wait(landingTime)

    SEED.DoScreenFadeOut(750, getTravelTip())
    Wait(5000)
end

local function cleanupTravel(plane, cam, clonePed)
    RenderScriptCams(false, false, true, true, true)
    ClearFocus()
    Wait(0)

    audio.Destroy("plane_seabelt")
    audio.Destroy("plane_takeoff")
    audio.Destroy("plane_landing")
    audio.Destroy("plane_ambiant")
    audio.Destroy("plane_theme")

    GAME.DestroyCam(cam, true)
    GAME.DeleteEntity(plane)
    GAME.DeleteEntity(clonePed)

    for i = 1, #travelingNpcs do
        GAME.DeleteEntity(travelingNpcs[i])
    end

    table.wipe(travelingNpcs)

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    SEED.DoScreenFadeIn(2000)
    Wait(2000)
end

local function startTravel(flightNode, destination)
    local playerPed = CPlayer().Ped

    travelTips = m.IsCoordsInIsland(destination.spawnCoords) and TO_ISLAND_TIPS or FROM_ISLAND_TIPS

    setupInitialTravel()

    local planeCoords = {
        takeoff = flightNode.takeoff,
        flight = flightNode.flight,
        landing = flightNode.landing,
    }
    local plane, cam, clonePed, planeHeading = setupPlaneAndCamera(flightNode.planeModel, planeCoords, playerPed, flightNode.passengerModel)

    executeTakeoff(flightNode.takeoffTime, plane, planeHeading)
    executeFlight(flightNode.flightTime, plane, planeCoords, clonePed, cam, flightNode.planeModel)
    executeLanding(flightNode.landingTime, plane, destination, playerPed, cam)

    cleanupTravel(plane, cam, clonePed)
end

function m.OpenTravelMenu(flightNode)
    local destination = getFlightDestination(flightNode)
    if not destination then
        GAME.Notification(i18n('generic_error'))
        return
    end

    local flightPrice <const> = eco.SA(flightNode.price, eco.AT.LIFE_COSTS)
    paymentGateway.OpenPaymentMenu(flightPrice, true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:TriggerServerCallback('tryToTravel', function(err)
            if err then
                local errLabel = ERRORS[err]
                if errLabel then
                    GAME.Notification(i18n(errLabel))
                end

                return
            end

            startTravel(flightNode, destination)
        end, flightNode.id, paymentMethod)
    end, true, true)
end
