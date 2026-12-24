--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

local CFG = m:CFG()

local inventoryMod = Modules.Get('inventory')
local environment = Modules.Get('environment')
local worldEditorMod = Modules.Get('world-editor')
local target = Modules.Get('target')
local vehicleMod = Modules.Get('vehicle')

local CONTROL_FLAGS <const> = (1 << 8) + (1 << 9)

local lastAimTime = 0
local lastReloadTime = 0
local lastShootTime = 0

local UNREGISTERED_WEAPON_PARAMETERS <const> = { anim = true }

local function getWeaponExtraInfo(weaponHash)
    local weapon = weaponHash and m.GetWeapon(weaponHash)
    if not weapon then
        return UNREGISTERED_WEAPON_PARAMETERS
    end

    return weapon.parameters
end

local weaponsWithDamageModifier = {}

function m.ApplyWeaponDamageModifier(weapon)
    local damageModifier = weapon.parameters.damageModifier

    if damageModifier then
        weaponsWithDamageModifier[weapon.hash] = true
        SetWeaponDamageModifier(weapon.hash, damageModifier)
    elseif weaponsWithDamageModifier[weapon.hash] then
        weaponsWithDamageModifier[weapon.hash] = nil
        SetWeaponDamageModifier(weapon.hash, 1.0)
    end
end

function m.RefreshWeaponsDamageModifiers()
    for _, weapon in pairs(m.Weapons) do
        m.ApplyWeaponDamageModifier(weapon)
    end
end

function m.GetWeaponExtraInfo(hash)
    return getWeaponExtraInfo(hash)
end

local disabledMeleeActions <const> = {
    `ACT_stealth_kill_a`,
    `ACT_stealth_kill_a_gardener`,
    `ACT_stealth_kill_b`,
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_weapon`,

    `AR_stealth_kill_a`,
    `AR_stealth_kill_a_gardener`,
    `AR_stealth_kill_b`,
    `AR_stealth_kill_c`,
    `AR_stealth_kill_d`,
    `AR_stealth_kill_knife`,
    `AR_stealth_kill_bat`,
    `AR_stealth_kill_small_wpn`,

    `ACT_failed_takedown_front`,
    `ACT_takedown_front_a`,
    `ACT_takedown_front_b`,
    `ACT_takedown_front_c`,
    `ACT_takedown_front_d`,
    `ACT_takedown_front_e`,
    `ACT_takedown_front_g`,
    `ACT_takedown_front_h`,
    `ACT_failed_takedown_rear`,
    `ACT_takedown_rear_a`,
    `ACT_takedown_rear_b`,
    `ACT_takedown_rear_c`,

    `ACT_takedown_front_psycho`,
    `ACT_takedown_front_psycho_b`,
    `ACT_takedown_front_psycho_c`,
    `ACT_takedown_rear_psycho`,
    `ACT_takedown_rear_psycho_b`,
    `ACT_takedown_rear_psycho`,

    `ACT_takedown_front_armed_long`,
    `ACT_takedown_front_armed_short`,
    `ACT_takedown_front_armed_long_vs_ai`,
    `ACT_takedown_front_armed_short_vs_ai`,
    `ACT_takedown_rear_armed_long`,
    `ACT_takedown_rear_armed_short`,

    `AR_failed_takedown_front`,
    `AR_takedown_front_a`,
    `AR_takedown_front_b`,
    `AR_takedown_front_c`,
    `AR_takedown_front_d`,
    `AR_takedown_front_e`,
    `AR_takedown_front_g`,
    `AR_takedown_front_h`,
    `AR_failed_takedown_rear`,
    `AR_takedown_rear`,
    `AR_takedown_rear_b`,
    `AR_takedown_rear_c`,

    `AR_failed_takedown_front_small_wpn`,
    `AR_takedown_front_small_wpn`,
    `AR_failed_takedown_rear_small_wpn`,
    `AR_takedown_rear_small_wpn`,

    `AR_takedown_front_pistol`,
    `AR_takedown_rear_pistol`,

    `AR_takedown_front_rifle`,
    `AR_takedown_rear_rifle`,

    `AR_takedown_front_thrown`,
    `AR_takedown_rear_thrown`,

}

local fuelPromptsActive = false
local refuelBusy = false
local REFUEL_VEHICLE_LABEL = i18n("weapons_refuel_vehicle")

local FUEL_PROMPT_REACH <const> = 3.0
local FUEL_PROMPT_HINT <const> = 8.0
local FUEL_PROMPT_SCAN_RANGE <const> = 15.0

local function refuelVehicleWithPetrolCan(vehicle)
    local weaponName, weaponUniqueId = m.activeWeapon.name, m.activeWeapon.uid
    local weaponInvItem = m.activeWeapon.item
    if vehicleMod.IsVehicleElectric(vehicle) then
        GAME.Notification(i18n("weapons_vehicle_electric"))
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification(i18n("cannot_refuel_vehicle"))
        return
    end

    target.Pause('weapons')
    refuelBusy = true

    local shouldGoToCoords = true
    local animPlayerPedCoords = nil

    local vehicleModel = GetEntityModel(vehicle)
    if not IsThisModelABoat(vehicleModel) and not IsThisModelAJetski(vehicleModel) then
        local boneIndex = GetEntityBoneIndexByName(vehicle, 'wheel_lr')

        if boneIndex ~= -1 then
            local boneCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)

            local vehicleCoords = GetEntityCoords(vehicle)
            local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.7, 0.0, 0.0)

            animPlayerPedCoords = vec3((boneCoords + (vehicleCoords - vehicleOffsetCoords)).xy, CPlayer().Coords.z)
        else
            local vehicleCoords = GetEntityCoords(vehicle)
            local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.7, 1.0, 0.0)

            animPlayerPedCoords = vec3(vehicleCoords.x, vehicleCoords.y, vehicleOffsetCoords.z)
        end
    else
        shouldGoToCoords = false
        animPlayerPedCoords = CPlayer().Coords
    end

    local fuelPoint <const> = vehicleMod.GetVehicleFuelPoint(vehicle, animPlayerPedCoords)
    local animPlayerPedHeading <const> = GetHeadingFromVector_2d(fuelPoint.x - animPlayerPedCoords.x, fuelPoint.y - animPlayerPedCoords.y)

    local idleDict <const> = 'timetable@gardener@filling_can'
    local freeIdleDict = GAME.RequestAnimDict(idleDict)

    GAME.StartPedSequenceTask(CPlayer().Ped, function(sequenceId)
        if shouldGoToCoords then
            TaskGoStraightToCoord(sequenceId, animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 1.0, 3000, animPlayerPedHeading, 0.0)
        end

        TaskPlayAnimAdvanced(sequenceId, idleDict, 'gar_ig_5_filling_can', animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading - 45.0, 2.0, 8.0, -1, rageE.AF.LOOPING, 0.0, 2, 0)
    end, shouldGoToCoords and 1 or 0)

    local refuelingDict <const> = 'weapon@w_sp_jerrycan'
    local freeRefuelingDict = GAME.RequestAnimDict(refuelingDict)

    m:Thread(function()
        local isRefueling = false
        local lastLitterDrawnTimer = 0
        local littersPutInVehicle = 0

        local hintId <const> = GAME.NewHelpTextId and GAME.NewHelpTextId() or nil
        local cancelActionKeys = { 30, 31, 32, 33, 34, 35 }

        while true do
            if m.activeWeapon?.name ~= weaponName or m.activeWeapon?.uid ~= weaponUniqueId then
                break
            end

            local playerPed = CPlayer().Ped
            local playerCoords = CPlayer().Coords
            local vehicleCoords = GetEntityCoords(vehicle)

            if #(playerCoords - vehicleCoords) > 5.0 then
                GAME.Notification(i18n("weapons_too_far_from_vehicle"))
                break
            end

            SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)

            DisableControlAction(0, 22, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisablePlayerFiring(playerPed, true)

            local cancelActionKeyPressed = false

            for i = 1, #cancelActionKeys do
                if IsDisabledControlPressed(0, cancelActionKeys[i]) then
                    cancelActionKeyPressed = true
                    break
                end
            end

            if cancelActionKeyPressed then
                break
            end

            if not isRefueling then
                GAME.HelpText(i18n("weapons_hold_to_refuel"), nil, nil, hintId)

                if IsDisabledControlJustPressed(0, 24) then
                    isRefueling = true
                    lastLitterDrawnTimer = GetGameTimer()

                    StopAnimTask(playerPed, idleDict, 'gar_ig_5_filling_can', 4.0)
                    local animFlags = rageE.AF.LOOPING | rageE.AF.UPPERBODY
                    SetEntityHeading(playerPed, animPlayerPedHeading)
                    TaskPlayAnimAdvanced(CPlayer().Ped, refuelingDict, "fire", animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading, 4.0, 8.0, -1, animFlags, 0.0, 0, 0)
                end
            else
                local vehicleNewFuelLevel = vehicleMod.GetVehicleFuelLevel(vehicle) + littersPutInVehicle
                local vehicleFuelCapacity <const> = vehicleMod.GetVehicleMaxFuelLevel(vehicle)

                if (weaponInvItem.extra.litters or 0) <= 0 then
                    GAME.HelpText(i18n("weapons_jerrycan_empty"), nil, nil, hintId)
                elseif vehicleNewFuelLevel < vehicleFuelCapacity then
                    local timeNow = GetGameTimer()
                    GAME.HelpText(i18n("weapons_refueling", vehicleNewFuelLevel, math.floor(vehicleFuelCapacity)), nil, nil, hintId)

                    if lastLitterDrawnTimer + 1000 < timeNow then
                        lastLitterDrawnTimer = timeNow

                        local poured <const> = math.min(1, weaponInvItem.extra.litters)
                        weaponInvItem.extra.litters = weaponInvItem.extra.litters - poured
                        littersPutInVehicle = littersPutInVehicle + poured
                    end
                else
                    GAME.HelpText(i18n("weapons_vehicle_full"), nil, nil, hintId)
                end

                if IsDisabledControlJustReleased(0, 24) then
                    isRefueling = false

                    StopAnimTask(playerPed, refuelingDict, "fire", -4.0)
                    local animFlags = rageE.AF.UPPERBODY
                    TaskPlayAnimAdvanced(playerPed, refuelingDict, "fire_outro", animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading, 8.0, 8.0, 1000, animFlags, 0.0, 0, 0)
                    GAME.HelpText(i18n("weapons_hold_to_refuel"), 1200, nil, hintId)
                    Wait(1000)
                    TaskPlayAnimAdvanced(CPlayer().Ped, idleDict, 'gar_ig_5_filling_can', animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading - 45.0, 2.0, 8.0, -1, rageE.AF.LOOPING, 0.0, 2, 0)
                    SetEntityAnimCurrentTime(CPlayer().Ped, idleDict, 'gar_ig_5_filling_can', 0.0)
                end
            end

            Wait(0)
        end

        if littersPutInVehicle > 0 then
            local vehicleNetId, vehicleFuelLevel, vehicleFuelCapacity = 0, 0.0, 0.0

            if DoesEntityExist(vehicle) then
                vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)
                vehicleFuelLevel = vehicleMod.GetVehicleFuelLevel(vehicle)
                vehicleFuelCapacity = vehicleMod.GetVehicleMaxFuelLevel(vehicle)
            end

            m:EmitServerCb('canisterPoured', function(canLitters)
                if canLitters then
                    weaponInvItem:SetExtra('litters', canLitters)
                end
            end, weaponName, weaponUniqueId, vehicleNetId, vehicleFuelLevel, vehicleFuelCapacity, littersPutInVehicle)
        end

        freeIdleDict()
        freeRefuelingDict()

        ClearPedTasks(CPlayer().Ped)
        SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)

        refuelBusy = false
        target.Resume('weapons')
    end)
end

local function fuelPointOffset(vehicle)
    local point <const> = vehicleMod.GetVehicleFuelPoint(vehicle)

    return GetOffsetFromEntityGivenWorldCoords(vehicle, point.x, point.y, point.z)
end

local function makeFuelPrompt(vehicle)
    local bone <const>, lift <const> = vehicleMod.GetVehicleFuelBone(vehicle)

    return GAME.AddPrompt3D({
        text = REFUEL_VEHICLE_LABEL,
        entity = vehicle,
        bone = bone,
        offset = bone and lift or fuelPointOffset(vehicle),
        distance = FUEL_PROMPT_REACH,
        hintDistance = FUEL_PROMPT_HINT,
        enabled = function()
            return not refuelBusy
        end,
        onInteract = function()
            refuelVehicleWithPetrolCan(vehicle)
        end
    })
end

local function petrolCanEquippedTick()
    if not m.activeWeapon?.item?.extra?.litters then
        return
    end

    if fuelPromptsActive then
        return
    end

    fuelPromptsActive = true
    local weaponName, weaponUniqueId = m.activeWeapon.name, m.activeWeapon.uid
    local prompts = {}

    m:Thread(function()
        local nextScan = 0

        while m.activeWeapon?.name == weaponName and m.activeWeapon?.uid == weaponUniqueId do
            local now = GetGameTimer()

            if now >= nextScan then
                nextScan = now + 500

                local playerCoords = CPlayer().Coords
                local vehicles = GetGamePool('CVehicle')

                for i = 1, #vehicles do
                    local vehicle = vehicles[i]

                    if not prompts[vehicle] and #(playerCoords - GetEntityCoords(vehicle)) <= FUEL_PROMPT_SCAN_RANGE then
                        prompts[vehicle] = makeFuelPrompt(vehicle)
                    end
                end

                for vehicle, prompt in pairs(prompts) do
                    if not DoesEntityExist(vehicle) or #(playerCoords - GetEntityCoords(vehicle)) > FUEL_PROMPT_SCAN_RANGE + 5.0 then
                        prompt:Remove()
                        prompts[vehicle] = nil
                    end
                end
            end

            local followsPlayer = false

            for vehicle, prompt in pairs(prompts) do
                if not prompt.bone then
                    prompt.offset = fuelPointOffset(vehicle)
                    followsPlayer = true
                end
            end

            Wait(followsPlayer and 0 or 250)
        end

        for _, prompt in pairs(prompts) do
            prompt:Remove()
        end

        fuelPromptsActive = false
    end)
end

function m.GetTimeSinceLastAim(gameTimer)
    return (gameTimer or GetGameTimer()) - lastAimTime
end

function m.GetTimeSinceLastReload(gameTimer)
    return (gameTimer or GetGameTimer()) - lastReloadTime
end

function m.GetTimeSinceLastShoot(gameTimer)
    return (gameTimer or GetGameTimer()) - lastShootTime
end

local function isTriggerPulledOnEmptyClip(ped, weaponHash)
    local activeWeapon = m.activeWeapon
    if not activeWeapon or activeWeapon.lock then
        return false
    end

    local triggerPulled
    if CPlayer().InVehicle then
        triggerPulled = (IsControlPressed(0, 68) and IsControlJustPressed(0, 69))
            or (IsControlPressed(0, 91) and IsControlJustPressed(0, 92))
    else
        triggerPulled = IsControlJustPressed(0, 24)
    end

    if not triggerPulled or not m.IsWeaponItemActive(weaponHash, activeWeapon.name, activeWeapon.uid) then
        return false
    end

    local weapon = m.GetWeapon(activeWeapon.name)
    if GlobalCFG.WeaponsGroups[weapon.group]?.noAmmo or weapon.parameters.infiniteAmmo or m.IsActiveWeaponWornOut() then
        return false
    end

    return GetAmmoInPedWeapon(ped, weaponHash) == 0
end

m:OnStart(function()
    m:Thread(function()
        SetWeaponsNoAutoreload(true)
        SetWeaponsNoAutoswap(true)
        SetFlashLightKeepOnWhileMoving(true)

        m.RefreshWeaponsDamageModifiers()

        for i = 1, #disabledMeleeActions do
            RemoveStealthKill(disabledMeleeActions[i], false)
        end
    end)

    local canFire = true
    local animFlowIds = IID.NewFactory()

    local function disablePlayerFiring()
        if not canFire then
            return
        end

        canFire = false

        m:ThreadNow(function()
            while not canFire do
                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)
                DisablePlayerFiring(CPlayer().Ped, true)
                Wait(0)
            end
        end)
    end

    local function enablePlayerFiring(flowId)
        if animFlowIds.idTracker == flowId then
            canFire = true
        end
    end

    function m.IsWeaponAnimPlaying()
        return not canFire
    end

    function m.ResetWeaponAnimFiring()
        animFlowIds:NextId()
        canFire = true
    end

    function m.PlayWeaponAnim(oldWeaponHash, newWeaponHash, outroPlayed, introPlayed)
        local pedParachuteState = GetPedParachuteState(CPlayer().Ped)

        if not CPlayer().Exist or CPlayer().Dead or not CPlayer().OnFoot or pedParachuteState == 1 or pedParachuteState == 2 then
            if outroPlayed then outroPlayed() end
            if introPlayed then introPlayed() end
            return
        end

        oldWeaponHash, newWeaponHash = normalizeHash(oldWeaponHash), normalizeHash(newWeaponHash)
        local outroStyle = getWeaponExtraInfo(oldWeaponHash)?.anim and m.GetWeaponStyle(oldWeaponHash, 'holster')
        local introStyle = getWeaponExtraInfo(newWeaponHash)?.anim and m.GetWeaponStyle(newWeaponHash, 'draw')

        if not introStyle and not outroStyle then
            if outroPlayed then outroPlayed() end
            if introPlayed then introPlayed() end
            return
        end

        local flowId = animFlowIds:NextId()

        disablePlayerFiring()

        local outroAt = 0

        if outroStyle then
            outroAt = m.PlayWeaponStyleClip(CPlayer().Ped, outroStyle)
            Wait(outroAt)
        end

        if outroPlayed and not outroPlayed() then
            introStyle = nil
        elseif outroStyle then
            Wait(m.WEAPON_STYLE_WINDOWS.holster - outroAt)
        end

        if introStyle then
            local introAt = m.PlayWeaponStyleClip(CPlayer().Ped, introStyle)
            Wait(introAt)

            if introPlayed then introPlayed() end
            Wait(m.WEAPON_STYLE_WINDOWS.draw - introAt)

            m.StopWeaponStyleClip(CPlayer().Ped, introStyle)
            enablePlayerFiring(flowId)
        else
            if introPlayed then introPlayed() end

            if outroStyle then
                m.StopWeaponStyleClip(CPlayer().Ped, outroStyle)
            end

            enablePlayerFiring(flowId)
        end
    end

    local function startBadAspectRatioTick()
        AddTextEntry('invalid_aspectratio', i18n('weapons_invalid_aspect_ratio'))
        local invalidRatioDetected = false

        while true do
            Wait(0)

            local screenResX, screenResY = GetActiveScreenResolution()
            local screenRatio = screenResX / screenResY

            local aspectRatio = GetAspectRatio(true)

            if aspectRatio <= 1.5 or screenRatio - aspectRatio > 0.15 then
                if not invalidRatioDetected then
                    invalidRatioDetected = true
                end

                SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)

                SetTextScale(0.0, 0.4)
                SetTextFont(0)
                SetTextColour(255, 255, 255, 255)
                SetTextDropshadow(0, 0, 0, 0, 255)
                SetTextDropShadow()
                SetTextOutline()
                SetTextCentre(true)

                BeginTextCommandDisplayText('invalid_aspectratio')
                EndTextCommandDisplayText(0.5, 0.5)

                DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 230)
            else
                if invalidRatioDetected then
                    invalidRatioDetected = false
                    SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)
                end
            end
        end
    end

    if not DEV then
        local function onPlayerSpawned(spawn, firstSpawn)
            if not firstSpawn then return end
            SEED.RemoveListener('playerSpawned', onPlayerSpawned)
            startBadAspectRatioTick()
        end

        SEED.On('playerSpawned', onPlayerSpawned)
    end

    m:Thread(function()
        local crosshairDisabled = false

        local lastPauseMenuExitedTime = 0
        local isPauseMenuMarkedActive = IsPauseMenuActive()

        local DISABLE_STRAFE <const> = CHECK_SERVER_ID("hurricane")

        while true do
            Wait(0)

            do
                local isPauseMenuActive = IsPauseMenuActive()
                if isPauseMenuMarkedActive ~= isPauseMenuActive then
                    isPauseMenuMarkedActive = isPauseMenuActive

                    if not isPauseMenuActive then
                        lastPauseMenuExitedTime = GetGameTimer()
                    end
                end
            end

            local PlayerWeapon = CPlayer().Weapon
            local PlayerPed = CPlayer().Ped

            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.DisablePlayerCombatRoll, true)

            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.PreventAllMeleeTakedowns, true)
            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.PreventAllStealthKills, true)

            if PlayerWeapon ~= `weapon_unarmed` and PlayerWeapon ~= `object` and PlayerWeapon ~= `weapon_object` and not IsPedArmed(PlayerPed, 1) then
                SetPlayerLockon(CPlayer().ID, false)

                DisableControlAction(0, 99, true)
                DisableControlAction(0, 100, true)

                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)

                local timeNow = GetGameTimer()

                if timeNow - lastPauseMenuExitedTime <= 600 then
                    DisableControlAction(0, 24)
                    DisableControlAction(0, 25)
                    DisableControlAction(0, 68)
                    DisableControlAction(0, 91)
                end

                if GAME.IsPressingAimControl() then
                    lastAimTime = timeNow
                end

                if IsPedReloading(PlayerPed) then
                    lastReloadTime = timeNow
                end

                if IsPedShooting(PlayerPed) then
                    lastShootTime = timeNow
                end

                local timeSinceLastAim = m.GetTimeSinceLastAim(timeNow)
                local timeSinceLastReload = m.GetTimeSinceLastReload(timeNow)

                local isAnyAimCam = IsAimCamActive() or IsAimCamThirdPersonActive() or IsFirstPersonAimCamActive()

                if (isAnyAimCam or timeSinceLastAim < 300) or timeSinceLastReload < 300 then
                    if DISABLE_STRAFE then
                        DisableControlAction(0, 21, true)
                    end
                end

                local Player = CPlayer()
                if Player.InVehicle then
                    if CFG.WeaponInHandInVehicle and not (GetCurrentPedWeapon(PlayerPed, false)) then
                        SetPedCurrentWeaponVisible(PlayerPed, true, false, false, false)
                    end
                end

                local weaponExtraData = getWeaponExtraInfo(PlayerWeapon)

                if weaponExtraData then
                    if weaponExtraData.infiniteAmmo then
                        SetPedInfiniteAmmo(PlayerPed, true, PlayerWeapon)
                        SetPedInfiniteAmmoClip(PlayerPed, true)
                    else
                        SetPedInfiniteAmmo(PlayerPed, false, PlayerWeapon)
                        SetPedInfiniteAmmoClip(PlayerPed, false)
                    end
                else
                    SetPedInfiniteAmmo(PlayerPed, false, PlayerWeapon)
                    SetPedInfiniteAmmoClip(PlayerPed, false)
                end

                if weaponExtraData then
                    if crosshairDisabled and not weaponExtraData.scoped then
                        HideHudComponentThisFrame(14)
                    end

                    if weaponExtraData.blockedInput and not CHECK_SERVER(eServerType.HURRICANE) then
                        for i = 1, #weaponExtraData.blockedInput do
                            DisableControlAction(0, weaponExtraData.blockedInput[i], true)
                        end
                    end

                    if CPlayer().Shooting then
                        if weaponExtraData.recoil then
                            SetWeaponRecoilShakeAmplitude(PlayerWeapon, weaponExtraData.recoil)
                        end
                    end
                end
            else
                SetPlayerLockon(CPlayer().ID, true)
            end

            if IsControlJustPressed(0, 45) or isTriggerPulledOnEmptyClip(PlayerPed, PlayerWeapon) then
                m.ReloadCurrentWeapon()
            end
        end
    end)
end)

local function setWeaponAmmo(ped, weaponHash, ammo)
    AddAmmoToPed(ped, weaponHash, 0)
    SetPedAmmo(ped, weaponHash, ammo)
end

local function equipWeaponExtra(ped, weapon, invItemExtra)
    local weaponHash = weapon.hash

    if invItemExtra.tintIdx then
        SetPedWeaponTintIndex(ped, weaponHash, invItemExtra.tintIdx)
    end

    local weaponComponents, weaponComponentsLen = m.GetInventoryItemExtraWeaponComponents(weapon, invItemExtra)

    for i = 1, weaponComponentsLen do
        local weaponComponent = weaponComponents[i]
        local componentType = GetWeaponComponentTypeModel(weaponComponent.hash)
        local freeModel = GAME.RequestModel(componentType)
        GiveWeaponComponentToPed(ped, weaponHash, weaponComponent.hash)
        freeModel()
    end

    if weapon.group ~= 'group_thrown' then
        local maxClipAmmo = GetMaxAmmoInClip(ped, weaponHash, true)
        maxClipAmmo = maxClipAmmo == 0 and 1500  or maxClipAmmo

        local ammo = invItemExtra.ammo or 0
        ammo = ammo > maxClipAmmo and maxClipAmmo or ammo

        setWeaponAmmo(ped, weaponHash, ammo)
        SetAmmoInClip(ped, weaponHash, ammo)
    elseif weapon.name == 'weapon_fireextinguisher' then
        SetPedAmmo(ped, weaponHash, invItemExtra.ammo or 0)
    end
end

m:OnNet('equip', function(weaponName, weaponUniqueId)
    local weapon = m.GetWeapon(weaponName)

    if not weapon or not weapon.hash then
        IO.Error(('[weapons] equip: unknown weapon %s'):format(tostring(weaponName)))
        m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_UNKNOWN`)
        return
    end

    local weaponHash = weapon.hash

    local signedWeaponHash = normalizeHash(weaponHash)
    local weaponExtraData = getWeaponExtraInfo(signedWeaponHash)

    if weaponExtraData?.safezoneAllowed then
        environment.AuthorizeWeaponInSafezone(signedWeaponHash)
    else
        if environment.IsInSafezone() then
            GAME.Notification(i18n('weapons_safezone'))
            m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_SAFEZONE`)
            return
        end
    end

    if CPlayer.GetResetFlag(E.PlayerResetFlags.BlockWeaponEquipment) then
        m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_UNKNOWN`)
        GAME.Notification(i18n('weapons_cannot_equip_now'))
        return
    end

    m.StopWeaponStylePreview()

    local requestId = m.ActiveWeaponChangeRequestIID:NextId()

    local invItemIdx, invItem = -1, nil
    local characterInventory = CPlayer.GetCharacterInventory()

    if characterInventory then
        local found, foundIdx, foundItem = pcall(inventoryMod.GetInventoryItem, weaponName, weaponUniqueId, characterInventory)
        if found and foundIdx then
            invItemIdx, invItem = foundIdx, foundItem
        end
    end

    if invItemIdx == -1 and inventoryMod.RequestInventoryResync then
        inventoryMod.RequestInventoryResync('equip: weapon item not found on the client')
    end

    local extra = invItemIdx ~= -1 and invItem and invItem.extra or nil

    local oldActiveWeapon = m.activeWeapon
    m.activeWeapon = { name = weaponName, uid = weaponUniqueId, lock = true, item = invItem }
    pcall(m.SyncWeaponAimClipsets)

    local oldWeapon = oldActiveWeapon and m.GetWeapon(oldActiveWeapon.name) or nil

    local equipFinished = false

    local function traceback(err)
        return debug.traceback(tostring(err), 2)
    end

    local function abortEquip(reason)
        if equipFinished then
            return
        end

        equipFinished = true
        IO.Error(('[weapons] equip of %s failed: %s'):format(tostring(weaponName), tostring(reason)))

        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return
        end

        if m.activeWeapon and m.activeWeapon.uid == weaponUniqueId then
            m.activeWeapon = nil
        end

        pcall(SetCurrentPedWeapon, CPlayer().Ped, `weapon_unarmed`, true)
        m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_UNKNOWN`)
    end

    local giveStarted = false

    local function giveWeaponUnsafe()
        local PlayerPed = CPlayer().Ped

        RemoveAllPedWeapons(PlayerPed, true)
        SetPedAmmo(PlayerPed, weaponHash, 0)

        local freeWeaponAsset = GAME.RequestWeaponAsset(weaponHash)
        GiveWeaponToPed(PlayerPed, weaponHash, weapon.group == 'group_thrown' and 1 or 0, false, true)
        freeWeaponAsset()

        if extra then
            local extraOk, extraErr = xpcall(equipWeaponExtra, traceback, PlayerPed, weapon, extra)
            if not extraOk then
                IO.Error(('[weapons] extra of %s not applied: %s'):format(tostring(weaponName), tostring(extraErr)))
            end
        end

        SetCurrentPedWeapon(PlayerPed, weaponHash, true)

        local uWeaponHash = ujoaat(weaponHash)
        local timeout = GetGameTimer() + 3000

        while ujoaat(CPlayer().Weapon) ~= uWeaponHash do
            if GetGameTimer() > timeout then
                SetCurrentPedWeapon(CPlayer().Ped, weaponHash, true)
                Wait(100)

                if ujoaat(GetSelectedPedWeapon(CPlayer().Ped)) ~= uWeaponHash then
                    error('the game did not select the weapon after 3 s')
                end

                break
            end

            Wait(0)
        end

        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId or not m.activeWeapon then
            equipFinished = true
            return
        end

        equipFinished = true
        m.activeWeapon.lock = false
        pcall(m.RefreshWeaponHandStyles)
        SEED.Emit('weaponEquipped', weaponName, weaponHash, weaponUniqueId)
    end

    local function giveWeapon()
        if giveStarted or m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return
        end

        giveStarted = true

        local ok, err = xpcall(giveWeaponUnsafe, traceback)
        if not ok then
            abortEquip(err)
        end
    end

    local animOk, animErr = xpcall(m.PlayWeaponAnim, traceback, oldWeapon?.hash or `weapon_unarmed`, weaponHash, function()
        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return false
        end

        if oldWeapon then
            local PlayerPed = CPlayer().Ped
            SetCurrentPedWeapon(PlayerPed, `weapon_unarmed`, true)
            RemoveWeaponFromPed(PlayerPed, oldWeapon.hash)
        end

        if
            m.GetCarriedWeaponChoiceSlot(weaponName, weaponUniqueId) or
            (oldActiveWeapon and m.GetCarriedWeaponChoiceSlot(oldActiveWeapon.name, oldActiveWeapon.uid))
        then
            m:EmitServer('refreshCarriedWeapons')
        end

        return true
    end, function()
        giveWeapon()
    end)

    if not animOk then
        IO.Error(('[weapons] draw animation of %s failed: %s'):format(tostring(weaponName), tostring(animErr)))

        if m.ResetWeaponAnimFiring then
            m.ResetWeaponAnimFiring()
        end

        giveWeapon()
    end
end)

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then return end

    inventory:on('item:extraUpdated', function(invItem, key, values)
        if invItem.category ~= 'weapon' then return end

        local weapon = m.GetWeapon(invItem.name)
        if not weapon then return end

        if key == 'tintIdx' then
            local PlayerWeapon = CPlayer().Weapon
            if not m.IsWeaponItemActive(PlayerWeapon, invItem.name, invItem.uniqueId) then
                return
            end

            SetPedWeaponTintIndex(CPlayer().Ped, PlayerWeapon, values.new or 0)
            return
        end

        if string.sub(key, 1, 3) ~= 'cs:' then return end

        local PlayerWeapon = CPlayer().Weapon
        if not m.IsWeaponItemActive(PlayerWeapon, invItem.name, invItem.uniqueId) then
            return
        end

        local componentName = string.sub(key, 4)
        local weaponComponent = weapon:GetComponent(componentName)
        if not weaponComponent then
            return
        end

        local ped <const> = CPlayer().Ped
        local ammo = GetAmmoInPedWeapon(ped, PlayerWeapon)

        if values.new then
            local componentType = GetWeaponComponentTypeModel(weaponComponent.hash)
            local freeModel = GAME.RequestModel(componentType)
            GiveWeaponComponentToPed(ped, PlayerWeapon, weaponComponent.hash)
            freeModel()
        else
            RemoveWeaponComponentFromPed(ped, PlayerWeapon, weaponComponent.hash)
        end

        setWeaponAmmo(ped, PlayerWeapon, ammo)
    end)
end)

m:OnNet('reload', function(weaponName, weaponUniqueId, clipName)
    local PlayerWeapon = CPlayer().Weapon
    if not m.IsWeaponItemActive(PlayerWeapon, weaponName, weaponUniqueId, true) then
        return
    end

    local clipCfg = GlobalCFG.WeaponsClips[clipName]
    if not clipCfg then
        return
    end

    local PlayerPed = CPlayer().Ped
    local clipSize = GetMaxAmmoInClip(PlayerPed, PlayerWeapon, false)
    local weaponId = ('%s|%s'):format(weaponName, weaponUniqueId)
    local queued = m.weaponStateUpdateQueue[weaponId]
    m:EmitServer('weaponStateUpdated', weaponName, weaponUniqueId, clipSize, queued and queued.durability or nil)
    m.weaponStateUpdateQueue[weaponId] = nil

    if m.activeWeapon and m.activeWeapon.item and m.activeWeapon.item.extra then
        m.activeWeapon.item.extra.ammo = clipSize
    end

    SetAmmoInClip(PlayerPed, PlayerWeapon, 0)
    SetPedAmmo(PlayerPed, PlayerWeapon, clipSize)
    MakePedReload(PlayerPed)
end)

function m.GetCarriedWeaponChoice(slot)
    local nameKvpKey = CPlayer.GetCharacterExclusiveKvpKey(('weapon_on_%s:name'):format(slot))
    local uniqueIdKvpKey = CPlayer.GetCharacterExclusiveKvpKey(('weapon_on_%s:unique_id'):format(slot))

    if not nameKvpKey or not uniqueIdKvpKey then
        return nil, nil
    end

    local nameChoice = GetResourceKvpString(nameKvpKey)
    local uniqueIdChoice = GetResourceKvpString(uniqueIdKvpKey)

    return nameChoice, uniqueIdChoice
end

function m.StoreCarriedWeaponChoice(slot, weaponName, weaponUniqueId)
    local nameKvpKey = CPlayer.GetCharacterExclusiveKvpKey(('weapon_on_%s:name'):format(slot))
    local uniqueIdKvpKey = CPlayer.GetCharacterExclusiveKvpKey(('weapon_on_%s:unique_id'):format(slot))

    if not nameKvpKey or not uniqueIdKvpKey then
        return
    end

    if weaponName and weaponUniqueId then
        SetResourceKvp(nameKvpKey, weaponName)
        SetResourceKvp(uniqueIdKvpKey, weaponUniqueId)
    else
        DeleteResourceKvp(nameKvpKey)
        DeleteResourceKvp(uniqueIdKvpKey)
    end
end

function m.GetCarriedWeaponChoiceSlot(weaponName, weaponUniqueId)
    local weapon = m.GetWeapon(weaponName)
    local slot = weapon and m.GetWeaponCarrySlot(weapon)

    if not slot then
        return nil
    end

    local nameChoice, uniqueIdChoice = m.GetCarriedWeaponChoice(slot)

    if nameChoice == weaponName and uniqueIdChoice == weaponUniqueId then
        return slot
    end

    return nil
end

local CARRY_ACTION_ICONS <const> = {
    back = 'briefcase-arrow-right',
    hip = 'pistol',
    belt = 'sword'
}

local FREEMODE_IS_MALE <const> = {
    [`mp_m_freemode_01` & 0xFFFFFFFF] = true,
    [`mp_f_freemode_01` & 0xFFFFFFFF] = false
}

local CARRY_PREVIEW_PED_MODEL <const> = `mp_m_freemode_01`

local carriedEntities = {}
local carriedSlotOfGroup = {}

local carryPlacementOverrides = {}

function m.ReadWeaponCarryBody(ped)
    local freemodeIsMale = FREEMODE_IS_MALE[GetEntityModel(ped) & 0xFFFFFFFF]
    local isFreemode = freemodeIsMale ~= nil
    local isMale = freemodeIsMale
    local scale = 1.0

    if not isFreemode then
        isMale = IsPedMale(ped)
    end

    if not isFreemode then
        local pelvis = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Pelvis, 0.0, 0.0, 0.0)
        local spine = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Spine3, 0.0, 0.0, 0.0)
        scale = math.min(1.25, math.max(0.8, #(spine - pelvis) / 0.303))
        scale = math.floor(scale * 100 + 0.5) / 100
    end

    local hasArmor = isFreemode and GetPedDrawableVariation(ped, rageE.PedComponent.Kevlar) > 0

    return m.GetWeaponCarryBody(isMale, scale, hasArmor)
end

function m.GetDefaultWeaponCarryAttach(weapon, entity, body)
    local slot, modelAxis = m.GetWeaponCarrySlot(weapon)
    local min, max = GetModelDimensions(GetEntityModel(entity))
    local bounds = #(max - min) > 0.05 and { min = min, max = max } or m.GetDefaultWeaponCarryBounds(slot)

    return m.GetWeaponCarryPlacement(slot, modelAxis, bounds, body)
end

function m.GetWeaponCarryBodyShift(weapon, entity, body)
    return m.GetDefaultWeaponCarryAttach(weapon, entity, body) - m.GetDefaultWeaponCarryAttach(weapon, entity, m.WEAPON_CARRY_REFERENCE_BODY)
end

function m.GetWeaponCarryAttach(weapon, entity, body)
    local override = carryPlacementOverrides[weapon.hashKey:lower()]

    if override then
        return override.offset + m.GetWeaponCarryBodyShift(weapon, entity, body), override.rotation
    end

    return m.GetDefaultWeaponCarryAttach(weapon, entity, body)
end

local function resolveCarriedWeaponAttach(netAttachedEntity)
    local slot = carriedSlotOfGroup[netAttachedEntity.group]
    local weapon = m.GetWeaponFromHash(netAttachedEntity.model)

    if not weapon or m.GetWeaponCarrySlot(weapon) ~= slot then
        return
    end

    local body = m.ReadWeaponCarryBody(netAttachedEntity.toEntity)

    netAttachedEntity.attach.offset, netAttachedEntity.attach.rotation = m.GetWeaponCarryAttach(weapon, netAttachedEntity.handle, body)
    carriedEntities[netAttachedEntity.id] = { entity = netAttachedEntity, backDepth = body.backDepth, sideDepth = body.sideDepth }
end

for _, slot in ipairs(m.WEAPON_CARRY_SLOTS) do
    local group = m.WEAPON_CARRY_PLACEMENTS[slot].group

    carriedSlotOfGroup[group] = slot
    SEED.SetNetAttachedAttachResolver(group, resolveCarriedWeaponAttach)
end

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    carriedEntities[netAttachedEntity.id] = nil
end)

local function getCarrierPed(netAttachedEntity)
    local player = GetPlayerFromServerId(netAttachedEntity.toPlayerServerId)

    if player == -1 then
        return netAttachedEntity.toEntity
    end

    return GetPlayerPed(player)
end

local function syncCarriedEntities()
    for id, carried in pairs(carriedEntities) do
        local entity = carried.entity
        local ped = getCarrierPed(entity)

        if not DoesEntityExist(entity.handle) then
            carriedEntities[id] = nil
        elseif DoesEntityExist(ped) then
            local body = m.ReadWeaponCarryBody(ped)

            if ped ~= entity.toEntity or body.backDepth ~= carried.backDepth or body.sideDepth ~= carried.sideDepth then
                IO.Debug('weapons:carry:reattach', entity.id, ped, GetEntityModel(ped), body.backDepth, body.sideDepth)
                entity.toEntity = ped
                SEED.ReattachNetAttachedEntity(entity)
            end
        end
    end
end

SEED.On('modelUpdated', syncCarriedEntities)

local function readConfigVector(value)
    local x, y, z = tonumber(value and value.x), tonumber(value and value.y), tonumber(value and value.z)

    if not x or not y or not z then
        return nil
    end

    return vec3(x + 0.0, y + 0.0, z + 0.0)
end

local function indexCarryPlacements()
    carryPlacementOverrides = {}

    for _, entry in ipairs(CFG.WeaponCarryPlacements or {}) do
        local offset = readConfigVector(entry.offset)

        if type(entry.weapon) == 'string' and offset and (offset.x ~= 0.0 or offset.y ~= 0.0 or offset.z ~= 0.0) then
            carryPlacementOverrides[entry.weapon:lower()] = {
                offset = offset,
                rotation = readConfigVector(entry.rotation) or vec3(0.0, 0.0, 0.0)
            }
        end
    end

    for id, carried in pairs(carriedEntities) do
        if DoesEntityExist(carried.entity.handle) then
            SEED.ReattachNetAttachedEntity(carried.entity)
        else
            carriedEntities[id] = nil
        end
    end
end

m:On('settingsInit', indexCarryPlacements)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'WeaponCarryPlacements') then
        indexCarryPlacements()
    end
end)

worldEditorMod.RegisterAttachPreview('weaponCarry', {
    Spawn = function(model, coords, heading)
        local weapon = m.GetWeapon(model)
        local slot = weapon and m.GetWeaponCarrySlot(weapon)

        if not slot then
            return nil
        end

        local ped = GAME.SpawnPed(CARRY_PREVIEW_PED_MODEL, coords, heading, false, true)
        SetPedDefaultComponentVariation(ped)
        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetEntityInvincible(ped, true)

        local freeWeaponAsset = GAME.RequestWeaponAsset(weapon.hash)
        local entity = CreateWeaponObject(weapon.hash, 0, coords.x, coords.y, coords.z, true, 1.0, 0, false, true)
        freeWeaponAsset()

        FreezeEntityPosition(entity, true)
        SetEntityCollision(entity, false, false)

        return {
            ped = ped,
            entity = entity,
            boneIndex = GetPedBoneIndex(ped, m.WEAPON_CARRY_PLACEMENTS[slot].boneTag),
            weapon = weapon
        }
    end,
    ToAttach = function(preview, offset, rotation)
        local body = m.ReadWeaponCarryBody(preview.ped)

        if not offset then
            return m.GetDefaultWeaponCarryAttach(preview.weapon, preview.entity, body)
        end

        return offset + m.GetWeaponCarryBodyShift(preview.weapon, preview.entity, body), rotation or vec3(0.0, 0.0, 0.0)
    end,
    FromAttach = function(preview, offset, rotation)
        return offset - m.GetWeaponCarryBodyShift(preview.weapon, preview.entity, m.ReadWeaponCarryBody(preview.ped)), rotation
    end
})

m:Thread(function()
    while true do
        syncCarriedEntities()

        Wait(next(carriedEntities) and 1000 or 2500)
    end
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end

    for _, slot in ipairs(m.WEAPON_CARRY_SLOTS) do
        local nameChoice, uniqueIdChoice = m.GetCarriedWeaponChoice(slot)

        if nameChoice and uniqueIdChoice then
            m:EmitServer('carriedWeaponChoice', slot, nameChoice, uniqueIdChoice)
        end
    end
end)

inventoryMod:On('item:addingActionsHook', function(invItem, item, actionAdded)
    if invItem.category ~= 'weapon' then
        return
    end

    local weapon = m.GetWeapon(invItem.name)
    local slot = weapon and m.GetWeaponCarrySlot(weapon)
    if not slot then
        return
    end

    actionAdded(('weapon_on_%s'):format(slot), i18n(('weapons_on_%s_toggle'):format(slot)), { icon = CARRY_ACTION_ICONS[slot] }, function(_, _)
        if m.GetCarriedWeaponChoiceSlot(invItem.name, invItem.uniqueId) then
            m.StoreCarriedWeaponChoice(slot, nil, nil)
            m:EmitServer('carriedWeaponChoice', slot, nil, nil)
        else
            m.StoreCarriedWeaponChoice(slot, invItem.name, invItem.uniqueId)
            m:EmitServer('carriedWeaponChoice', slot, invItem.name, invItem.uniqueId)
        end
    end)
end)

function m.IsClipFull(weaponName, weaponUniqueId)
    local PlayerWeapon = CPlayer().Weapon
    if not m.IsWeaponItemActive(PlayerWeapon, weaponName, weaponUniqueId, true) then
        return false, false
    end

    local PlayerPed = CPlayer().Ped
    local clipSize = GetMaxAmmoInClip(PlayerPed, PlayerWeapon, false)

    local hasWeapon = GetCurrentPedWeapon(PlayerPed, false)
    if not hasWeapon then
        SetPedCurrentWeaponVisible(PlayerPed, true, false, false, false)
    end

    local success, ammoInClip = GetAmmoInClip(PlayerPed, PlayerWeapon)

    if not hasWeapon then
        SetPedCurrentWeaponVisible(PlayerPed, false, false, false, false)
    end

    if not success then
        return false, IsPedReloading(PlayerPed)
    end

    return ammoInClip >= clipSize, IsPedReloading(PlayerPed)
end

m:OnNet('isClipFull', function(weaponName, weaponUniqueId)
    m:EmitServer('isClipFull:result', weaponUniqueId, m.IsClipFull(weaponName, weaponUniqueId))
end)

local function weaponAmmoTick(playerPed, playerWeapon)
    local playerWeaponAmmo = GetAmmoInPedWeapon(playerPed, playerWeapon)
    local clipSize = GetMaxAmmoInClip(playerPed, playerWeapon, false)
    local storedAmmo = math.min(m.activeWeapon.item.extra.ammo, clipSize)
    local weapon = m.GetWeapon(m.activeWeapon.name)

    if playerWeaponAmmo == storedAmmo and not weapon.parameters.infiniteAmmo then
        return
    end

    local shotsFired = math.max(1, storedAmmo - playerWeaponAmmo)
    m.RegisterActiveWeaponShot(playerWeaponAmmo, shotsFired)
end

local isRestitutePlayerWeaponRunning = nil
local function restitutePlayerWeapon(weapon, vehicle)
    local function onPlayerExitedVehicle(vehicleExited)
        if vehicleExited ~= vehicle then
            return
        end

        local invItemIdx, invItem = inventoryMod.GetInventoryItem(weapon.name, weapon.uid)
        if invItemIdx and invItem then
            local weaponUid = ('%s.%s'):format(weapon.name, weapon.uid)
            inventoryMod.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, weaponUid, 'use')
        end
    end

    isRestitutePlayerWeaponRunning = onPlayerExitedVehicle
    SEED.Once('playerExitedVehicle', onPlayerExitedVehicle)
end

function m.ActiveWeaponTick()
    local PlayerPed = CPlayer().Ped
    local PlayerWeapon = CPlayer().Weapon
    local weapon = m.GetWeapon(m.activeWeapon.name)

    if isRestitutePlayerWeaponRunning then
        SEED.RemoveListener('playerExitedVehicle', isRestitutePlayerWeaponRunning)
        isRestitutePlayerWeaponRunning = nil
    end

    if ujoaat(PlayerWeapon) ~= ujoaat(weapon.hash) then
        if m.activeWeapon.lock then
            return
        end

        if CHECK_SERVER(eServerType.HURRICANE) then
            if IsPedInAnyVehicle(PlayerPed, true) then
                restitutePlayerWeapon(m.activeWeapon, GetVehiclePedIsIn(PlayerPed, false))
            end
        end

        local oldActiveWeapon = m.activeWeapon
        m.UnequipWeapon(oldActiveWeapon.name)
        m:EmitServer('unequipped', oldActiveWeapon.name, oldActiveWeapon.uid, `REASON_UNKNOWN`)
        return
    end

    if weapon.group == 'group_thrown' then
        if GetAmmoInPedWeapon(PlayerPed, PlayerWeapon) > 0 then
            return
        end

        m:EmitServer('tryThrown', m.activeWeapon.name, m.activeWeapon.uid)
        m.activeWeapon = nil
        return
    end

    if PlayerWeapon == `weapon_petrolcan` then
        petrolCanEquippedTick()
    end

    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]
    if weaponGroupCfg.noAmmo or not weapon.ammo then
        return
    end

    if m.IsActiveWeaponBroken() then
        return
    end

    if not IsPedShooting(PlayerPed) then
        return
    end

    weaponAmmoTick(PlayerPed, PlayerWeapon)
end
