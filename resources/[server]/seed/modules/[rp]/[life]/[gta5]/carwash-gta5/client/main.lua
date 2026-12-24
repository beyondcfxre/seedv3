--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("carwash-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")
local paymentGateway = Modules.Get("payment-gateway-gta5")
local entityStreamer = Modules.Get('entity-streamer')
local inventory = Modules.Get('inventory')
local ui = Modules.Get('ui')

local eco = Modules.Get('economy')

local function payCarWash()
    local price = eco.SA(CFG.Price, eco.AT.LIFE_COSTS)

    paymentGateway.OpenPaymentMenu(price, true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:TriggerServerCallback("pay", function(errorLabel)
            if errorLabel then
                GAME.Notification(i18n(errorLabel))
                return
            end

            m.isWashing = true
            ui.SetHudHiddenBy('carwash', true)
            GAME.Notification(i18n('purchase_done'))
            SEED.PlayUiSound("purchase")

            local vehicle <const> = CPlayer().Vehicle

            if not m.currentCarwash.interactive then
                GAME.Notification(i18n('vehicle_is_being_washed'))
                SetVehicleUndriveable(vehicle, true)
                Wait(15000)
                SetVehicleUndriveable(vehicle, false)
                WashDecalsFromVehicle(vehicle, 100.0)
                SetVehicleDirtLevel(vehicle, 0.0)
                m.isWashing = false
                ui.SetHudHiddenBy('carwash', false)
            else
                inventory.SetInventoryOpenable(false)

                m.StartBeginningCamAnimation()
                m.StartInteractiveCarwash(vehicle)
            end
        end, paymentMethod, m.currentCarwash.interactive)
    end, true)

    m:Thread(function()
        while paymentGateway.IsPaying() do
            DisableAllControlActions(0)
            Wait(0)
        end

        EnableAllControlActions(0)
    end)
end

local function canWash()
    local Player = CPlayer()

    return not m.isWashing and Player.InVehicle and Player.IsDriver and not paymentGateway.IsPaying()
end

local function enteredInZone(zone, carwash)
    local use <const> = GAME.GetControl('context_primary'):Claim()

    while zone:IsIn() do
        local released <const> = use:JustReleased()

        if canWash() then
            GAME.HelpText(i18n('access_carwash'))

            if released then
                m.currentCarwash = carwash
                payCarWash()
            end
        end

        Wait(0)
    end

    use:Release()
end

local function switchToCam(camData)
    if camData then
        local camHandle = m.CreateCam(camData)

        SetCamActive(camHandle, true)
        RenderScriptCams(true, false, 3000, true, false, 0)

        return camHandle
    end
end

m:On('interactiveCarwashStarted', function()
    local lastStep = 0
    local currentCarwash = m.currentCarwash

    while m.isWashing do
        Wait(250)

        local playerVehicle = CPlayer().Vehicle
        local vehicleCoords = GetEntityCoords(playerVehicle)

        if lastStep == 0 then
            local jetSoapDistance = #(vehicleCoords - currentCarwash.jetSoap.coords)

            if jetSoapDistance <= currentCarwash.jetSoap.minDistance then
                lastStep = 1

                switchToCam(m.currentCarwash.cameras.jetSoap)
                local jetSoapParticles, soundId = m.StartJetParticles('ent_amb_car_wash_jet_soap', m.currentCarwash.jetSoap)

                Citizen.SetTimeout(currentCarwash.jetSoap.duration, function()
                    for i = 1, #jetSoapParticles do
                        StopParticleFxLooped(jetSoapParticles[i], false)
                    end

                    StopSound(soundId)
                    ReleaseSoundId(soundId)
                end)
            end
        end

        if lastStep == 1 then
            local rollerHorzDistance = #(vehicleCoords - currentCarwash.rollerHorz.coords)

            if rollerHorzDistance <= currentCarwash.rollerHorz.minDistance then
                lastStep = 2

                local rollerHorzCam = switchToCam(m.currentCarwash.cameras.rollerHorz)
                PointCamAtEntity(rollerHorzCam, playerVehicle, 0.0, 0.0, 0.0, true)

                if not m.isBike then
                    local rollerHorzEntity = currentCarwash.rollerHorz.entity
                    local lastMaxZ

                    SEED.Thread(function()
                        while lastStep == 2 do
                            lastMaxZ = m.GetRollerHorzMaxZ(currentCarwash.rollerHorz.coords, rollerHorzEntity)
                            Wait(250)
                        end
                    end)

                    SEED.Thread(function()
                        local moveSoundId = GetSoundId()
                        PlaySoundFromEntity(moveSoundId, 'BRUSHES_MOVE', currentCarwash.rollerHorz.entity, 'CARWASH_SOUNDS', false, 0)

                        local hitSoundId

                        while lastStep == 2 do
                            Wait(0)

                            if lastMaxZ ~= nil then
                                local rollerCoords = GetEntityCoords(rollerHorzEntity)

                                if GetEntityCoords(rollerHorzEntity).z > lastMaxZ then
                                    SetEntityCoords(rollerHorzEntity, rollerCoords.x, rollerCoords.y, rollerCoords.z - 0.015, true, false, false, true)
                                else
                                    StopSound(moveSoundId)
                                    ReleaseSoundId(moveSoundId)

                                    if not hitSoundId then
                                        hitSoundId = GetSoundId()
                                        PlaySoundFromEntity(hitSoundId, 'BRUSHES_HIT_CAR', rollerHorzEntity, 'CARWASH_SOUNDS', false, 0)
                                    end

                                    SetEntityCoords(rollerHorzEntity, rollerCoords.x, rollerCoords.y, lastMaxZ, true, false, false, true)

                                    while GetEntityCoords(rollerHorzEntity).z < lastMaxZ and lastStep == 2 do
                                        SetEntityCoords(rollerHorzEntity, rollerCoords.x, rollerCoords.y, lastMaxZ, true, false, false, true)
                                        Wait(0)
                                    end
                                end
                            end
                        end

                        local rollerCoords = currentCarwash.rollerHorz.coords
                        SetEntityCoords(currentCarwash.rollerHorz.entity, rollerCoords.x, rollerCoords.y, rollerCoords.z)
                        SetEntityRotation(currentCarwash.rollerHorz.entity, 0.0, -0.0, currentCarwash.rollerHorz.heading)

                        StopSound(hitSoundId)
                        ReleaseSoundId(hitSoundId)
                    end)

                    SEED.Thread(function()
                        local ROLLER_HORZ_SPEED <const> = 2.0

                        while lastStep == 2 do
                            Wait(0)

                            SetEntityNoCollisionEntity(playerVehicle, rollerHorzEntity, true)

                            local rot = GetEntityRotation(rollerHorzEntity)
                            local xRot = rot.x

                            xRot = (xRot - ROLLER_HORZ_SPEED)

                            if xRot <= -360.0 then
                                xRot = 360.0
                            end

                            SetEntityRotation(rollerHorzEntity, xRot, rot.y, rot.z)
                        end
                    end)

                    local particle = m.StartRollerParticle(currentCarwash.rollerHorz.entity)

                    Citizen.SetTimeout(6000, function()
                        StopParticleFxLooped(particle)
                    end)
                end
            end
        end

        if lastStep == 2 then
            local rollerVertDistance = #(vehicleCoords - currentCarwash.rollerVert.coords)

            if rollerVertDistance <= currentCarwash.rollerVert.minDistance then
                lastStep = 3

                switchToCam(currentCarwash.cameras.rollerVert)

                if not m.isBike then
                    local spin = true
                    local spinSpeed <const> = 4.0

                    local leftSoundId = GetSoundId()
                    PlaySoundFromEntity(leftSoundId, 'BRUSHES_SPINNING', currentCarwash.rollerVert.leftEntity, 'CARWASH_SOUNDS', false, 0)
                    local rightSoundId = GetSoundId()
                    PlaySoundFromEntity(rightSoundId, 'BRUSHES_SPINNING', currentCarwash.rollerVert.rightEntity, 'CARWASH_SOUNDS', false, 0)

                    local leftRollerParticle = m.StartRollerParticle(currentCarwash.rollerVert.leftEntity)
                    local rightRollerParticle = m.StartRollerParticle(currentCarwash.rollerVert.rightEntity)

                    SEED.Thread(function()
                        while spin do
                            Wait(0)

                            SetEntityNoCollisionEntity(playerVehicle, currentCarwash.rollerVert.leftEntity, true)
                            SetEntityNoCollisionEntity(playerVehicle, currentCarwash.rollerVert.rightEntity, true)

                            m.SpinRollerVert(currentCarwash.rollerVert.leftEntity, spinSpeed)
                            m.SpinRollerVert(currentCarwash.rollerVert.rightEntity, spinSpeed)
                        end
                    end)

                    Citizen.SetTimeout(currentCarwash.rollerVert.duration, function()
                        spin = false
                        StopParticleFxLooped(leftRollerParticle, 0)
                        StopParticleFxLooped(rightRollerParticle, 0)

                        StopSound(leftSoundId)
                        ReleaseSoundId(leftSoundId)

                        StopSound(rightSoundId)
                        ReleaseSoundId(rightSoundId)
                    end)
                end
            end
        end

        if lastStep == 3 then
            local jetDistance = #(vehicleCoords - currentCarwash.jet.coords)

            if jetDistance <= currentCarwash.jet.minDistance then
                lastStep = 4

                local jetParticles, soundId = m.StartJetParticles('ent_amb_car_wash_jet', m.currentCarwash.jet)

                Citizen.SetTimeout(currentCarwash.jet.duration, function()
                    for i = 1, #jetParticles do
                        StopParticleFxLooped(jetParticles[i], false)
                    end

                    StopSound(soundId)
                    ReleaseSoundId(soundId)
                end)
            end
        end

        if lastStep == 4 and currentCarwash.steam then
            local steamDistance = #(vehicleCoords - currentCarwash.steam.coords)

            if steamDistance <= currentCarwash.steam.minDistance then
                lastStep = 5

                local jetCam = switchToCam(currentCarwash.cameras.jet)
                PointCamAtEntity(jetCam, playerVehicle, 0.0, 0.0, 0.0, true)

                local steamParticles, soundId = m.StartSteamParticles()
                Citizen.SetTimeout(5000, function()
                    for i = 1, #steamParticles do
                        StopParticleFxLooped(steamParticles[i], false)
                    end

                    StopSound(soundId)
                    ReleaseSoundId(soundId)

                    Wait(3000)

                    if jetCam then
                        SetCamActive(jetCam, false)
                        GAME.DestroyCam(jetCam)
                    end
                end)
            end
        end

        local endDistance = #(vehicleCoords - currentCarwash.endCoords)

        if endDistance <= 3.5 then
            RenderScriptCams(false, false, 0, false, false)

            m:Emit('interactiveCarwashDone')
            m.isWashing = false
            m.currentCarwash = nil
            m.isBike = nil
        end
    end
end)

m:On('interactiveCarwashDone', function()
    ui.SetHudHiddenBy('carwash', false)
    inventory.SetInventoryOpenable(true)

    RemoveNamedPtfxAsset('scr_carwash')
    ReleaseNamedScriptAudioBank('SCRIPT\\CARWASH')

    local playerVehicle = CPlayer().Vehicle
    WashDecalsFromVehicle(playerVehicle, 100.0)
    SetVehicleDirtLevel(playerVehicle, 0.0)

    m:EmitServer('interactiveCarwashDone')
end)

m:OnStart(function()
    for i = 1, #CFG.Zones do
        local carWashZone <const> = CFG.Zones[i]
        local coords <const> = carWashZone.coords

        if not carWashZone.disableBlip then
            GAME.RegisterBlip(coords)
                :SetSprite(100)
                :SetName(i18n('carwash'))
                :Init()
        end

        local zone <const> = target.Circle({ coords = coords, radius = 2.5 }, { marker = true })

        zone:on("entered", function()
            enteredInZone(zone, carWashZone)
        end)

        if carWashZone.interactive then
            local testObject = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_ld_test_01`, carWashZone.rollerVert.coords)

            testObject:on('streamedIn', function(entity)
                FreezeEntityPosition(entity, true)
                local rollerCoords = carWashZone.rollerVert.coords
                SetEntityCoordsNoOffset(entity, rollerCoords.x, rollerCoords.y, rollerCoords.z, false, false, true)
                SetEntityHeading(entity, carWashZone.rollerVert.heading)
                SetEntityCollision(entity, false, false)

                carWashZone.rollerVert.leftEntity = m.SpawnRollerVert(entity, (-carWashZone.rollerVert.unk1 / 2.0))
                carWashZone.rollerVert.rightEntity = m.SpawnRollerVert(entity, (carWashZone.rollerVert.unk1 / 2.0))
            end)

            testObject:on('streamedOut', function()
                GAME.DeleteEntity(carWashZone.rollerVert.leftEntity)
                carWashZone.rollerVert.leftEntity = nil

                GAME.DeleteEntity(carWashZone.rollerVert.rightEntity)
                carWashZone.rollerVert.rightEntity = nil
            end)

            local rollerHorz = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_carwash_roller_horz`, carWashZone.rollerHorz.coords)

            rollerHorz:on('streamedIn', function(entity)
                SetEntityHeading(entity, carWashZone.rollerHorz.heading)
                FreezeEntityPosition(entity, true)
                SetEntityCollision(entity, true, false)
                SetEntityInvincible(entity, true)

                carWashZone.rollerHorz.entity = entity
            end)

            rollerHorz:on('streamedOut', function()
                carWashZone.rollerHorz.entity = nil
            end)

            m.CreateParticleTestObject(carWashZone.jetSoap)
            m.CreateParticleTestObject(carWashZone.jet)
            if carWashZone.steam then m.CreateParticleTestObject(carWashZone.steam) end
        end
    end
end)
