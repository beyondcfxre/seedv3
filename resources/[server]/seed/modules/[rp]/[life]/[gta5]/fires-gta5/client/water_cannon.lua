--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local jobsbuilder = Modules.Get('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local ui = Modules.Get('ui')

local emotes = Modules.Get('emotes-gta5')

local PTFX_ASSET <const> = 'core'
local PTFX_WATER_JET_EFFECT <const> = 'exp_hydrant'

local ROPE_TYPE <const> = 7
local HOSE_LIFT_DIST <const> = 2.5

local session = nil
local refillingVehicle = nil

local propsByServerId = {}
local sprayFx = {}
local ropeSessions = {}
local ropeManagerRunning = false

local pendingConsumption = 0
local lastConsumptionFlush = 0

local truckTarget, hydrantTarget = nil, nil

local function findNearbyFiretruck(coords)
    local radius = CFG.WaterCannon.refill.truckRadius
    local closest, closestDist = nil, nil

    local vehicles = GAME.GetVehicles()
    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        if m.IsWaterCannonTruckModel(GetEntityModel(vehicle)) then
            local dist = #(coords - GetEntityCoords(vehicle))
            if dist <= radius and (not closestDist or dist < closestDist) then
                closest = vehicle
                closestDist = dist
            end
        end
    end

    return closest
end

local function ensureRopeTexturesLoaded()
    if RopeAreTexturesLoaded() then
        return true
    end

    RopeLoadTextures()

    local expirationAt = GetGameTimer() + 3000
    while not RopeAreTexturesLoaded() do
        if GetGameTimer() > expirationAt then
            return false
        end

        Wait(0)
    end

    return true
end

local function resolveTruckOutletCoords(vehicle, outletSide)
    local off = CFG.WaterCannon.truckOutletOffset
    return GetOffsetFromEntityInWorldCoords(vehicle, outletSide * off.x, off.y, off.z)
end

local function drapeRopeOnGround(rope, prop, vehicle, outletSide)
    local vtxCount = GetRopeVertexCount(rope)
    if vtxCount < 3 then
        return
    end

    local propCoords = GetEntityCoords(prop.handle)
    local truckCoords = resolveTruckOutletCoords(vehicle, outletSide)
    local probeZ = math.max(propCoords.z, truckCoords.z) + 1.0

    PinRopeVertex(rope, 0, propCoords.x, propCoords.y, propCoords.z)
    PinRopeVertex(rope, vtxCount - 1, truckCoords.x, truckCoords.y, truckCoords.z)

    for i = 1, vtxCount - 2 do
        local t = i / (vtxCount - 1)
        local x = propCoords.x + (truckCoords.x - propCoords.x) * t
        local y = propCoords.y + (truckCoords.y - propCoords.y) * t

        local found, groundZ = GetGroundZFor_3dCoord(x, y, probeZ, false)
        local restZ = (found and groundZ or math.min(propCoords.z, truckCoords.z)) + 0.05

        local distFromProp = #(vector2(x, y) - vector2(propCoords.x, propCoords.y))
        local distFromTruck = #(vector2(x, y) - vector2(truckCoords.x, truckCoords.y))

        local zProp = propCoords.z + (restZ - propCoords.z) * math.min(distFromProp / HOSE_LIFT_DIST, 1.0)
        local zTruck = truckCoords.z + (restZ - truckCoords.z) * math.min(distFromTruck / HOSE_LIFT_DIST, 1.0)

        PinRopeVertex(rope, i, x, y, math.max(zProp, zTruck))
    end
end

local function stopRope(serverId)
    local entry = ropeSessions[serverId]
    if not entry then
        return
    end

    if entry.handle then
        DeleteRope(entry.handle)
    end

    ropeSessions[serverId] = nil
end

local function processRope(serverId, entry)
    if GetPlayerFromServerId(serverId) == -1 then
        stopRope(serverId)
        return
    end

    local prop = propsByServerId[serverId]
    local vehicle = NetworkGetEntityFromNetworkId(entry.vehicleNetId)

    if not prop or vehicle == 0 or not DoesEntityExist(vehicle) then
        if entry.handle then
            DeleteRope(entry.handle)
            entry.handle = nil
            entry.prop = nil
        end

        return
    end

    if entry.handle and entry.prop == prop then
        drapeRopeOnGround(entry.handle, prop, vehicle, entry.outletSide)
        return
    end

    if entry.handle then
        DeleteRope(entry.handle)
    end

    local propCoords = GetEntityCoords(prop.handle)
    local truckCoords = resolveTruckOutletCoords(vehicle, entry.outletSide)

    local ropeLength = CFG.WaterCannon.maxDistance + 0.0

    local rope = AddRope(
        propCoords.x, propCoords.y, propCoords.z,
        0.0, 0.0, 0.0,
        ropeLength,
        ROPE_TYPE,
        ropeLength,
        0.0,
        0.0,
        false,
        false,
        false,
        1.0,
        false
    )

    AttachEntitiesToRope(
        rope, prop.handle, vehicle,
        propCoords.x, propCoords.y, propCoords.z,
        truckCoords.x, truckCoords.y, truckCoords.z,
        ropeLength,
        false, false,
        nil, nil
    )

    entry.handle = rope
    entry.prop = prop
end

local function ensureRopeManager()
    if ropeManagerRunning then
        return
    end

    ropeManagerRunning = true

    m:Thread(function()
        ensureRopeTexturesLoaded()

        while next(ropeSessions) do
            for serverId, entry in pairs(ropeSessions) do
                processRope(serverId, entry)
            end

            Wait(0)
        end

        ropeManagerRunning = false
    end)
end

local function startRope(serverId, ropeState)
    if ropeSessions[serverId] or not ropeState then
        return
    end

    ropeSessions[serverId] = { vehicleNetId = ropeState.veh, outletSide = ropeState.side }
    ensureRopeManager()
end

local function startSprayFx(serverId)
    if sprayFx[serverId] then
        return
    end

    local prop = propsByServerId[serverId]
    if not prop then
        return
    end

    UseParticleFxAsset(PTFX_ASSET)
    sprayFx[serverId] = StartParticleFxLoopedOnEntity(PTFX_WATER_JET_EFFECT, prop.handle, 0.0, 0.4, 0.0, -75.0, 0.0, 0.0, 1.0, false, false, false)
end

local function stopSprayFx(serverId)
    local fx = sprayFx[serverId]
    if not fx then
        return
    end

    StopParticleFxLooped(fx, false)
    RemoveParticleFx(fx, true)
    sprayFx[serverId] = nil
end

local function setSprayParticle(active)
    if not session or session.sprayActive == active then
        return
    end

    session.sprayActive = active
    m:EmitServer('setWaterSpray', active)
end

local function endSession()
    if not session then
        return
    end

    session = nil

    pendingConsumption = 0
    lastConsumptionFlush = 0

    local serverId = CPlayer().ServerID
    stopSprayFx(serverId)
    stopRope(serverId)
end

local function flushWaterConsumption(netId, force)
    if pendingConsumption <= 0 then
        return
    end

    local now = GetGameTimer()
    if not force and lastConsumptionFlush > 0 and (now - lastConsumptionFlush) < m.FLUSH_INTERVAL then
        return
    end

    m:EmitServer('consumeWater', netId, pendingConsumption)
    pendingConsumption = 0
    lastConsumptionFlush = now
end

local function disconnectWaterCannon(notifyMsg)
    if not session then
        return
    end

    flushWaterConsumption(session.netId, true)
    m:EmitServer('disconnectWaterCannon')
    endSession()

    if notifyMsg then
        GAME.Notification(notifyMsg)
    end
end

local function applyWaterTick(s)
    local wasNotEmpty = s.reservoir > 0
    s.reservoir = math.max(0, s.reservoir - CFG.WaterCannon.drainPerTick)
    pendingConsumption = pendingConsumption + CFG.WaterCannon.drainPerTick

    flushWaterConsumption(s.netId, wasNotEmpty and s.reservoir == 0)

    m.ApplyJetToFires(CFG.WaterCannon.range, CFG.WaterCannon.hitRadius, CFG.WaterCannon.damagePerTick)
end

local function isMenuOpen()
    return IsNuiFocused() or IsPauseMenuActive() or SEED.Classes.xMenu.IsAnyMenuOpened() or ui.IsRadialOpen()
end

local function runSession()
    local s = session

    m:Thread(function()
        local Player = CPlayer()
        local freeAnim = GAME.RequestAnimDict(CFG.WaterCannon.animDict)
        local freePtfx = GAME.RequestNamedPtfxAsset(PTFX_ASSET)

        emotes.CancelEmote()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        m:Thread(function()
            local bar = GAME.ProgressTimerBar('Réservoir', 'info')

            while session == s do
                DisableControlAction(0, rageE.Controls.INPUT_ATTACK, true)
                DisableControlAction(0, 37, true)

                bar:Percentage(s.reservoir / CFG.WaterCannon.tankCapacity)
                bar:Draw(14.0 + (m.IsScbaOn() and 10.0 or 0.0))

                s.spraying = not isMenuOpen() and IsDisabledControlPressed(0, rageE.Controls.INPUT_ATTACK)
                setSprayParticle(s.spraying and s.reservoir > 0)
           
                Wait(0)
            end
        end)

        while session == s do
            if not IsEntityPlayingAnim(Player.Ped, CFG.WaterCannon.animDict, CFG.WaterCannon.animName, 3) then
                TaskPlayAnim(Player.Ped, CFG.WaterCannon.animDict, CFG.WaterCannon.animName, 8.0, -8.0, -1, 50, 0, false, false, false)
            end

            if s.spraying and s.reservoir > 0 then
                applyWaterTick(s)
            end

            if not DoesEntityExist(s.vehicle) or #(Player.Coords - GetEntityCoords(s.vehicle)) > CFG.WaterCannon.maxDistance then
                disconnectWaterCannon('~r~Vous êtes trop loin du camion, la lance à eau s\'est débranchée.')
                break
            end

            Wait(250)
        end

        StopAnimTask(Player.Ped, CFG.WaterCannon.animDict, CFG.WaterCannon.animName, 1.0)
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        freeAnim()
        freePtfx()
    end)
end

local function startWaterRefill(vehicle, netId)
    m:EmitServerCb('requestWaterRefill', function(ok, payload)
        if not ok then
            GAME.Notification(m.Errors[payload] or m.Errors[m.MANAGE_ERRORS.UNKNOWN])
            return
        end

        refillingVehicle = vehicle
        SetVehicleUndriveable(vehicle, true)

        local startedAt = GetGameTimer()

        m:Thread(function()
            while refillingVehicle == vehicle do
                local progress = math.min(1.0, (GetGameTimer() - startedAt) / CFG.WaterCannon.refill.duration)
                GAME.MissionText(('%s: ~b~<b>%i</b>~s~%%'):format('Remplissage du réservoir', math.floor(progress * 100)))
                Wait(0)
            end
        end)
    end, netId)
end

local function connectWaterCannon(vehicle, netId)
    m:EmitServerCb('connectWaterCannon', function(ok, payload)
        if not ok then
            GAME.Notification(m.Errors[payload] or m.Errors[m.MANAGE_ERRORS.UNKNOWN])
            return
        end

        session = {
            vehicle = vehicle,
            netId = netId,
            reservoir = payload,
            spraying = false,
            sprayActive = false,
        }

        runSession()
    end, netId)
end

AddStateBagChangeHandler(m.WATER_ROPE_STATE, nil, function(bagName, _, value)
    local serverId = GAME.GetPlayerServerIdFromStateBagName(bagName)
    if serverId == 0 then
        return
    end

    if not value then
        stopRope(serverId)
        return
    end

    startRope(serverId, value)
end)

AddStateBagChangeHandler(m.WATER_SPRAY_STATE, nil, function(bagName, _, value)
    local serverId = GAME.GetPlayerServerIdFromStateBagName(bagName)
    if serverId == 0 then
        return
    end

    if value then
        startSprayFx(serverId)
    else
        stopSprayFx(serverId)
    end
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `water_cannon_item` then
        return
    end

    SetEntityCompletelyDisableCollision(netAttachedEntity.handle, false, true)

    local serverId = netAttachedEntity.toPlayerServerId
    propsByServerId[serverId] = netAttachedEntity
    startRope(serverId, Player(serverId).state[m.WATER_ROPE_STATE])
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= `water_cannon_item` then
        return
    end

    local serverId = netAttachedEntity.toPlayerServerId
    stopSprayFx(serverId)
    propsByServerId[serverId] = nil
end)

m:OnNet('forceDisconnectWaterCannon', function(vehicleNetId)
    if not session or session.netId ~= vehicleNetId then
        return
    end

    endSession()
    GAME.Notification('~r~La lance à eau a été débranchée.')
end)

m:OnNet('waterTankEmpty', function(vehicleNetId)
    if not session or session.netId ~= vehicleNetId then
        return
    end

    session.reservoir = 0
    GAME.Notification('~r~Réservoir vide !')
end)

m:OnNet('syncWaterReservoir', function(vehicleNetId, reservoir)
    if not session or session.netId ~= vehicleNetId then
        return
    end

    session.reservoir = reservoir
end)

m:OnNet('waterRefillDone', function(vehicleNetId, reservoir)
    if not refillingVehicle or NetworkGetNetworkIdFromEntity(refillingVehicle) ~= vehicleNetId then
        return
    end

    SetVehicleUndriveable(refillingVehicle, false)
    refillingVehicle = nil

    if session and session.netId == vehicleNetId then
        session.reservoir = reservoir
    end

    GAME.Notification('~g~Le réservoir a été rempli.')
end)

SEED.On('playerDied', function()
    disconnectWaterCannon()
end)

SEED.On('playerEnteredVehicle', function()
    if session then
        disconnectWaterCannon('~r~Vous êtes monté dans le camion, la lance à eau s\'est débranchée.')
    end
end)

SEED.On('weaponEquipped', function(_, weaponHash)
    if session and weaponHash ~= `WEAPON_UNARMED` then
        disconnectWaterCannon('~r~Vous avez équipé une arme, la lance à eau s\'est débranchée.')
    end
end)

local function toggleWaterCannon(ctx)
    local entity = ctx.entity

    if CPlayer().Weapon ~= `WEAPON_UNARMED` then
        GAME.Notification('Vous ne devez pas avoir d\'arme équipée pour utiliser la lance à eau.')
        return
    end

    if session then
        if session.vehicle == entity then
            disconnectWaterCannon()
        end

        return
    end

    connectWaterCannon(entity, NetworkGetNetworkIdFromEntity(entity))
end

local function refreshWaterCannonTargets()
    if truckTarget then
        truckTarget:Destroy()
        hydrantTarget:Destroy()
        truckTarget, hydrantTarget = nil, nil
    end

    truckTarget = target.Model(CFG.WaterCannon.truckModels, { distance = 2.5 })

    truckTarget:AddOption('Brancher la lance à eau', 'droplets')
        :ShowWhen(function()
            if CPlayer().InVehicle then
                return false
            end

            return jobsbuilder.Schema('firefighter'):IsActive()
        end)
        :UnlockWhen(function()
            if session then
                return false, 'Lance déjà branchée'
            end

            if not CPlayer().GetCharacterInventory():HasItem(m.WATER_CANNON_ITEM) then
                return false, 'Lance à eau requise'
            end

            return true
        end)
        :on('select', toggleWaterCannon)

    truckTarget:AddOption('Ranger la lance à eau', 'droplet')
        :ShowWhen(function(ctx)
            return not CPlayer().InVehicle and session ~= nil and session.vehicle == ctx.entity
        end)
        :on('select', toggleWaterCannon)

    hydrantTarget = target.Model(CFG.WaterCannon.refill.hydrantModels, { distance = 2.0 })

    hydrantTarget:AddOption('Remplir le camion', 'waves')
        :ShowWhen(function()
            return jobsbuilder.Schema('firefighter'):IsActive()
        end)
        :UnlockWhen(function(ctx)
            if refillingVehicle then
                return false, 'Remplissage en cours'
            end

            if session then
                return false, 'Lance à eau branchée'
            end

            if findNearbyFiretruck(GetEntityCoords(ctx.entity)) == nil then
                return false, 'Aucun camion à proximité'
            end

            return true
        end)
        :on('select', function(ctx)
            local hydrantCoords = GetEntityCoords(ctx.entity)
            local truck = findNearbyFiretruck(hydrantCoords)
            if not truck then
                GAME.Notification('~r~Aucun camion de pompier à proximité.')
                return
            end

            startWaterRefill(truck, NetworkGetNetworkIdFromEntity(truck))
        end)
end

m:On('settingsInit', refreshWaterCannonTargets)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'WaterCannon') then
        refreshWaterCannonTargets()
    end
end)
