--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-core-gta5")
local CFG = m:CFG()

local societyMod = Modules.Get('society')

local inventory = Modules.Get("inventory")

local peds = Modules.Get('peds')

local sitprops = Modules.Get('sitprops')

local vehicleMod = Modules.Get('vehicle')

local ui = Modules.Get("ui")

local illegalEvents = Modules.Get("illegal-events-gta5")

local rageMenu = Modules.Get("rage-menu")

local pauseMenu = Modules.Get("pausemenu")

local PUT_IN_VEHICLE_MAX_DISTANCE <const> = 10.0
local PUT_IN_TRUNK_MAX_DISTANCE <const> = 2.5

local ERRORS <const> = {
    [0x0] = "generic_error",
    [0x1] = "illegal_core_error_label_empty",
    [0x2] = "illegal_core_error_capacity_invalid",
    [0x3] = "illegal_core_error_label_invalid_chars",
    [0x5] = "illegal_core_error_missing_positions",
    [0x6] = "illegal_core_error_faction_invalid",
    [0x7] = "illegal_core_error_no_permission",
    [0x8] = "illegal_core_error_org_name_taken",
    [0x9] = "illegal_core_error_color_invalid",
    [0xA] = "illegal_core_error_recruiter_model_invalid",
    [0xB] = "illegal_core_error_already_in_crew",
    [0xC] = "illegal_core_error_crew_creation_money",
    [0xD] = "illegal_core_error_org_full",
    [0xE] = "illegal_core_error_not_in_crew",
    [0xF] = "illegal_core_error_crew_full",
    [0x10] = "the_player_must_be_handcuffed",
    [0x11] = "illegal_core_error_crew_name_invalid",
    [0x12] = "illegal_core_error_trunk_occupied",
    [0x13] = "illegal_core_error_boss_must_transfer"
}

function m.GetErrorMessage(errorCode)
    if errorCode == 0x4 then
        return i18n("illegal_core_error_label_too_long", CFG.OrgMaxLabelLength)
    end

    return ERRORS[errorCode] and i18n(ERRORS[errorCode])
end

local lockpickCallback = nil
local lockpickCancelCallback = nil
local lockpickOpened = false
local lockpickTipsVisible = false

local LOCKPICK_TIPS_KVP <const> = "illegal:lockpick_tips_seen"

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "lockpick_unlock" then
            lockpickOpened = false
            SetResourceKvpInt(LOCKPICK_TIPS_KVP, 1)
            ui.vueUi:SendMessage({
                action = "lockpick_setInterfaceData",
                interfaceId = "lockpick",
                data = {
                    visible = false,
                },
            })

            ui.vueUi:Unfocus()

            ClearPedTasks(CPlayer().Ped)

            lockpickCancelCallback = nil

            if lockpickCallback then
                lockpickCallback(true)
                lockpickCallback = nil
            end

            cb("ok")
        elseif data.action == "lockpick_show_tips" then
            lockpickTipsVisible = true

            ui.vueUi:SendMessage({ action = "lockpick_setInterfaceData", interfaceId = "lockpick", data = { showTips = true } })

            cb("ok")
        elseif data.action == "lockpick_failed" then
            lockpickOpened = false
            SetResourceKvpInt(LOCKPICK_TIPS_KVP, 0)
            ui.vueUi:SendMessage({
                action = "lockpick_setInterfaceData",
                interfaceId = "lockpick",
                data = {
                    visible = false,
                },
            })

            ui.vueUi:Unfocus()

            ClearPedTasks(CPlayer().Ped)

            GAME.AdvancedNotification(i18n("illegal_core_notification_title"), i18n("illegal_core_lockpick_notification_subtitle"), i18n("illegal_core_lockpick_broken"), "CHAR_CARSITE", 1)

            lockpickCancelCallback = nil

            if lockpickCallback then
                lockpickCallback(false)
                lockpickCallback = nil
            end

            cb("ok")
        end
    end)
end)

local function getVehicleAntiLockpickLevel(vehicle)
    local state = Entity(vehicle).state

    return m.GetAntiLockpickLevel(state.antiLockpickLevel, state.lockpickProofUntil, GetCloudTimeAsInt())
end

local function getVehicleLockpickParams(vehicle, kitName)
    local params = m.GetLockpickParams(getVehicleAntiLockpickLevel(vehicle))

    if not params then
        GAME.Notification(i18n("illegal_core_vehicle_cannot_be_lockpicked"))
        return nil
    end

    if params.requiresAdvancedKit and kitName ~= m.ADVANCED_LOCKPICK_KIT then
        GAME.Notification(i18n("illegal_core_advanced_lockpick_required"))
        return nil
    end

    return params
end

local LOCKPICK_ALARM_FLASH_MS <const> = 500

AddStateBagChangeHandler("lockpickAlarm", nil, function(bagName, _, value)
    if type(value) ~= "table" then
        return
    end

    local endsAt = value.at + value.duration
    if GetCloudTimeAsInt() >= endsAt then
        return
    end

    Wait(0)

    local vehicle = GetEntityFromStateBagName(bagName)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    SetVehicleAlarm(vehicle, true)
    SetVehicleAlarmTimeLeft(vehicle, (endsAt - GetCloudTimeAsInt()) * 1000)
    StartVehicleAlarm(vehicle)

    local lit = false

    while DoesEntityExist(vehicle) and GetCloudTimeAsInt() < endsAt do
        lit = not lit

        SetVehicleLights(vehicle, lit and 2 or 1)
        SetVehicleIndicatorLights(vehicle, 0, lit)
        SetVehicleIndicatorLights(vehicle, 1, lit)

        Wait(LOCKPICK_ALARM_FLASH_MS)
    end

    if DoesEntityExist(vehicle) then
        local state = Entity(vehicle).state
        local indicators = state.indicatorLights or 0

        SetVehicleLights(vehicle, state.headlights or 0)
        SetVehicleIndicatorLights(vehicle, 0, indicators & 2 ~= 0)
        SetVehicleIndicatorLights(vehicle, 1, indicators & 1 ~= 0)
    end
end)

local LOCKPICK_POINTER_SENSITIVITY <const> = 55.0

local LOCKPICK_DIAL_PER_CAMERA_DEGREE <const> = 4.0

local function trackLockpickPointer()
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18nU("cancel"), rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE)
    instructionalButtonsMgr:Add(i18n("pick"), rageE.Controls.INPUT_ATTACK)
    instructionalButtonsMgr:Add(i18n("tutorial"), 'context_primary')

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    m:Thread(function()
        local angle = 0.0
        local pointerMessage <const> = { action = "lockpick_pointer", angle = 0.0 }
        local tipsControl <const> = GAME.GetControl('context_primary')

        tipsControl:Flush()

        while lockpickOpened do
            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            pauseMenu.CaptureMenuKeys()

            local delta = GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_LR)
            if delta ~= 0.0 then
                local cameraSpeed <const> = GAME.GetMouseCameraSpeed()
                local speed <const> = cameraSpeed and cameraSpeed * LOCKPICK_DIAL_PER_CAMERA_DEGREE or LOCKPICK_POINTER_SENSITIVITY

                angle = math.max(0.0, math.min(180.0, angle + delta * speed))
                pointerMessage.angle = angle
                ui.vueUi:SendMessage(pointerMessage)
            end

            if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_ATTACK) then
                ui.vueUi:SendMessage({ action = "lockpick_try" })
            end

            if IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
                local onCancel = lockpickCancelCallback

                lockpickOpened = false
                lockpickCallback = nil
                lockpickCancelCallback = nil
                ui.vueUi:SendMessage({ action = "lockpick_setInterfaceData", interfaceId = "lockpick", data = { visible = false } })
                ui.vueUi:Unfocus()
                ClearPedTasks(CPlayer().Ped)

                if onCancel then
                    onCancel()
                end
            end

            instructionalButtonsMgr:Draw()

            Wait(0)

            if tipsControl:JustPressed() then
                lockpickTipsVisible = not lockpickTipsVisible
                ui.vueUi:SendMessage({ action = "lockpick_setInterfaceData", interfaceId = "lockpick", data = { showTips = lockpickTipsVisible } })
            end
        end

        instructionalButtonsMgr:Destroy()
    end)
end

local LOCKPICK_ITEMS <const> = { "lockpick", "advanced_lockpick" }

local FACING_TOLERANCE <const> = 5.0
local FACING_TIMEOUT <const> = 3000

function m.OpenLockpickMinigame(params, onResult, onCancel, facing)
    local personalInventory = CPlayer.GetCharacterInventory()

    if not (personalInventory:HasItem(LOCKPICK_ITEMS[1]) or personalInventory:HasItem(LOCKPICK_ITEMS[2])) then
        GAME.Notification(i18n("illegal_core_no_lockpick_kit"))
        return false
    end

    if facing then
        GAME.TurnTo(CPlayer().Ped, facing, { timeout = FACING_TIMEOUT, tolerance = FACING_TOLERANCE })
    end

    lockpickCallback = onResult
    lockpickCancelCallback = onCancel
    lockpickTipsVisible = GetResourceKvpInt(LOCKPICK_TIPS_KVP) == 0

    ui.vueUi:Focus(false, true)
    ui.vueUi:SendMessage({
        action = "lockpick_setInterfaceData",
        interfaceId = "lockpick",
        data = {
            visible = true,
            targetAngle = math.random(0, 90),
            maxAttempts = params.maxAttempts,
            baits = params.baits or 0,
            baitingChance = params.baitingChance,
            gap = params.gap,
            showTips = lockpickTipsVisible,
        }
    })

    local freeDict = GAME.RequestAnimDict("anim@amb@clubhouse@tutorial@bkr_tut_ig3@")
    TaskPlayAnim(CPlayer().Ped, "anim@amb@clubhouse@tutorial@bkr_tut_ig3@", "machinic_loop_mechandplayer", 1.0, 1.0, -1, 9, 0.0, false, false, false)

    freeDict()

    lockpickOpened = true
    trackLockpickPointer()

    return true
end

local DOOR_SIDE_DEADBAND <const> = 0.35

local function canLockpickVehicle(vehicle, anyVehicle)
    local state = Entity(vehicle).state

    if not anyVehicle then
        local illegalEventId = state.illegalEventId
        if illegalEventId and illegalEvents.currentAutoEventId ~= illegalEventId then
            return false
        end
    end

    return GetVehicleDoorLockStatus(vehicle) >= 2 or state.unlockedDoors ~= nil
end

function m.GetLockpickDoorTargets(coords, reach, distance, anyVehicle)
    local found = {}

    for _, vehicle in ipairs(GetGamePool("CVehicle")) do
        if #(GetEntityCoords(vehicle) - coords) <= 12.0 + reach and NetworkGetEntityIsNetworked(vehicle) and canLockpickVehicle(vehicle, anyVehicle) then
            local unlockedDoors = Entity(vehicle).state.unlockedDoors or {}

            local playerSide <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z).x

            for door = 0, 3 do
                local isUnlocked = false

                for i = 1, #unlockedDoors do
                    if unlockedDoors[i] == door then
                        isUnlocked = true
                    end
                end

                local handleCoords = not isUnlocked and not IsVehicleDoorDamaged(vehicle, door) and vehicleMod.GetVehicleDoorHandleCoords(vehicle, door) or nil

                if handleCoords and #(handleCoords - coords) <= reach then
                    local offset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, handleCoords.x, handleCoords.y, handleCoords.z)

                    if math.abs(playerSide) < DOOR_SIDE_DEADBAND or offset.x * playerSide > 0.0 then
                        found[("%d:%d"):format(vehicle, door)] = {
                            entity = vehicle,
                            offset = offset,
                            distance = distance,
                            data = { vehicle = vehicle, door = door }
                        }
                    end
                end
            end
        end
    end

    return found
end

function m.PlayLockpick(params, kitName, facing)
    if lockpickOpened then
        return nil
    end

    local played = promise.new()

    local opened = m.OpenLockpickMinigame(params, function(success)
        if not success then
            m:EmitServer("failedLockpick", kitName)
        end

        played:resolve(success)
    end, function()
        played:resolve(nil)
    end, facing)

    if not opened then
        return nil
    end

    return Citizen.Await(played)
end

function m.LockpickVehicleDoor(vehicle, door, kitName)
    local params = getVehicleLockpickParams(vehicle, kitName)
    if not params then
        return false
    end

    local vehicleNetId <const> = NetworkGetNetworkIdFromEntity(vehicle)

    m:EmitServer("startLockpick", vehicleNetId)

    local success = m.PlayLockpick(params, kitName, vehicleMod.GetVehicleDoorHandleCoords(vehicle, door) or GetEntityCoords(vehicle))

    if not success then
        return success ~= nil
    end

    local answered = promise.new()

    m:EmitServerCb("unlockVehicleDoor", function(opened)
        answered:resolve(opened == true)
    end, vehicleNetId, door, kitName)

    if not Citizen.Await(answered) then
        GAME.Notification(i18n("illegal_core_vehicle_cannot_be_lockpicked"))

        return false
    end

    GAME.AdvancedNotification(i18n("illegal_core_notification_title"), i18n("illegal_core_lockpick_notification_subtitle"), i18n("illegal_core_door_unlocked"), "CHAR_CARSITE", 1)

    return true
end

if DEV then
    SEED.AddCommand("testlockpick", function()
        local inventory = CPlayer.GetCharacterInventory()

        if not (inventory:HasItem(LOCKPICK_ITEMS[1]) or inventory:HasItem(LOCKPICK_ITEMS[2])) then
            GAME.Notification(i18n("illegal_core_no_lockpick_kit"))
            return
        end

        local ped = CPlayer().Ped
        local testVehicle = SEED.SpawnVehicle("sultan", GetOffsetFromEntityInWorldCoords(ped, 0.0, 2.5, 0.0), GetEntityHeading(ped) + 90.0)

        m.OpenLockpick(testVehicle, function(success)
            GAME.Notification(success and "~g~Crochetage réussi" or "~r~Crochetage raté")
            SEED.DeleteEntity(testVehicle)
        end)
    end)
end

function m.OpenLockpick(vehicleEntity, onResult, onCancel)
    local inventory = CPlayer.GetCharacterInventory()
    local kitName = inventory:HasItem(m.ADVANCED_LOCKPICK_KIT) and m.ADVANCED_LOCKPICK_KIT or LOCKPICK_ITEMS[1]

    local params = getVehicleLockpickParams(vehicleEntity, kitName)
    if not params then
        return false
    end

    return m.OpenLockpickMinigame(params, function(success)
        if not success then
            m:EmitServer("failedLockpick", kitName)
        end

        onResult(success)
    end, onCancel, GetEntityCoords(vehicleEntity))
end

local ORGA_INFLUENCE_REQUEST_TIMEOUT <const> = 5000
local lastInfluenceRequest = 0
local orgaInfluenceAmount = 0

local function getClosestVehicleToPutIn()
    local closestVehicle, distance = GAME.GetClosestVehicle(CPlayer().Coords)

    if closestVehicle == -1 or distance > PUT_IN_VEHICLE_MAX_DISTANCE or not NetworkGetEntityIsNetworked(closestVehicle) then
        return nil
    end

    return closestVehicle
end

local function isNearVehicleTrunk(vehicle)
    return #(GetEntityCoords(CPlayer().Ped) - vehicleMod.GetVehicleTrunkCoords(vehicle)) <= PUT_IN_TRUNK_MAX_DISTANCE
end

local function putInVehicle(selectedPlayerServerId, targetVehicle, intoTrunk, doorSeatIndex)
    local seatIndex = nil

    if intoTrunk then
        local canEnterTrunk, reason = vehicleMod.CanEnterVehicleTrunk(targetVehicle)

        if not canEnterTrunk then
            GAME.Notification(reason)
            return
        end
    else
        seatIndex = doorSeatIndex

        if not seatIndex or not IsVehicleSeatFree(targetVehicle, seatIndex) then
            seatIndex = peds.GetClosestFreeVehicleSeat(targetVehicle, CPlayer().Coords)
        end

        if not seatIndex then
            GAME.Notification(i18n('illegal_core_vehicle_no_free_seat'))
            return
        end
    end

    local p = promise.new()
    m:EmitServerCb("putInVehicle", function(err)
        p:resolve(err)
    end, selectedPlayerServerId, NetworkGetNetworkIdFromEntity(targetVehicle), intoTrunk, seatIndex)
    local err = Citizen.Await(p)

    if err then
        local errorLabel = m.GetErrorMessage(err)

        if errorLabel then
            GAME.Notification(errorLabel)
        end

        return
    end

    local attachInfos = peds.AttachInfos
    attachInfos.isHolder = false

    peds.PlayVehicleShoveAnim()
end

local function hasVehicleOccupants(targetVehicle)
    local playerPed = CPlayer().Ped

    if Entity(targetVehicle).state.playerInTrunk then
        return true
    end

    for seatIndex = -1, GetVehicleMaxNumberOfPassengers(targetVehicle) - 1 do
        local occupantPed = GetPedInVehicleSeat(targetVehicle, seatIndex)

        if occupantPed ~= 0 and occupantPed ~= playerPed and IsPedAPlayer(occupantPed) then
            return true
        end
    end

    return false
end

local takingOutOccupant = false

local function takeOutVehicle(targetVehicle)
    if takingOutOccupant then
        return
    end

    takingOutOccupant = true

    local p = promise.new()
    m:EmitServerCb("takeOutVehicle", function(err)
        p:resolve(err)
    end, NetworkGetNetworkIdFromEntity(targetVehicle), peds.GetVehiclePlayerOccupants(targetVehicle, GetEntityCoords(CPlayer().Ped)))
    local err = Citizen.Await(p)

    if err then
        local errorLabel = m.GetErrorMessage(err)

        if errorLabel then
            GAME.Notification(errorLabel)
        end

        takingOutOccupant = false
        return
    end

    peds.PlayVehicleShoveAnim(function()
        takingOutOccupant = false
    end)
end

local function requestEscort(targetServerId, isEscorting)
    local p = promise.new()
    m:EmitServerCb("escort", function(err)
        p:resolve(err)
    end, targetServerId, isEscorting)

    return Citizen.Await(p)
end

local function escortSomeone(targetServerId)
    peds.Escort(targetServerId, requestEscort, function(serverId, vehicle, seatIndex)
        putInVehicle(serverId, vehicle, false, seatIndex)
    end)
end

local function initCrew(clCrew)
    local organisation = clCrew.parent
    m.InitZones(clCrew, organisation)
    peds.AddEscorter(escortSomeone)
end

local function deleteCrewStuff()
    m.DeleteZones()
    peds.RemoveEscorter(escortSomeone)
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
	if not firstSpawn then
		return
	end

	local GM_DATA = CPlayer.Get('GM')
	local societies = GM_DATA.character.societies

	for i = 1, #societies do
		local society = societies[i]

		if string.find(society.type, 'crew') then
            m.currentCrew = society
            initCrew(society)
            break
		end
	end
end)

SEED.On('gm:data:updated', function(target, data)
	if target == 'society:added' then
		if not string.find(data.type, 'crew') then
			return
		end

        local oldCrew = m.currentCrew
        m.currentCrew = data

        if oldCrew then
            deleteCrewStuff()
        end

        initCrew(data)
	elseif target == 'society:removed' then
        if m.currentCrew and m.currentCrew.id == data then
            deleteCrewStuff()
            m.currentCrew = nil
        end
	end
end)

local function createStatsSubMenu()
    local crew <const> = m.GetCurrentCrew()
    local menu <const> = SEED.Classes.xMenu("crew_stats", i18nU("stats"), i18n("illegal_core_crew_stats"))

    menu:AddButton(i18n("illegal_core_crew_level", crew.level)):SetIcon('trophy')
    menu:AddButton(i18n("illegal_core_crew_xp", crew.xp, CFG.CrewLevelUpXpThreshold)):SetIcon('star')
    menu:AddButton(i18n("illegal_core_crew_members", crew.membersCount, crew.capacity)):SetIcon('users')

    return menu
end

local function openBossMenu()
    local currentCrew <const> = m.GetCurrentCrew()
    local bossMenu <const> = SEED.Classes.xMenu("crew_boss", i18n("crew_management"), i18n("available_actions"))

    bossMenu:AddButton(i18n("illegal_core_crew_access_policy", m.LocalizeCrewInvitationPolicy(currentCrew.invitationPolicy))):SetIcon('door-open')
        :SetRightText(i18n("change"))
        :on("buttonPress", function()
            m:TriggerServerCallback("changeCrewInvitationPolicy", function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end

                GAME.Notification(i18n("illegal_core_changes_applied"))
                bossMenu:Show(false, true)
            end, currentCrew.id)
        end)

    bossMenu:AddSubmenu(createStatsSubMenu()):SetIcon("chart-column")
        :SetRightText("➤")

    bossMenu:Show(true)
end

local function hasCrewManagePermission(crew)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(crew, crew.gradeId)
    if gradeIdx == -1 then
        return false
    end

    local perm = E.SGPermissions.MANAGE_GRADES | E.SGPermissions.MANAGE_MEMBERS
    return (grade.permissions & perm) ~= 0
end

function m.GetOrganizationInfluence(society)
    local currentTimer = GetGameTimer()
    if (currentTimer - lastInfluenceRequest) <= ORGA_INFLUENCE_REQUEST_TIMEOUT then
        return orgaInfluenceAmount
    end

    local p = promise.new()
    m:TriggerServerCallback("getInfluence", function(data)
        p:resolve(data)
    end, society.id)

    local data = Citizen.Await(p)
    if data.err then
        local errorMessage = m.GetErrorMessage(data.err)
        if errorMessage then
            GAME.Notification(errorMessage)
        end

        return orgaInfluenceAmount
    end

    lastInfluenceRequest = currentTimer
    orgaInfluenceAmount = data.influence

    return orgaInfluenceAmount
end

local function requestAttach(targetServerId, prop, seat)
    local p = promise.new()
    m:EmitServerCb("attachToProp", function(err)
        p:resolve(err)
    end, targetServerId, prop, seat)

    return Citizen.Await(p)
end

local function requestDetach(targetServerId)
    local p = promise.new()
    m:EmitServerCb("detachFromProp", function(err)
        p:resolve(err)
    end, targetServerId)

    return Citizen.Await(p)
end

local target = Modules.Get('target')
m:OnStart(function()
    local playerCrewFolder = target.Player({ distance = 2.0 })
        :AddOption(i18n("crew"), "user")
        :ShowWhen(function()
            return m.GetCurrentCrew() ~= nil
        end)

    playerCrewFolder:AddOption(i18nU("search_player"), "search")
        :ShowWhen(function()
            return CPlayer().OnFoot
        end)
        :on("select", function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            local targetPlayerServerId = GetPlayerServerId(targetPlayer)
            if not Player(targetPlayerServerId).state.hasHandsUp then
                GAME.Notification(i18n('target_needs_hands_up'))
                return
            end

            inventory.SearchCharacterInventory(targetPlayerServerId, inventory.SEARCHING_PLAYER_AS.ILLEGAL)
        end)

    playerCrewFolder:AddOption(i18n("sitprops_detach_person"), "unlink")
        :ShowWhen(function(ctx)
            return sitprops.IsPedAttached(ctx.entity)
        end)
        :on("select", function(ctx)
            sitprops.DetachEscorted(GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity)), requestDetach)
        end)

    target.Model(sitprops.GetAttachableModels(), { distance = 2.0 })
        :AddOption(i18n("sitprops_attach_person"), "link")
        :ShowWhen(function()
            return m.GetCurrentCrew() ~= nil and sitprops.CanAttachPerson()
        end)
        :on("select", function(ctx)
            sitprops.AttachEscorted(ctx.entity, ctx.coords, requestAttach)
        end)

    playerCrewFolder:AddOption(i18n("illegal_core_put_in_trunk"), "truck")
        :on("select", function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            local closestVehicle = getClosestVehicleToPutIn()

            if not closestVehicle then
                return
            end

            if GetVehicleDoorLockStatus(closestVehicle) == 2 then
                GAME.Notification(i18n('illegal_core_vehicle_locked'))
                return
            end

            if not isNearVehicleTrunk(closestVehicle) then
                GAME.Notification(i18n('illegal_core_must_be_near_trunk'))
                return
            end

            putInVehicle(GetPlayerServerId(targetPlayer), closestVehicle, true)
        end)
        :UnlockWhen(function()
            local closestVehicle = getClosestVehicleToPutIn()
            if not closestVehicle then
                return false, i18n('illegal_core_no_vehicle_nearby')
            end

            if not vehicleMod.CanEnterVehicleTrunk(closestVehicle) then
                return false, i18n('illegal_core_trunk_inaccessible')
            end

            if not isNearVehicleTrunk(closestVehicle) then
                return false, i18n('too_far_from_the_trunk')
            end

            return true
        end)

    local vehicleCrewFolder = target.Vehicle({ distance = 2.0 })
        :AddOption(i18n("crew"), "car")
        :ShowWhen(function(ctx)
            return m.GetCurrentCrew() ~= nil and NetworkGetEntityIsNetworked(ctx.entity)
        end)

    vehicleCrewFolder:AddOption(i18n("illegal_core_take_out_vehicle"), "log-out")
        :on("select", function(ctx)
            takeOutVehicle(ctx.entity)
        end)
        :ShowWhen(function(ctx)
            return not takingOutOccupant and hasVehicleOccupants(ctx.entity)
        end)
end)

local TABLET_ANIM_DICT <const> = 'amb@code_human_in_bus_passenger_idles@female@tablet@base'
local TABLET_ANIM_NAME <const> = 'base'
local holdingTablet = false

function m.HoldCrewTablet(isOpen)
    if holdingTablet then
        return
    end

    holdingTablet = true

    CreateThread(function()
        local ped = PlayerPedId()

        m:EmitServer('setCrewTablet', true)

        RequestAnimDict(TABLET_ANIM_DICT)
        local deadline = GetGameTimer() + 3000
        while not HasAnimDictLoaded(TABLET_ANIM_DICT) and GetGameTimer() < deadline do
            Wait(10)
        end

        Wait(150)

        while holdingTablet and isOpen() and not IsEntityDead(ped) do
            if not IsEntityPlayingAnim(ped, TABLET_ANIM_DICT, TABLET_ANIM_NAME, 3) and not IsPedInAnyVehicle(ped, false) then
                TaskPlayAnim(ped, TABLET_ANIM_DICT, TABLET_ANIM_NAME, 3.0, 3.0, -1, 49, 0.0, false, false, false)
            end

            Wait(250)
            ped = PlayerPedId()
        end

        StopAnimTask(ped, TABLET_ANIM_DICT, TABLET_ANIM_NAME, 2.0)
        RemoveAnimDict(TABLET_ANIM_DICT)
        m:EmitServer('setCrewTablet', false)
        holdingTablet = false
    end)
end
function m.OpenCrewMenu()
    local currentCrew = m.GetCurrentCrew()
    if not currentCrew then
        GAME.Notification(i18n('illegal_core_no_crew'))
        return
    end

    local _, grade = CPlayer.GetCharacterSocietyGrade(currentCrew, currentCrew.gradeId)
    local crewActionsMenu = SEED.Classes.xMenu('crew_actions_menu', i18n('illegal_core_crew_actions'), i18n('available_actions'))

    crewActionsMenu:AddButton(i18n("illegal_core_crew_grade", grade.label)):SetIcon('info')

    if hasCrewManagePermission(currentCrew) then
        crewActionsMenu:AddButton(i18n('management_actions')):SetRightText('➤'):SetIcon('crown'):on('buttonPress', function()
            societyMod.OpenSocietyManagementUi(currentCrew, crewActionsMenu)
        end)
    end

    crewActionsMenu:AddButton('Quitter le groupe', 'Le Boss doit d\'abord transmettre son grade s\'il reste des membres.'):SetIcon('log-out'):on('buttonPress', function()
        m:TriggerServerCallback('leaveCurrentCrew', function(errorCode)
            if errorCode then
                GAME.Notification(m.GetErrorMessage(errorCode))
                return
            end

            GAME.Notification(i18n('illegal_core_crew_left'))
            crewActionsMenu:Show(false, true)
        end)
    end)
    local opening = not crewActionsMenu:IsVisible(true)
    crewActionsMenu:Show(opening, false)

    if opening then
        m.HoldCrewTablet(function()
            return crewActionsMenu:IsVisible(true) or IsNuiFocused()
        end)
    end
end

GAME.RegisterControl('crew_menu', i18n('crew_menu'), 'f7'):on('pressed', m.OpenCrewMenu)

m:OnNet("updateAttribute", function(societyId, attributeId, attributeValue)
    local crew <const> = m.GetCurrentCrew()
    if not crew or crew.id ~= societyId then
        return
    end

    crew[attributeId] = attributeValue

    if attributeId == "isPrincipal" or attributeId == "parent" then
        deleteCrewStuff()
        initCrew(crew)
    end
end)
