--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('carwash-gta5')

local entityStreamer = Modules.Get('entity-streamer')
local PTFX_ASSET <const> = 'scr_carwash'
local AUDIO_BANK <const> = 'SCRIPT\\CARWASH'

function m.SpawnRollerVert(testObject, xOffset)
    local coords = GetOffsetFromEntityInWorldCoords(testObject, xOffset, 0.0, 1.5)
    local rollerVertObject = GAME.SpawnObject(`prop_carwash_roller_vert`, coords)

    FreezeEntityPosition(rollerVertObject, true)
    SetEntityCollision(rollerVertObject, true, false)
    SetEntityInvincible(rollerVertObject, true)
    SetEntityHasGravity(rollerVertObject, false)
    SetEntityCoords(rollerVertObject, coords.x, coords.y, coords.z, true, false, false, true)

    return rollerVertObject
end

local function loadStuff()
    RequestNamedPtfxAsset(PTFX_ASSET)

    while not HasNamedPtfxAssetLoaded(PTFX_ASSET) or not RequestScriptAudioBank(AUDIO_BANK) do
        Wait(100)
    end
end

function m.StartInteractiveCarwash(vehicle)
    local playerPed = CPlayer().Ped

    loadStuff()

    m.isBike = IsPedOnAnyBike(playerPed)

    if IsVehicleAConvertible(vehicle, false) then
        RaiseConvertibleRoof(vehicle, true)
    end

    local startCoords = m.currentCarwash.startCoords
    SetEntityCoords(vehicle, startCoords.x, startCoords.y, startCoords.z)
    SetEntityHeading(vehicle, startCoords.w)
    SetVehicleEngineOn(vehicle, true, true, false)

    SEED.SetTimeout(2000, function()
        local speed <const> = 1.5
        SetVehicleForwardSpeed(vehicle, speed)
        local endCoords = m.currentCarwash.endCoords
        TaskVehicleDriveToCoord(playerPed, vehicle, endCoords.x, endCoords.y, endCoords.z, speed, 0, GetEntityModel(vehicle), 262144, 0.5, 1000.0)
    end)

    m:Emit('interactiveCarwashStarted')
end

function m.CreateParticleTestObject(objectData)
    local testObject = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_ld_test_01`, objectData.coords)

    testObject:on('streamedIn', function(entity)
        SetEntityHeading(entity, objectData.heading)
        FreezeEntityPosition(entity, true)

        objectData.entity = entity
    end)

    testObject:on('streamedOut', function()
        objectData.entity = nil
    end)
end

function m.StartJetParticles(particleName, jetData)
    local particles = {}
    local jetSoapUnk1 = (jetData.unk1 / 2.0)
    local _, groundZ = GetGroundZFor_3dCoord(jetData.coords.x, jetData.coords.y, jetData.coords.z, false)
    local groundDiff = math.abs((jetData.coords.z - groundZ))
    local rot = vec3(90.0, 90.0, 0.0)
    local rotI = -rot

    UseParticleFxAsset(PTFX_ASSET)
    particles[1] = StartParticleFxLoopedOnEntity(particleName, jetData.entity, jetSoapUnk1, 0.0, (-groundDiff * 0.25), rotI.x, rotI.y, rotI.z, 1.0, false, false, false)

    UseParticleFxAsset(PTFX_ASSET)
    particles[2] = StartParticleFxLoopedOnEntity(particleName, jetData.entity, -jetSoapUnk1, 0.0, (-groundDiff * 0.25), rot.x, rot.y, rot.z, 1.0, false, false, false)

    UseParticleFxAsset(PTFX_ASSET)
    particles[3] = StartParticleFxLoopedOnEntity(particleName, jetData.entity, jetSoapUnk1, 0.0, (-groundDiff * 0.75), rotI.x, rotI.y, rotI.z, 1.0, false, false, false)

    UseParticleFxAsset(PTFX_ASSET)
    particles[4] = StartParticleFxLoopedOnEntity(particleName, jetData.entity, -jetSoapUnk1, 0.0, (-groundDiff * 0.75), rot.x, rot.y, rot.z, 1.0, false, false, false)

    local soundId = GetSoundId()
    PlaySoundFromEntity(soundId, 'SPRAY', jetData.entity, 'CARWASH_SOUNDS', false, 0)

    return particles, soundId
end

function m.StartRollerParticle(rollerEntity)
    UseParticleFxAsset(PTFX_ASSET)

    local particle = StartParticleFxLoopedOnEntity('ent_amb_car_wash', rollerEntity, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
    return particle
end

function m.CreateCam(camData)
    return GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camData.coords, camData.rot, camData.fov, true, 2)
end

function m.StartBeginningCamAnimation()
    local cam = m.CreateCam(m.currentCarwash.cameras.first)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 3000, true, false, 0)

    local endCam = m.CreateCam(m.currentCarwash.cameras.second)
    SetCamActiveWithInterp(endCam, cam, 7000, 0, 0)
    RenderScriptCams(true, false, 3000, true, false, 0)
end

function m.StartSteamParticles()
    local particles = {}
    local currentCarwash = m.currentCarwash
    local steamParticleName <const> = 'ent_amb_car_wash_steam'

    UseParticleFxAsset(PTFX_ASSET)
    particles[1] = StartParticleFxLoopedOnEntity(steamParticleName, currentCarwash.steam.entity, 0.0, 0.0, 0.0, 0.0, 90.0, 0.0, 1.0, false, false, false)

    UseParticleFxAsset(PTFX_ASSET)
    particles[2] = StartParticleFxLoopedOnEntity(steamParticleName, currentCarwash.steam.entity, -1.96, 0.1, -2.16, 0.0, 35.0, 0.0, 1.0, false, false, false)

    UseParticleFxAsset(PTFX_ASSET)
    particles[3] = StartParticleFxLoopedOnEntity(steamParticleName, currentCarwash.steam.entity, 1.96, 0.1, -2.16, 0.0, 145.0, 0.0, 1.0, false, false, false)

    local soundId = GetSoundId()
    PlaySoundFromEntity(soundId, 'DRYER', currentCarwash.jetSoap.entity, 'CARWASH_SOUNDS', false, 0)

    return particles, soundId
end

function m.SpinRollerVert(entity, speed)
    local heading = GetEntityHeading(entity)

    if heading > 360.0 then
        heading = 0.0
    end

    if heading < 0.0 then
        heading = 360.0
    end

    heading = (heading + speed)
    SetEntityHeading(entity, heading)
end

function m.GetRollerHorzMaxZ(baseCoords, rollerHorzEntity)
    local finalCoords = baseCoords - vec3(0.0, 0.0, 5.0)
    local shapeTestHandle = StartShapeTestLosProbe(baseCoords.x, baseCoords.y, baseCoords.z, finalCoords.x, finalCoords.y, finalCoords.z, 2, rollerHorzEntity, 4)
    local shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)

    while shapeTestStatus ~= 0 and shapeTestStatus ~= 2 do
        Wait(0)
        shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    return endCoords.z + 0.55
end