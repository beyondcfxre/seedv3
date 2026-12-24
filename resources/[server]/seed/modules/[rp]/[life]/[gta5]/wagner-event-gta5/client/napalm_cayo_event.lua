--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local PLANES_COORDS = {
    vec4(4235.15, -3419.49, 234.66, 208.154),
    vec4(4148.23, -3511.38, 234.66, 208.154),
    vec4(4202.37, -3527.77, 234.66, 208.154),
    vec4(4218.76, -3473.63, 234.66, 208.154),
    vec4(4094.08, -3494.98, 234.66, 208.154)
}

local FLY_SPEED = 40.0
local FLY_DISTANCE = 5000.0
local FLY_STOP_DISTANCE = 50.0
local FLY_TIMEOUT = 6 * 60 * 1000

local BOMB_SPEED = 18.0
local BOMB_MODEL = `w_smug_bomb_01`
local BOMB_ROTATION = vec3(0.0, 180.0, 0.0)
local BOMB_COOLDOWN = 1800

local FIRE_DURATION = 180 * 1000

local planes = {}
local bombs = {}
local fires = {}

local function spawnFire(fireCoords)
    fires[#fires + 1] = { handle = nil, coords = fireCoords, spawnedAt = GetGameTimer() }
end

local function trySpawnBomb(plane)
    local planeCoords = GetEntityCoords(plane.handle)
    local foundWater, _ = GetWaterHeightNoWaves(planeCoords.x, planeCoords.y, planeCoords.z)
    if foundWater then
        return
    end

    RequestModel(BOMB_MODEL, false)

    if not HasModelLoaded(BOMB_MODEL) then
        return
    end

    plane.lastBombAt = GetGameTimer()

    local bombHandle = CreateObjectNoOffset(BOMB_MODEL, planeCoords.x, planeCoords.y, planeCoords.z, false, false, false)
    bombs[#bombs + 1] = { handle = bombHandle, groundZ = nil, lastGroundZTryAt = 0 }

    SetEntityRotation(bombHandle, BOMB_ROTATION.x, BOMB_ROTATION.y, BOMB_ROTATION.z, rageE.EulerRotOrder.YXZ, true)
    SetEntityAsMissionEntity(bombHandle, false, false)
    SetEntityInvincible(bombHandle, true)

    SetEntityCompletelyDisableCollision(bombHandle, false, true)
end

local function explodeBomb(bomb, bombCoords)
    GAME.DeleteEntity(bomb.handle)

    AddExplosion(bombCoords.x, bombCoords.y, bombCoords.z + 1.0, rageE.ExplosionTag.PLANE, 25.0, true, false, 1.5)
    spawnFire(bombCoords)

    for i = 1, 5 do
        local randomDelta = 15.0
        local randomCoords = vec3(bombCoords.x + math.random(-randomDelta, randomDelta), bombCoords.y + math.random(-randomDelta, randomDelta), bombCoords.z)
        AddExplosion(randomCoords.x, randomCoords.y, randomCoords.z, rageE.ExplosionTag.PLANE, 25.0, true, false, 1.5)
        spawnFire(randomCoords)
    end
end

m:OnNet('startNapalmCayoEvent', function()
    local freePlaneModel = GAME.RequestModel(`bombushka`)
    local freePlanePed = GAME.RequestModel(`s_m_y_pilot_01`)

    for i = 1, #PLANES_COORDS do
        local planeCoords = PLANES_COORDS[i]

        local vehicle = CreateVehicle(`bombushka`, planeCoords.x, planeCoords.y, planeCoords.z, planeCoords.w, false, false)

        SetEntityAsMissionEntity(vehicle, false, false)
        SetVehicleHasBeenOwnedByPlayer(vehicle, true)
        SetEntityLodDist(vehicle, 0xFFFF)
        SetEntityInvincible(vehicle, true)

        local ped = CreatePedInsideVehicle(vehicle, 0, `s_m_y_pilot_01`, -1, false, false)
        SetEntityAsMissionEntity(ped, false, false)
        SetEntityLodDist(ped, 0xFFFF)
        SetEntityInvincible(ped, true)

        SetVehicleEngineOn(vehicle, true, true, false)
        SetHeliBladesFullSpeed(vehicle)
        ControlLandingGear(vehicle, 3)

        planes[#planes + 1] = { handle = vehicle, lastBombAt = 0 }
    end

    freePlaneModel()
    freePlanePed()

    local freeBombModel = GAME.RequestModel(BOMB_MODEL)

    m:ThreadNow(function()
        local timeoutFires = GetGameTimer() + FLY_TIMEOUT + FIRE_DURATION

        SetFireSpreadRate(5.0)

        while GetGameTimer() < timeoutFires do
            local playerCoords = CPlayer().Coords

            for i = #fires, 1, -1 do
                local fire = fires[i]

                if GetGameTimer() <= fire.spawnedAt + FIRE_DURATION then
                    if #(playerCoords - fire.coords) < 60.0 then
                        if not fire.handle then
                            local fireHandle = StartScriptFire(fire.coords.x, fire.coords.y, fire.coords.z, 25, false)
                            if fireHandle > 0 then
                                fire.handle = fireHandle
                            end
                        end
                    else
                        if fire.handle then
                            RemoveScriptFire(fire.handle)
                            fire.handle = nil
                        end
                    end
                else
                    print('delete fire', fire.coords, i)

                    if fire.handle then
                        RemoveScriptFire(fire.handle)
                        fire.handle = nil
                    end

                    table.remove(fires, i)
                end
            end

            Wait(0)
        end

        SetFireSpreadRate(1.0)
    end)

    m:ThreadNow(function()
        local timeoutFly = GetGameTimer() + FLY_TIMEOUT
        local flightActive = true

        while GetGameTimer() < timeoutFly do
            for i = 1, #planes do
                local plane = planes[i]
                local planeSpawnCoords = PLANES_COORDS[i]

                local planeFw = GetEntityForwardVector(plane.handle)
                local forwardVel = planeFw * FLY_SPEED

                local destCoords = planeSpawnCoords.xyz + (planeFw * FLY_DISTANCE)

                SetEntityRotation(plane.handle, 0.0, 0.0, planeSpawnCoords.w, rageE.EulerRotOrder.YXZ, true)
                SetEntityVelocity(plane.handle, forwardVel.x, forwardVel.y, 0.0)

                if GetGameTimer() > plane.lastBombAt + BOMB_COOLDOWN then
                    trySpawnBomb(plane)
                end

                if #(GetEntityCoords(plane.handle) - destCoords) < FLY_STOP_DISTANCE then
                    flightActive = false
                    break
                end
            end

            for i = #bombs, 1, -1 do
                local bomb = bombs[i]
                local bombCoords = GetEntityCoords(bomb.handle)

                SetEntityVelocity(bomb.handle, 0.0, 0.0, -BOMB_SPEED)

                if not bomb.groundZ and #(CPlayer().Coords - bombCoords) < 100.0 and GetGameTimer() > bomb.lastGroundZTryAt + 1000 then
                    local found, groundZ = GetGroundZFor_3dCoord(bombCoords.x, bombCoords.y, bombCoords.z, true)
                    bomb.lastGroundZTryAt = GetGameTimer()

                    if found then
                        bomb.groundZ = groundZ
                    end
                end

                if HasEntityCollidedWithAnything(bomb.handle) or math.abs(bombCoords.z - (bomb.groundZ or 1.0)) < 0.1 then
                    explodeBomb(bomb, bombCoords)
                    table.remove(bombs, i)
                end
            end

            if not flightActive then
                break
            end

            Wait(0)
        end

        freeBombModel()

        print('delete plane')
        for i = 1, #planes do
            local plane = planes[i]
            GAME.DeleteEntity(plane.handle)
        end

        table.wipe(planes)

        for i = 1, #bombs do
            local bomb = bombs[i]
            GAME.DeleteEntity(bomb.handle)
        end

        table.wipe(bombs)
    end)
end)