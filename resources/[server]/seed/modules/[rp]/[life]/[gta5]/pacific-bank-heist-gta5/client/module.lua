--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pacific-bank-heist-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')
local inventory = Modules.Get('inventory')

local worldEditorMod = Modules.Get('world-editor')

local DEFAULT_VAULT_DOOR_HEADING <const> = 160.273

local unlockZones = {}
local doorHashes = {}
local trolleyZones = {}
local hackZone = nil

function m.SyncPacificDoors(doors)
    for spotIndex, doorStatus in pairs(doors or {}) do
        if doorStatus == 1 or doorStatus == 2 then
            local zone = unlockZones[spotIndex]

            if zone then
                zone:Destroy()
                unlockZones[spotIndex] = nil
            end
        end

        if doorHashes[spotIndex] then
            if doorStatus ~= 2 then
                DoorSystemSetOpenRatio(doorHashes[spotIndex], 0.0, false, true)
            end

            DoorSystemSetDoorState(doorHashes[spotIndex], doorStatus == 2 and 0 or 1, false, true)
        end
    end
end

function m.CreateUnlockSpots()
    for i = 1, #CFG.UnlockSpots do
        local spot = CFG.UnlockSpots[i]
        local zone = target.Circle({ coords = spot.zoneCoords, radius = 1.0 }, { mode = 'prompt' })

        zone:AddOption(i18n('pacific_heist_place_charge')):on('select', function()
            m:TriggerServerCallback('startDoorUnlock', function(err)
                if err then
                    if err == 0x2 then
                        GAME.Notification(i18n("pacific_heist_no_charge"))
                    end

                    return
                end

                m.PlantThermalCharge(spot, i)
            end, i)
        end)

        unlockZones[i] = zone
    end

    m.SyncPacificDoors(GlobalState.PacificDoorsStatus)
end

function m.RemoveUnlockSpots()
    for i, zone in pairs(unlockZones) do
        zone:Destroy()
        unlockZones[i] = nil
    end
end

local function registerSpotDoor(i)
    local spot = CFG.UnlockSpots[i]
    local doorHash = GetHashKey('PB_HEIST_DOOR_' .. i)

    if not IsDoorRegisteredWithSystem(doorHash) then
        local doorCoords = spot.doorCoords or (spot.door and spot.door.coords)
        local doorModel = spot.doorModel or (spot.door and spot.door.model)
        if type(doorModel) == 'string' then doorModel = GetHashKey(doorModel) end

        if not doorCoords or not doorModel then
            return nil
        end

        AddDoorToSystem(doorHash, doorModel, doorCoords.x, doorCoords.y, doorCoords.z, false, false, true)
    end

    doorHashes[i] = doorHash

    return doorHash
end

local function setDoorLocked(doorHash, locked)
    if locked then
        DoorSystemSetOpenRatio(doorHash, 0.0, false, true)
    end

    DoorSystemSetDoorState(doorHash, locked and 1 or 0, false, true)
end

function m.LockDoors()
    for i = 1, #CFG.UnlockSpots do
        local doorHash = registerSpotDoor(i)

        if doorHash then
            setDoorLocked(doorHash, true)
        end
    end
end

function m.ApplyDoorStates()
    local statuses = GlobalState.PacificDoorsStatus or {}

    for i = 1, #CFG.UnlockSpots do
        local doorHash = registerSpotDoor(i)

        if doorHash then
            setDoorLocked(doorHash, statuses[i] ~= 2)
        end
    end
end

local function turnToHeading(ped, heading)
    GAME.TurnTo(ped, heading, { timeout = 5000 })
end

local function createNetworkedHeistObject(model, coords)
    local p = promise.new()

    m:TriggerServerCallback('createObject', function(objectNet)
        local entity = GAME.GetEntityFromNetworkId(objectNet)
        p:resolve(entity)
    end, model, coords)

    return Citizen.Await(p)
end

function m.StartParticles(coords)
    local ptfxAsset <const> = 'scr_ornate_heist'

    RequestNamedPtfxAsset(ptfxAsset)
    while not HasNamedPtfxAssetLoaded(ptfxAsset) do
        Wait(100)
    end

    UseParticleFxAsset(ptfxAsset)

    local effect = StartParticleFxLoopedAtCoord('scr_heist_ornate_thermal_burn', coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 1.0, false, false, false)
    Wait(CFG.ThermalChargeDuration * 1000)
    StopParticleFxLooped(effect)
end

function m.PlantThermalCharge(spot, spotIndex)
    local playerPed = CPlayer().Ped
    local coords = spot.sceneCoords

    local dict <const> = 'anim@heists@ornate_bank@thermal_charge'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    turnToHeading(playerPed, coords.w)

    local bag = createNetworkedHeistObject(`hei_p_m_bag_var22_arm_s`, vec3(coords.x, coords.y, coords.z - 3.0))
    if bag == 0 then return end

    inventory.ClearHand()
    SetEntityCollision(bag, false, true)

    CPlayer.SetPedComponentVariation(5, 0, 0, 0)

    local bagScene = NetworkCreateSynchronisedScene(coords.x, coords.y, coords.z, 0.0, 0.0, GetEntityHeading(playerPed), 2, true, false, 1.0, 0.0, 1.0)

    NetworkAddPedToSynchronisedScene(playerPed, bagScene, dict, 'thermal_charge', 1.25, -1.5, 3341, 16, 1.25, 0)
    NetworkAddEntityToSynchronisedScene(bag, bagScene, dict, 'bag_thermal_charge', 1000.0, -1000.0, 0)
    NetworkStartSynchronisedScene(bagScene)
    ForceEntityAiAndAnimationUpdate(bag)

    freeAnimDict()

    Wait(0)

    local localScene = NetworkGetLocalSceneFromNetworkId(bagScene)
    while GetSynchronizedScenePhase(localScene) < 0.2 do
        Wait(0)
    end

    local thermite = GAME.SpawnObject(`hei_prop_heist_thermite`, vec3(coords.x, coords.y, coords.z + 0.2))

    SetEntityCollision(thermite, false, true)
    AttachEntityToEntity(thermite, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, 0)

    while GetSynchronizedScenePhase(localScene) < 0.75 do
        Wait(0)
    end

    m:EmitServer('deleteEntity', `hei_p_m_bag_var22_arm_s`)
    CPlayer.SetPedComponentVariation(5, GAME.ResolveOutfitValue(CPlayer().Ped, false, 5, CPlayer.IsPedMale() and 'Male_Heist:5' or 'Female_Heist:5'), 0, 0)
    DetachEntity(thermite, true, true)
    FreezeEntityPosition(thermite, true)
    NetworkStopSynchronisedScene(bagScene)

    m:EmitServer('createParticles', spotIndex)
    GAME.MissionText(i18n('pacific_heist_wait_door'), 5000)
    Wait(CFG.ThermalChargeDuration * 1000)

    GAME.DeleteEntity(thermite)
    m:EmitServer('unlockDoor', spotIndex)
end

function m.GetVaultDoor()
    return GetClosestObjectOfType(CFG.VaultCoords.x, CFG.VaultCoords.y, CFG.VaultCoords.z, 5.0, `v_ilev_bk_vaultdoor`)
end

function m.OpenVaultDoor(immediately)
    local vaultDoor = m.GetVaultDoor()
    if not DoesEntityExist(vaultDoor) then
        IO.Warn('Cannot get vaultDoor, probably too far from it ?')
        return
    end

    local maxHeading <const> = 50.0

    Entity(vaultDoor).state:set('isOpening', true)

    if not immediately then
        FreezeEntityPosition(vaultDoor, true)

        while true do
            Wait(0)

            local lastHeading = GetEntityHeading(vaultDoor)
            local finalHeading = lastHeading - 0.03
            SetEntityHeading(vaultDoor, finalHeading)

            if finalHeading <= maxHeading then
                break
            end
        end
    else
        SetEntityHeading(vaultDoor, maxHeading)
        FreezeEntityPosition(vaultDoor, true)
    end
end

local function startHacking()
    local spot = CFG.HackSpot
    local dict <const> = 'anim@heists@ornate_bank@hack'

    local player = CPlayer()
    local playerPed = player.Ped
    local playerCoords = player.Coords
    local panelObject = GetClosestObjectOfType(playerCoords.x, playerCoords.y, playerCoords.z, 2.0, `hei_prop_hei_securitypanel`)
    if not DoesEntityExist(panelObject) then
        IO.Warn('panelObject does not exist')
        return
    end

    local p = promise.new()

    m:TriggerServerCallback('startedHacking', function(err)
        p:resolve(err)
    end)

    local err = Citizen.Await(p)
    if err then
        if err == 0x2 then
            GAME.Notification(i18n("pacific_heist_no_hacking_kit"))
        elseif err == 0x3 then
            GAME.Notification(i18n("pacific_heist_panel_in_use"))
        end

        return
    end

    inventory.SetInventoryOpenable(false)

    local behindPlayerCoords = vec3(playerCoords.x, playerCoords.y, playerCoords.z - 3.0)
    local bag = createNetworkedHeistObject(`hei_p_m_bag_var22_arm_s`, behindPlayerCoords)
    local laptop = createNetworkedHeistObject(`hei_prop_hst_laptop`, behindPlayerCoords)
    local card = createNetworkedHeistObject(`hei_prop_heist_card_hack_02`, behindPlayerCoords)
    if bag == 0 or laptop == 0 or card == 0 then return end

    SetEntityCollision(bag, false, true)
    SetEntityCollision(laptop, false, true)
    SetEntityCollision(card, false, true)

    turnToHeading(playerPed, spot.sceneHeading)
    local playerHeading = GetEntityHeading(playerPed)

    local animPos = GetOffsetFromEntityInWorldCoords(panelObject, 0.0, 0.07, 0.0)

    local netScene = NetworkCreateSynchronisedScene(animPos.x, animPos.y, animPos.z, 0.0, 0.0, playerHeading, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, netScene, dict, 'hack_enter', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, netScene, dict, 'hack_enter_bag', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(laptop, netScene, dict, 'hack_enter_laptop', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(card, netScene, dict, 'hack_enter_card', 8.0, -8.0, 0)

    local loopNetScene = NetworkCreateSynchronisedScene(animPos.x, animPos.y, animPos.z, 0.0, 0.0, playerHeading, 2, false, true, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, loopNetScene, dict, 'hack_loop', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, loopNetScene, dict, 'hack_loop_bag', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(laptop, loopNetScene, dict, 'hack_loop_laptop', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(card, loopNetScene, dict, 'hack_loop_card', 8.0, -8.0, 0)

    local exitNetScene = NetworkCreateSynchronisedScene(animPos.x, animPos.y, animPos.z, 0.0, 0.0, playerHeading, 2, false, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, exitNetScene, dict, 'hack_exit', 8.0, -1.5, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, exitNetScene, dict, 'hack_exit_bag', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(laptop, exitNetScene, dict, 'hack_exit_laptop', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(card, exitNetScene, dict, 'hack_exit_card', 8.0, -8.0, 0)

    CPlayer.SetPedComponentVariation(5, 0, 0, 0)
    NetworkStartSynchronisedScene(netScene)

    Wait(100)

    local localScene = NetworkGetLocalSceneFromNetworkId(netScene)
    while GetSynchronizedScenePhase(localScene) < 0.99 do
        IO.Debug('Waiting for enter scene to be done ...', localScene, GetSynchronizedScenePhase(localScene))
        Wait(0)
    end

    NetworkStartSynchronisedScene(loopNetScene)
    Wait(1500)

    local hacked = m.OpenHackingScaleform()
    NetworkStopSynchronisedScene(loopNetScene)
    NetworkStartSynchronisedScene(exitNetScene)

    if hacked then
        p = promise.new()
        m:TriggerServerCallback('openVaultDoor', function(success)
            p:resolve(success)
        end)
        if not Citizen.Await(p) then GAME.ClearMissionText() end
    else
        m:EmitServer('cancelledHacking')
    end

    Wait(0)

    local localExitNetScene = NetworkGetLocalSceneFromNetworkId(exitNetScene)
    while GetSynchronizedScenePhase(localExitNetScene) <= 0.99 do
        Wait(0)
    end

    inventory.SetInventoryOpenable(true)
    CPlayer.SetPedComponentVariation(5, GAME.ResolveOutfitValue(CPlayer().Ped, false, 5, CPlayer.IsPedMale() and 'Male_Heist:5' or 'Female_Heist:5'), 0, 0)

    m:EmitServer('deleteEntity', { `hei_p_m_bag_var22_arm_s`, `hei_prop_hst_laptop`, `hei_prop_heist_card_hack_02` })
end

function m.CreateHackSpot()
    local usedZones = GlobalState.PacificUsedZones or {}
    if usedZones['hacking'] then return end

    local spot = CFG.HackSpot
    local zone = target.Circle({ coords = spot.zoneCoords, radius = 1.0 }, { mode = 'prompt' })

    zone:AddOption(i18n('pacific_heist_hack_panel')):on('select', function()
        zone:PauseHelp()
        startHacking()
        zone:ResumeHelp()
    end)

    hackZone = zone
end

function m.RemoveHackingSpot()
    if hackZone then
        hackZone:Destroy()
        hackZone = nil
    end
end

local function startCamera(camXOffset)
    local playerPed = CPlayer().Ped
    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, camXOffset, 1.2, 0.2)

    DisplayRadar(false)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamFov(cam, 60.0)
    PointCamAtEntity(cam, playerPed, 0.0, 0.0, -0.1)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, false, 0)

    return cam
end

local function deleteCamera(cam)
    DisplayRadar(true)

    SetCamActive(cam, false)
    RenderScriptCams(false, false, 0, false, false, 0)
    GAME.DestroyCam(cam)
end

local function handleGrab(localGrabScene)
    SEED.Thread(function()
        local model = `hei_prop_heist_cash_pile`
        local player = CPlayer()

        local object = GAME.SpawnObject(model, player.Coords)
        SetEntityVisible(object, false)
        FreezeEntityPosition(object, true)
        SetEntityCollision(object, false, false)
        SetEntityInvincible(object, true)
        AttachEntityToEntity(object, player.Ped, GetPedBoneIndex(player.Ped, 60309), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, 0)
        m.cashObject = object

        local currentRate = 1.0
        local MAX_RATE <const> = 2.0

        local secondaryControl <const> = GAME.GetControl('context_secondary')
        local helpText <const> = i18n('pacific_heist_grab_faster')

        while m.isGrabbing do
            Wait(0)

            if secondaryControl:JustPressed() and currentRate < MAX_RATE then
                currentRate = (currentRate + 0.1)
                SetSynchronizedSceneRate(localGrabScene, currentRate)
            end

            if HasAnimEventFired(player.Ped, `CASH_APPEAR`) then
                SetEntityVisible(object, true)
            elseif HasAnimEventFired(player.Ped, `RELEASE_CASH_DESTROY`) then
                SetEntityVisible(object, false)
            end

            if currentRate < MAX_RATE then
                GAME.HelpText(helpText)
            end
        end
    end)
end

local function startCashGrabbing(trolley, index)
    local dict <const> = 'anim@heists@ornate_bank@grab_cash'

    local player = CPlayer()
    local playerPed = player.Ped
    local playerCoords = player.Coords

    local trolleyEntity = GAME.GetEntityFromNetworkId(GlobalState.TrolleysNets[index])
    if trolleyEntity == 0 then return end

    inventory.SetInventoryOpenable(false)

    local behindPlayerCoords = vec3(playerCoords.x, playerCoords.y, playerCoords.z - 3.0)
    local bag = createNetworkedHeistObject(`hei_p_m_bag_var22_arm_s`, behindPlayerCoords)
    if bag == 0 then return end

    m.isGrabbing = true
    SetEntityCollision(bag, false, true)

    CPlayer.SetPedComponentVariation(5, 0, 0, 0)

    local trolleyCoords = GetEntityCoords(trolleyEntity)

    local introScene = NetworkCreateSynchronisedScene(trolleyCoords.x, trolleyCoords.y, trolleyCoords.z, 0.0, 0.0, trolley.coords.w, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, introScene, dict, 'intro', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, introScene, dict, 'bag_intro', 8.0, -8.0, 0)

    local grabScene = NetworkCreateSynchronisedScene(trolleyCoords.x, trolleyCoords.y, trolleyCoords.z, 0.0, 0.0, trolley.coords.w, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, grabScene, dict, 'grab', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, grabScene, dict, 'bag_grab', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(trolleyEntity, grabScene, dict, 'cart_cash_dissapear', 8.0, -8.0, 0)

    local exitScene = NetworkCreateSynchronisedScene(trolleyCoords.x, trolleyCoords.y, trolleyCoords.z, 0.0, 0.0, trolley.coords.w, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, exitScene, dict, 'exit', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, exitScene, dict, 'bag_exit', 1000.0, -8.0, 0)
    NetworkStartSynchronisedScene(introScene)
    Wait(100)

    local cam = startCamera(trolley.camXOffset or (trolley.cam and trolley.cam.xOffset) or -0.5)

    local localIntroScene = NetworkGetLocalSceneFromNetworkId(introScene)
    while DoesEntityExist(trolleyEntity) and GetSynchronizedScenePhase(localIntroScene) < 0.99 do
        IO.Debug('Waiting for intro scene to be done', localIntroScene, GetSynchronizedScenePhase(localIntroScene))
        Wait(0)
    end

    NetworkStartSynchronisedScene(grabScene)
    Wait(0)

    local localGrabScene = NetworkGetLocalSceneFromNetworkId(grabScene)
    handleGrab(localGrabScene)

    while DoesEntityExist(trolleyEntity) and GetSynchronizedScenePhase(localGrabScene) < 0.99 do
        Wait(0)
    end

    m:EmitServer('stopGrabbing', index)
    if m.cashObject then GAME.DeleteEntity(m.cashObject) end
    deleteCamera(cam)
    inventory.SetInventoryOpenable(true)

    NetworkStartSynchronisedScene(exitScene)
    Wait(0)

    local localExitScene = NetworkGetLocalSceneFromNetworkId(exitScene)
    while GetSynchronizedScenePhase(localExitScene) < 0.99 do
        Wait(0)
    end

    m:EmitServer('deleteEntity', `hei_p_m_bag_var22_arm_s`)
    CPlayer.SetPedComponentVariation(5, GAME.ResolveOutfitValue(CPlayer().Ped, false, 5, CPlayer.IsPedMale() and 'Male_Heist:5' or 'Female_Heist:5'), 0, 0)
    m.isGrabbing = false
end

function m.CreateTrolleyZones()
    local usedZones = GlobalState.PacificUsedZones or {}
    IO.Debug('Create trolley zones')

    for i = 1, #CFG.Trolleys do
        local trolley = CFG.Trolleys[i]

        if not usedZones['trolley_' .. i] then
            local zone = target.Circle({ coords = trolley.coords.xyz, radius = 1.0 }, { mode = 'prompt' })

            zone:AddOption(i18n('grab_the_money')):on('select', function()
                m:TriggerServerCallback('startedCashGrabbing', function(success)
                    if not success then return end
                    startCashGrabbing(trolley, i)
                end, i)
            end)

            trolleyZones[i] = zone
        end
    end
end

function m.RemoveTrolleyZones()
    for i, zone in pairs(trolleyZones) do
        zone:Destroy()
        trolleyZones[i] = nil
    end
end

function m.RemoveUsedZones(usedZones)
    usedZones = usedZones or {}
    if usedZones['hacking'] then
        m.RemoveHackingSpot()
    end

    for i, zone in pairs(trolleyZones) do
        if usedZones['trolley_' .. i] then
            zone:Destroy()
            trolleyZones[i] = nil
        end
    end
end

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'UnlockSpots') then
        local wasSpawned = next(unlockZones) ~= nil

        m.RemoveUnlockSpots()
        m.LockDoors()

        if wasSpawned then
            m.CreateUnlockSpots()
        end
    end

    if worldEditorMod.HasSettingChanged(changed, 'HackSpot') and hackZone then
        m.RemoveHackingSpot()
        m.CreateHackSpot()
    end

    if worldEditorMod.HasSettingChanged(changed, 'Trolleys') and next(trolleyZones) then
        m.RemoveTrolleyZones()
        m.CreateTrolleyZones()
    end
end)

function m.ResetVaultDoor()
    local vaultDoor = m.GetVaultDoor()

    if DoesEntityExist(vaultDoor) then
        IO.Debug('Reset vault door heading to', DEFAULT_VAULT_DOOR_HEADING)
        SetEntityHeading(vaultDoor, DEFAULT_VAULT_DOOR_HEADING)
        FreezeEntityPosition(vaultDoor, true)

        local entityState = Entity(vaultDoor).state
        if entityState.isOpening then
            entityState:set('isOpening', nil)
        end
    end
end