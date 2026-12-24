--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("driveby-gta5")

local worldEditorMod = Modules.Get('world-editor')

local weapons = Modules.Get("weapons")

local CFG <const> = m:CFG()
local INPUT_NEXT_CAMERA <const> = 0
local VIEW_MODE <const> = {
    THIRD_PERSON_NEAR = 0,
    THIRD_PERSON_MEDIUM = 1,
    THIRD_PERSON_FAR = 2,
    CINEMATIC = 3,
    FIRST_PERSON = 4
}

local VIEW_MODE_CONTEXT <const> = {
    ON_FOOT = 0,
    IN_VEHICLE = 1,
    ON_BIKE = 2,
    IN_BOAT = 3,
    IN_AIRCRAFT = 4,
    IN_SUBMARINE = 5,
    IN_HELI = 6,
    IN_TURRET = 7
}

local VEHICLES_VIEW_MODE_CONTEXTS <const> = {
    [VIEW_MODE_CONTEXT.IN_VEHICLE] = true,
    [VIEW_MODE_CONTEXT.ON_BIKE] = true,
    [VIEW_MODE_CONTEXT.IN_BOAT] = true,
    [VIEW_MODE_CONTEXT.IN_AIRCRAFT] = true,
    [VIEW_MODE_CONTEXT.IN_SUBMARINE] = true,
    [VIEW_MODE_CONTEXT.IN_HELI] = true,
    [VIEW_MODE_CONTEXT.IN_TURRET] = true
}

local cam
local isRunning = false

local function isAiming()
    return IsControlPressed(0, rageE.Controls.INPUT_AIM)
        or IsControlPressed(0, rageE.Controls.INPUT_VEH_AIM)
        or IsControlPressed(0, rageE.Controls.INPUT_VEH_PASSENGER_AIM)
end

local debugMode = false
local function dprint(fmt, ...)
    if debugMode then
        print("[driveby] " .. fmt:format(...))
    end
end

RegisterCommand("driveby_debug", function()
    debugMode = not debugMode
    print(("[driveby] debug %s"):format(debugMode and "on" or "off"))
end, false)

local function setClipset(ped, clipSet, noSync)
    if noSync == nil and LocalPlayer.state.driveByClipset ~= clipSet then
        LocalPlayer.state:set("driveByClipset", clipSet, true)
    end

    dprint("setClipset ped=%s clipset=%s noSync=%s aiming=%s", ped, tostring(clipSet), tostring(noSync), GAME.IsPressingAimControl())

    if clipSet == nil then
        ClearPedDriveByClipsetOverride(ped)
    else
        local full = m.CLIPSET_PREFIX .. clipSet
        dprint("requesting animset %s loaded=%s", full, HasAnimSetLoaded(full))
        local freeAnimSet = GTA5.RequestAnimSet(full)
        dprint("animset %s loaded=%s -> SetPedDriveByClipsetOverride", full, HasAnimSetLoaded(full))
        SetPedDriveByClipsetOverride(ped, full)
        freeAnimSet()
    end
end

local function applyDriveBy()
    local player = CPlayer()
    SetPlayerCanDoDriveBy(player.ID, CFG.AllowDriveBy)
    OverridePedsUseDefaultDriveByClipset(CFG.AllowDriveBy and m.HasAsset())

    setClipset(player.Ped, nil)
end

m:On('settingsInit', applyDriveBy)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'AllowDriveBy') then
        applyDriveBy()
    end
end)

local function isAllowed(player)
    if not CFG.AllowDriveBy or not m.HasAsset() then
        return false
    end

    if player.IsDriver then
        return false
    end

    local vehicleClass = GetVehicleClass(player.Vehicle)
    if CFG.BlacklistedClass[vehicleClass] ~= nil then
        return false
    end

    local weaponGroup = GetWeapontypeGroup(player.Weapon)
    local allowed = CFG.AllowedWeaponGroups[weaponGroup] ~= nil
    if not allowed then
        dprint("isAllowed=false weapon=%s group=%s", player.Weapon, weaponGroup)
    end
    return allowed
end

local cPed
local cSeat
local cVehicle
local cVehicleModel
local function findSeatIndex()
    for i = -1, GetVehicleModelNumberOfSeats(cVehicleModel) - 2 do
        local pedInSeat = GetPedInVehicleSeat(cVehicle, i)
        if cPed == pedInSeat then
            return i
        end
    end

    return nil
end

m.Anims = {}

local animsDirty = false
local animsLoaded = false
local pendingAnimUpdates = nil

local function setAnims(model, seats)
    local hashed = nil

    if seats then
        hashed = {}

        for seat, clipset in pairs(seats) do
            hashed[tonumber(seat)] = clipset
        end
    end

    m.Anims[joaat(model)] = hashed
    animsDirty = true
end

function m.EnsureAnimsLoaded()
    if animsLoaded then
        return
    end

    animsLoaded = true
    local updates = pendingAnimUpdates
    pendingAnimUpdates = nil

    for model, seats in pairs(Utils.LoadJsonFile(CURRENT_RESOURCE, ("%s/data/anims.json"):format(m:GetPath())) or {}) do
        setAnims(model, seats)
    end

    if updates then
        for model, seats in pairs(updates) do
            setAnims(model, seats or nil)
        end
    end
end

m:OnNet("anims:update", function(model, seats)
    if animsLoaded then
        setAnims(model, seats or nil)
        return
    end

    if not pendingAnimUpdates then
        pendingAnimUpdates = {}
    end

    pendingAnimUpdates[model] = seats or false
end)

function m.GetClipset(model, seat)
    m.EnsureAnimsLoaded()
    local seats = m.Anims[model]
    return seats and seats[seat] or m.DefaultClipsets[seat]
end

local function isTransitioning(ped)
    return GetIsTaskActive(ped, rageE.TaskTypes.EnterVehicle) or GetIsTaskActive(ped, rageE.TaskTypes.InVehicleSeatShuffle)
end

local function restartDriveByTask(reason)
    if not GetIsTaskActive(cPed, rageE.TaskTypes.AimGunVehicleDriveBy) then
        return
    end

    dprint("restarting driveby task: %s", reason)
    ClearPedTasks(cPed)
    Wait(0)
    dprint("after clear aimTask=%s", GetIsTaskActive(cPed, rageE.TaskTypes.AimGunVehicleDriveBy))
end

local function findAndSetClipset()
    setClipset(cPed, m.GetClipset(cVehicleModel, cSeat))

    if not isTransitioning(cPed) then
        restartDriveByTask("task already running")
    end
end

local function cleanupCamera()
    RenderScriptCams(false, false, 0, false, false, 0)
    SEED.DestroyCam(cam)
    cam = nil
end

SEED.On("playerEnteredVehicle", function(vehicle)
    isRunning = true

    local player = CPlayer()
    dprint("playerEnteredVehicle vehicle=%s seat=%s weapon=%s aiming=%s driveByTaskActive=%s", vehicle, tostring(player.Seat), player.Weapon, GAME.IsPressingAimControl(), GetIsTaskActive(player.Ped, rageE.TaskTypes.AimGunVehicleDriveBy))
    local bIsAllowed = false
    local iSeat = -1
    local bTransitioning = true
    local lastState = ""
    m:Thread(function()
        while isRunning do
            cPed = player.Ped
            cVehicle = player.Vehicle
            cVehicleModel = GetEntityModel(cVehicle)
            cSeat = findSeatIndex()
            local cClipset = m.GetClipset(cVehicleModel, cSeat)
            local cIsAllowed = isAllowed(player) and cClipset ~= nil and cClipset ~= m.DISABLED_CLIPSET

            local context = GetCamActiveViewModeContext()
            local cTransitioning = isTransitioning(cPed)
            if debugMode then
                local state = ("entering=%s shuffling=%s inVehBasic=%s aimTask=%s context=%s viewMode=%s aiming=%s cam=%s"):format(
                    player.IsEnteringVehicle, GetIsTaskActive(cPed, rageE.TaskTypes.InVehicleSeatShuffle), GetIsTaskActive(cPed, rageE.TaskTypes.InVehicleBasic), GetIsTaskActive(cPed, rageE.TaskTypes.AimGunVehicleDriveBy),
                    context, GetCamViewModeForContext(context), GAME.IsPressingAimControl(), tostring(cam))
                if state ~= lastState then
                    lastState = state
                    dprint("state %s", state)
                end
            end

            local transitionFinished = bTransitioning and not cTransitioning
            bTransitioning = cTransitioning

            if transitionFinished and bIsAllowed then
                dprint("enter/shuffle task finished, re-applying override")
                findAndSetClipset()
            end

            local canRefresh = not cIsAllowed or VEHICLES_VIEW_MODE_CONTEXTS[context] ~= nil
            if canRefresh and (cIsAllowed ~= bIsAllowed or cSeat ~= iSeat or animsDirty) then
                dprint("refresh allowed=%s->%s seat=%s->%s animsDirty=%s model=%s clipset=%s", bIsAllowed, cIsAllowed, tostring(iSeat), tostring(cSeat), animsDirty, cVehicleModel, tostring(m.GetClipset(cVehicleModel, cSeat)))
                bIsAllowed = cIsAllowed
                iSeat = cSeat
                animsDirty = false

                if bIsAllowed then
                    if GetCamViewModeForContext(context) == VIEW_MODE.FIRST_PERSON then
                        dprint("context was first person, forcing third person before override")
                        SetCamViewModeForContext(context, VIEW_MODE.THIRD_PERSON_NEAR)
                    end
                    findAndSetClipset()
                else
                    cleanupCamera()
                    setClipset(cPed, nil)
                end
            end

            if GAME.IsPressingAimControl() then
                DisableControlAction(0, INPUT_NEXT_CAMERA, true)
                ShowHudComponentThisFrame(14)

                if bIsAllowed and cam == nil then
                    dprint("create cam context=%s viewMode=%s driveByTaskActive=%s", context, GetCamViewModeForContext(context), GetIsTaskActive(cPed, rageE.TaskTypes.AimGunVehicleDriveBy))
                    SetCamViewModeForContext(context, VIEW_MODE.THIRD_PERSON_NEAR)

                    cam = SEED.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
                    SetCamFov(cam, 70.0)
                    ShakeCam(cam, "HAND_SHAKE", 2.6)

                    AttachCamToPedBone(cam, cPed, rageE.PedBoneTag.SKEL_Head, 0.0, 0.1, 0.1, true)
                    RenderScriptCams(true, false, 0, true, true)

                    RollDownWindow(vehicle, cSeat + 1)
                end

                if cam == nil then
                    local viewModeContext = GetCamActiveViewModeContext()
                    if player.Weapon ~= `weapon_unarmed` and VEHICLES_VIEW_MODE_CONTEXTS[viewModeContext] and (player.Shooting or isAiming()) and GetCamViewModeForContext(viewModeContext) ~= VIEW_MODE.FIRST_PERSON then
                        SetCamViewModeForContext(viewModeContext, VIEW_MODE.FIRST_PERSON)
                    end
                else
                    ClampGameplayCamYaw(-175.0, 165.0)

                    SetPedResetFlag(cPed, rageE.PedResetFlags.MakeHeadInvisible, true)

                    local rot = GetGameplayCamRot(2)
                    SetCamRot(cam, rot.x, rot.y, rot.z, 2)

                    if player.Shooting then
                        local intensity = weapons.GetWeaponExtraInfo(player.Weapon)?.recoil
                        if intensity ~= nil then
                            ShakeCam(cam, "DEFAULT_FIRST_PERSON_RECOIL_SHAKE", intensity / 2)
                        end
                    end
                end
            elseif cam ~= nil then
                dprint("aim released -> cleanupCamera")
                cleanupCamera()
            end

            Wait(0)
        end
    end)
end)

SEED.On("playerExitedVehicle", function()
    dprint("playerExitedVehicle")
    isRunning = false

    cleanupCamera()
    setClipset(CPlayer().Ped, nil)
end)

AddStateBagChangeHandler("driveByClipset", nil, function(bagName, _, value, _, _)
    if not m.HasAsset() then
        return
    end

    Wait(0)

    local playerServerId = GAME.GetPlayerServerIdFromStateBagName(bagName)
    if playerServerId == 0 then
        return
    end

    local player = GetPlayerFromServerId(playerServerId)
    if player == -1 then
        return
    end

    local playerPed = GetPlayerPed(player)
    if not DoesEntityExist(playerPed) then
        return
    end

    if playerPed == CPlayer().Ped then
        return
    end

    setClipset(playerPed, value, true)
end)
