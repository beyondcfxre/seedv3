--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('failed-xmas-event-gta5')

local CFG = m:CFG()

local audio = Modules.Get('audio')

local ui = Modules.Get('ui')

local camHandle = nil
local sleighVehicle = nil
local golfBall = nil

local shakeStates = {
    "SMALL_EXPLOSION_SHAKE",
    "SMALL_EXPLOSION_SHAKE",
    "MEDIUM_EXPLOSION_SHAKE"
}

local function runSleigh(driverPed)
    IO.Debug("running sleigh")

    golfBall = GAME.SpawnObject(`prop_golf_ball`, vec3(0), false, true, true, true)
    SetEntityAlpha(golfBall, 0)
    DisableCamCollisionForEntity(camHandle, golfBall)
    AttachEntityToEntity(golfBall, driverPed, GetPedBoneIndex(driverPed, rageE.PedBoneTag.SKEL_R_Hand), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, rageE.EulerRotOrder.XZY, true)

    TaskLookAtEntity(driverPed, golfBall, -1, 2048, 3)

    local freeDict = GAME.RequestAnimDict("mp_facial")
    GAME.RequestAnimDict("cellphone@self")

    m:Thread(function()
        Wait(3000)

        audio.CPlayUrlPos("santa_speech", ('%s/client/santa_speech.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, nil, false, nil, 1.0)

        while DoesEntityExist(driverPed) do
            TaskPlayAnim(driverPed, "cellphone@self", "selfie", 8.0, 8.0, -1, 0, 0, false, false, false)
            Wait(1000)
        end
    end)

    FreezeEntityPosition(sleighVehicle, false)

    local timeoutDrive = GetGameTimer() + CFG.flyTimeBeforeCrash
    while GetGameTimer() < timeoutDrive do
        SetEntityRotation(sleighVehicle, 0.0, 0.0, 0.0, rageE.EulerRotOrder.YXZ, false)
        SetEntityVelocity(sleighVehicle, 0.0, 40.0, 10.0)
        Wait(0)
    end

    SetVehicleEngineOn(sleighVehicle, false, true, true)
    SetVehicleUndriveable(sleighVehicle, true)
    ApplyForceToEntity(sleighVehicle, 3, 0.0, 7.0, 0.0, 0.0, 0.0, 0.7, 17, true, false, true, false, true)

    local timeoutShake = GetGameTimer() + 10000
    while GetGameTimer() < timeoutShake do
        ShakeCam(camHandle, shakeStates[math.random(1, #shakeStates)], math.random(20, 50) / 100)

        local negX, negY, negZ = math.random(0, 1) == 0 and 1.0 or -1.0, math.random(0, 1) == 0 and 1.0 or -1.0, math.random(0, 1) == 0 and 1.0 or -1.0
        local forceMin, forceMax = 40, 70
        local fX, fY, fZ = (math.random(forceMin, forceMax) / 100) * negX, (math.random(forceMin, forceMax) / 100) * negY, (math.random(forceMin, forceMax) / 100) * negZ
        local rX, rY, rZ = (math.random(forceMin, forceMax) / 100) * negX, (math.random(forceMin, forceMax) / 100) * negY, (math.random(forceMin, forceMax) / 100) * negZ
        ApplyForceToEntity(sleighVehicle, 3, fX, fY, fZ, rX, rY, rZ, 17, true, false, true, false, true)

        Wait(math.random(700, 1100))
    end

    freeDict()
end

local SLEIGH_DRIVER_OUTFIT <const> = {
    { rageE.PedComponent.Mask, "Male_xmas:0" },
    { rageE.PedComponent.Torso2, "mp_m_2023_02:2" },
    { rageE.PedComponent.Torso, "Male_Heist:23" },
    { rageE.PedComponent.Undershirt, 15 },
    { rageE.PedComponent.Shoes, "mp_m_christmas3:1" },
    { rageE.PedComponent.Legs, "Male_xmas:0" }
}

local function setPedAppearance(ped)
    SetPedDefaultComponentVariation(ped)

    for _, part in ipairs(SLEIGH_DRIVER_OUTFIT) do
        local drawable = GAME.ResolveOutfitValue(ped, false, part[1], part[2])
        if drawable then
            SetPedComponentVariation(ped, part[1], drawable, 0, 0)
        end
    end
end

local function startSleighSequence()
    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

    IO.Debug("starting spawn sleigh logic client")

    local playerCoords = CPlayer().Coords
    SetGameplayCoordHint(playerCoords.x, playerCoords.y, playerCoords.z + 1000.0, CFG.lookAtSleighDuration, 3000, 3000, 0)
    Wait(3000)

    local transitionCoords = vector3(228.618, -1658.625, 1068.567)
    SetFocusPosAndVel(transitionCoords.x, transitionCoords.y, transitionCoords.z, 0.0, 0.0, 0.0)

    local transitionCam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA")
    SetCamCoord(transitionCam, transitionCoords.x, transitionCoords.y, transitionCoords.z)
    SetCamActive(transitionCam, true)
    RenderScriptCams(true, false, 0, true, true)

    Wait(0)

    local sleighCFG = CFG.sleigh
    local sleighSpawnPosition = sleighCFG.spawnPosition
    sleighVehicle = GAME.SpawnVehicle(sleighCFG.model, sleighSpawnPosition.xyz, sleighSpawnPosition.w, false, true)
    FreezeEntityPosition(sleighVehicle, true)

    local driverPed = GAME.SpawnPed(`mp_m_freemode_01`, sleighSpawnPosition.xyz, 0.0, false, true)
    setPedAppearance(driverPed)

    SetFocusEntity(driverPed)

    SetPedConfigFlag(driverPed, 35, false)
    SetPedConfigFlag(driverPed, 184, true)

    GAME.TaskWarpPedIntoVehicle(driverPed, sleighVehicle, -1)

    local camOffset = CFG.cam.offset
    camHandle = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA")
    DisableCamCollisionForEntity(camHandle, driverPed)
    AttachCamToPedBone(camHandle, driverPed, rageE.PedBoneTag.SKEL_R_Hand, camOffset.x, camOffset.y, camOffset.z, true)
    PointCamAtPedBone(camHandle, driverPed, rageE.PedBoneTag.SKEL_Head)
    SetCamFov(camHandle, 80.0)

    SetCamActiveWithInterp(camHandle, transitionCam, 3000, 8, 8)

    Wait(3000)
    runSleigh(driverPed)

    RenderScriptCams(false, false, true, true, true)
    ClearFocus()
    Wait(0)

    GAME.DestroyCam(camHandle, true)
    GAME.DestroyCam(transitionCam, true)
    GAME.DeleteEntity(sleighVehicle)
    GAME.DeleteEntity(driverPed)

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
end

m.StartSleighSequence = startSleighSequence