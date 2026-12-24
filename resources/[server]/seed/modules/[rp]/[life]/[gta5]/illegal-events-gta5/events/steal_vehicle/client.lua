--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local npcs = Modules.Get("npcs")

local jobsbuilder = Modules.Get("jobsbuilder")

local ui = Modules.Get("ui")

local netEventMod = Modules.Get("net-event")

local worldEditorMod = Modules.Get("world-editor")

local event = m.GetEventFactory(m.AutoEventType.STEAL_VEHICLE)

local missionVehicleNet = nil
local currentStep = nil

local deliveries = {}
local handOverZones = {}

local function getMissionVehicle()
    if not missionVehicleNet or not NetworkDoesEntityExistWithNetworkId(missionVehicleNet) then
        return nil
    end

    return NetworkGetEntityFromNetworkId(missionVehicleNet)
end

local STEPS <const> = {
    i18n("illegal_events_steal_vehicle_step_find"),
    i18n("illegal_events_steal_vehicle_step_lockpick"),
    i18n("illegal_events_steal_vehicle_step_deliver"),
}

local function setObjective(text, step)
    currentStep = step

    m.SetMissionText(text, false, STEPS, step)
end

local function deleteDelivery(delivery)
    if delivery.npc then
        delivery.npc:Destroy()
    end

    if delivery.kind.Delete then
        delivery.kind.Delete(delivery)
    end

    delivery.npc = nil
end

local PLAYER_VOICE_MALE <const> = "G_M_Y_BALLAORIG_01_BLACK_FULL_01"
local PLAYER_VOICE_FEMALE <const> = "A_F_Y_HIPSTER_01_WHITE_FULL_01"

local function sayAsPlayer(ped, speech)
    CreateNewScriptedConversation()
    AddPedToConversation(0, ped, IsPedMale(ped) and PLAYER_VOICE_MALE or PLAYER_VOICE_FEMALE)
    AddLineToConversation(0, speech, "", 0, 0, true, true, false, false, 0, false, false, false)
    StartScriptConversation(false, false, false, true)
end

local HAND_OVER_ANIM_DICT <const> = "mp_common"
local HAND_OVER_DURATION <const> = 2500
local HAND_OVER_SPEECH <const> = "GENERIC_THANKS"
local CASH_MODEL <const> = `prop_anim_cash_pile_01`
local CASH_GIVER_GRIP <const> = { offset = vector3(-0.02, -0.013, -0.02), rotation = vector3(90.0, 0.0, 0.0) }
local CASH_TAKER_GRIP <const> = { offset = vector3(0.0, -0.03, 0.0), rotation = vector3(180.0, 180.0, 270.0) }

local function attachCashToHand(cash, ped, grip)
    AttachEntityToEntity(
        cash, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        grip.offset.x, grip.offset.y, grip.offset.z,
        grip.rotation.x, grip.rotation.y, grip.rotation.z,
        true, true, false, false, rageE.EulerRotOrder.YXZ, true
    )
end

local function playHandOver(npc, playerPed, isLocalPlayer)
    local ped <const> = npc.pedHandle

    if not ped or not DoesEntityExist(ped) or not playerPed then
        return
    end

    npc:StopAnimation()
    ClearPedTasks(ped)
    FreezeEntityPosition(ped, false)
    TaskTurnPedToFaceEntity(ped, playerPed, 1000)

    if isLocalPlayer then
        TaskTurnPedToFaceEntity(playerPed, ped, 1000)
    end

    Wait(1000)

    local freeAnim <const> = GAME.RequestAnimDict(HAND_OVER_ANIM_DICT)
    local cash <const> = GAME.SpawnObject(CASH_MODEL, GetEntityCoords(ped), false, false, false, true)

    attachCashToHand(cash, ped, CASH_GIVER_GRIP)
    TaskPlayAnim(
        ped, HAND_OVER_ANIM_DICT, "givetake1_a",
        8.0, -8.0, HAND_OVER_DURATION,
        rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY,
        0.0, false, false, false
    )
    npc:PlaySpeech(HAND_OVER_SPEECH, "SPEECH_PARAMS_FORCE_NORMAL")

    if isLocalPlayer then
        TaskPlayAnim(
            playerPed, HAND_OVER_ANIM_DICT, "givetake1_b",
            8.0, -8.0, HAND_OVER_DURATION,
            rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY,
            0.0, false, false, false
        )
    end

    Wait(HAND_OVER_DURATION // 2)

    DetachEntity(cash, false, false)
    attachCashToHand(cash, playerPed, CASH_TAKER_GRIP)
    sayAsPlayer(playerPed, HAND_OVER_SPEECH)

    Wait(HAND_OVER_DURATION // 2)

    DeleteEntity(cash)
    freeAnim()
end

local STOP_ALARM_CONTROL_ID <const> = 'context_secondary'
local ALARM_WIRES_GAIN_PER_PRESS <const> = 0.08
local ALARM_WIRES_DECAY_PER_SECOND <const> = 0.3
local ALARM_STOP_RETRY_DELAY <const> = 3000
local ALARM_WIRES_DISABLED_CONTROLS <const> = {
    rageE.Controls.INPUT_VEH_ACCELERATE,
    rageE.Controls.INPUT_VEH_BRAKE,
    rageE.Controls.INPUT_VEH_HANDBRAKE,
    rageE.Controls.INPUT_VEH_MOVE_LR,
    rageE.Controls.INPUT_VEH_EXIT,
}

local theftAlarms = {}

AddStateBagChangeHandler("theftAlarm", nil, function(bagName, _, value)
    Wait(0)

    local vehicle <const> = GetEntityFromStateBagName(bagName)

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    if not value then
        theftAlarms[bagName] = nil

        SetVehicleAlarmTimeLeft(vehicle, 0)
        SetVehicleAlarm(vehicle, false)

        return
    end

    if theftAlarms[bagName] then
        return
    end

    local alarm <const> = {}

    theftAlarms[bagName] = alarm

    SetVehicleAlarm(vehicle, true)

    local stopControl <const> = GAME.GetControl(STOP_ALARM_CONTROL_ID)
    local stopHash <const> = GAME.GetControlHashBinding(STOP_ALARM_CONTROL_ID)
    local hints <const> = ui.Hints.New():Set({ { i18nU("stop_alarm"), STOP_ALARM_CONTROL_ID } })
    local stopSentAt
    local canStop = false
    local progress, shownProgress, lastTick = nil, nil, GetGameTimer()

    while theftAlarms[bagName] == alarm and DoesEntityExist(vehicle) do
        if stopControl:JustPressed() and canStop then
            progress = math.min(1.0, (progress or 0.0) + ALARM_WIRES_GAIN_PER_PRESS)
        end

        if not IsVehicleAlarmActivated(vehicle) then
            StartVehicleAlarm(vehicle)
        end

        local now <const> = GetGameTimer()

        if progress and progress >= 1.0 then
            progress, stopSentAt = nil, now

            event:EmitServer("stopAlarm")
        end

        local player <const> = CPlayer()
        canStop = (not stopSentAt or now - stopSentAt >= ALARM_STOP_RETRY_DELAY) and player.Vehicle == vehicle and player.IsDriver and vehicle == getMissionVehicle()

        hints:Show(canStop)

        if not canStop then
            progress = nil
        elseif progress then
            progress = progress - ALARM_WIRES_DECAY_PER_SECOND * (now - lastTick) / 1000

            if progress <= 0.0 then
                progress = nil
            end
        end

        if progress then
            for _, control in ipairs(ALARM_WIRES_DISABLED_CONTROLS) do
                DisableControlAction(0, control, true)
            end
        end

        lastTick = now

        if progress ~= shownProgress and (not progress or not shownProgress or math.abs(progress - shownProgress) >= 0.01) then
            local hotwire <const> = progress and {
                progress = progress,
                label = i18n("illegal_events_steal_vehicle_alarm_wires"),
                key = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(2, stopHash, true)),
            }

            shownProgress = progress

            ui.SendHud({
                action = "hud_setHotwire",
                hotwire = hotwire,
            })
        end

        Wait(0)
    end

    if theftAlarms[bagName] == alarm then
        theftAlarms[bagName] = nil
    end

    if shownProgress then
        ui.SendHud({
            action = "hud_setHotwire",
            hotwire = nil,
        })
    end

    hints:Destroy()
end)

local function randomSearchOffset(radius)
    return vector3(math.random(radius) - radius / 2, math.random(radius) - radius / 2, 0)
end

local LOCKPICK_STEP_DISTANCE <const> = 10.0
local searchOffset

event:on("started", function()
    local data <const> = event:GetCurrentEventData()

    missionVehicleNet = data.vehicleNetId
    searchOffset = randomSearchOffset(data.searchRadius)

    local coords <const> = data.coords.xyz
    local searchBlip <const> = GAME.RegisterBlip(coords + searchOffset, true)
        :SetRadius(data.searchRadius)
        :SetColour(1)
        :SetAlpha(80)
        :Init()

    m.SetMissionBlip(1, searchBlip)

    local modelLabel <const> = SEED.GetDisplayNameFromVehicleModel(joaat(data.vehicleModel), true)
    local paintLabel <const> = i18n(data.paintLabelKey)
    local street <const> = GAME.GetStreetLabelAtCoord(coords)
    local district <const> = GAME.GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or ""

    setObjective(i18n("illegal_events_steal_vehicle_find", modelLabel, paintLabel, street, district), 1)

    m:Thread(function()
        while m.currentAutoEventFactory == event and currentStep == 1 do
            local vehicle <const> = getMissionVehicle()

            if vehicle and #(GetEntityCoords(vehicle) - CPlayer().Coords) <= LOCKPICK_STEP_DISTANCE then
                setObjective(i18n("illegal_events_steal_vehicle_lockpick", modelLabel, paintLabel), 2)
            end

            Wait(250)
        end
    end)
end)

event:on("stopped", function()
    currentStep = nil

    for zoneId in pairs(handOverZones) do
        local delivery <const> = deliveries[zoneId]

        if delivery and delivery.npc then
            delivery.npc:SetInteractions({})
        end
    end

    handOverZones = {}
end)

local function addHandOverInteraction(delivery)
    delivery.npc:SetInteractions({
        {
            label = i18n("illegal_events_steal_vehicle_hand_over"),
            icon = "car",
            onSelect = function()
                event:EmitServer("vehicleDelivered")
            end,
            showWhen = function()
                local vehicle <const> = getMissionVehicle()

                if CPlayer().InVehicle or not vehicle then
                    return false
                end

                return delivery.kind.IsVehicleReady(delivery, vehicle)
            end
        }
    })
end

local deliveryTypes = {}

local function getDeliveryKind(zoneId)
    return m.StealVehicleDeliveryKinds[deliveryTypes[zoneId]]
end

local function enterDeliveryZone(zone, state, data)
    if deliveries[zone.id] then
        deleteDelivery(deliveries[zone.id])
    end

    if state == m.StealVehicleDeliveryStates.IDLE then
        deliveries[zone.id] = nil

        return
    end

    local waiting <const> = state == m.StealVehicleDeliveryStates.WAITING
    local delivery <const> = {
        coords = zone.coords,
        kind = getDeliveryKind(zone.id),
    }

    if delivery.kind.Spawn then
        delivery.kind.Spawn(delivery, data, waiting)
    end

    if waiting then
        delivery.npc = npcs.WorldNpc.FromClientData(data.buyer)

        if handOverZones[zone.id] then
            addHandOverInteraction(delivery)
        end
    end

    deliveries[zone.id] = delivery
end

local function leaveDeliveryZone(zoneId)
    local delivery <const> = deliveries[zoneId]

    deliveries[zoneId] = nil

    if delivery then
        deleteDelivery(delivery)
    end
end

function m.RemoveStealVehicleBuyer(zoneId)
    local delivery <const> = deliveries[zoneId]

    if delivery and delivery.npc then
        delivery.npc:Destroy()

        delivery.npc = nil
    end
end

local function waitUntil(condition, timeout)
    local deadline <const> = GetGameTimer() + timeout

    while not condition() and GetGameTimer() < deadline do
        Wait(100)
    end
end

local BUYER_CLEANUP_DISTANCE <const> = 100.0

local function releaseDeliveryZone(zoneId)
    local delivery <const> = deliveries[zoneId]

    deliveries[zoneId], handOverZones[zoneId] = nil, nil

    if not delivery then
        return
    end

    m:Thread(function()
        waitUntil(function()
            return #(CPlayer().Coords - delivery.coords) > BUYER_CLEANUP_DISTANCE
        end, math.huge)

        deleteDelivery(delivery)
    end)
end

local function playHandOverScene(zoneId, data)
    local delivery <const> = deliveries[zoneId]

    if not delivery or not delivery.npc then
        return
    end

    local npc <const> = delivery.npc
    local player <const> = GetPlayerFromServerId(data.playerServerId)
    local isLocalPlayer <const> = data.playerServerId == CPlayer().ServerID

    npc:SetInteractions({})

    m:Thread(function()
        local playerPed <const> = player ~= -1 and GetPlayerPed(player) or nil

        playHandOver(npc, playerPed, isLocalPlayer)

        if delivery.kind.PlayAfterHandOver then
            delivery.kind.PlayAfterHandOver(delivery, npc, playerPed)
        end
    end)
end

local function addDeliveryNode(node)
    local zone <const> = node.zone

    if not zone then
        return
    end

    deliveryTypes[zone.id] = node.nodeType

    zone:on("subscribed", function(state, data)
        enterDeliveryZone(zone, state, data)
    end)

    zone:on("unsubscribed", function()
        leaveDeliveryZone(zone.id)
    end)
end

local function removeDeliveryNode(node)
    if node.zone then
        leaveDeliveryZone(node.zone.id)
    end
end

for _, nodeType in pairs(m.StealVehicleDeliveryNodeTypes) do
    local deliveryNodes <const> = worldEditorMod.GetNodeManager(nodeType)

    deliveryNodes:on("created", addDeliveryNode)
    deliveryNodes:on("destroyed", removeDeliveryNode)
end

netEventMod:OnNet("stealVehicleDeliveryState", function(zoneId, state, data)
    local zone <const> = netEventMod.NetEvent.List[zoneId]

    if not zone then
        return
    end

    zone.state, zone.data = state, data

    if state == m.StealVehicleDeliveryStates.WAITING then
        enterDeliveryZone(zone, state, data)
    elseif state == m.StealVehicleDeliveryStates.HANDING_OVER then
        playHandOverScene(zoneId, data)
    else
        releaseDeliveryZone(zoneId)
    end
end)

local function drawDeliveryGuide(zoneId)
    while handOverZones[zoneId] do
        local delivery <const> = deliveries[zoneId]

        if delivery and delivery.kind.DrawGuide(delivery, getMissionVehicle()) then
            Wait(0)
        else
            Wait(500)
        end
    end
end

event:OnClient("vehicleClaimed", function(zoneId, buyerCoords)
    local delivery <const> = deliveries[zoneId]
    local kind <const> = getDeliveryKind(zoneId)

    handOverZones[zoneId] = true

    if delivery and delivery.npc then
        addHandOverInteraction(delivery)
    end

    setObjective(i18n(kind.objectiveKey), 3)

    m.SetObjectiveBlip(buyerCoords, 438, 2, i18n("buyer"), true)

    if kind.DrawGuide then
        m:Thread(function()
            drawDeliveryGuide(zoneId)
        end)
    end
end)

event:OnClient("vehiclePosition", function(coords)
    local position <const> = coords + searchOffset
    local blip <const>, pulseBlip <const> = m.GetMissionBlip(2), m.GetMissionBlip(3)

    if blip then
        blip:SetCoords(position)
        pulseBlip:SetCoords(position)

        return
    end

    m.SetMissionBlip(2, GAME.RegisterBlip(position)
        :SetSprite(616)
        :SetColour(1)
        :SetName(i18n("illegal_events_target_vehicle"))
        :SetFlashes(true)
        :SetAsShortRange(false)
        :Init())

    m.SetMissionBlip(3, GAME.RegisterBlip(position)
        :SetSprite(161)
        :SetScale(0.75)
        :Pulse()
        :Init())
end)

local POLICE_ALERT_DURATION <const> = 5 * 60 * 1000

event:OnClient("notifyPolice", function(coords, vehicleModel)
    local policeSchema <const> = jobsbuilder.Schema("police")

    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.VEHICLE_THEFTS) then
        return
    end

    local blip <const> = GAME.RegisterBlip(coords)
        :SetSprite(161)
        :SetColour(1)
        :Pulse()
        :Init()

    SEED.SetTimeout(POLICE_ALERT_DURATION, function()
        blip:Remove()
    end)

    GAME.ChoiceNotification(
        i18n("illegal_events_steal_vehicle_police_title"),
        GAME.GetStreetLabelAtCoord(coords),
        i18n("illegal_events_steal_vehicle_police_desc", SEED.GetDisplayNameFromVehicleModel(joaat(vehicleModel), true)),
        "DIA_POLICE",
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )

    PlaySoundFrontend(-1, "Start_Squelch", "CB_RADIO_SFX")
end)
