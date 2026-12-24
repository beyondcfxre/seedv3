--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('delivery')
local CFG = s:Get('cfg')

local target = Modules.Get('target')

local rageMenu = Modules.Get('rage-menu')

local vehicleMod = Modules.Get('vehicle')

local worldEditorMod = Modules.Get('world-editor')

local inventoryMod = Modules.Get('inventory')

local netEventMod = Modules.Get('net-event')

local Rules = m.DeliveryRules

local CARGO_KEY <const> = 'deliveryCargo'
local PARCEL_MODEL <const> = `prop_cs_cardbox_01`
local CARRY_DICT <const> = 'anim@heists@box_carry@'
local CARRY_ANIM <const> = 'idle'
local CARRY_FLAGS <const> = rageE.AF.UPPERBODY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.LOOPING | rageE.AF.SECONDARY

local CONTEXT_KEY <const> = 'context_primary'
local UNPACK_KEY <const> = 'context_secondary'
local INPUT_PUT <const> = rageE.Controls.INPUT_VEH_DUCK

local BEND_DICT <const> = 'pickup_object'
local BEND_CLIPS <const> = { put = 'putdown_low', pick = 'pickup_low' }
local BEND_MS <const> = 1000

local UNPACK_DICT <const> = 'amb@prop_human_bum_bin@base'
local UNPACK_CLIP <const> = 'base'
local UNPACK_MS <const> = 2000
local UNPACK_FLAGS <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.LOOPING

local HANDOVER_DICT <const> = 'mp_common'
local HANDOVER_CLIPS <const> = { giver = 'givetake1_a', receiver = 'givetake1_b' }
local HANDOVER_TURN_MS <const> = 500
local HANDOVER_ANIM_MS <const> = 2500
local HANDOVER_PROMPT <const> = { mode = 'prompt', distance = 2.0, hintDistance = 3.5, promptOffset = vec3(0.0, 0.0, 0.3) }

local LOOTS_WAIT_MS <const> = 3000

local BLOCKED_CONTROLS <const> = {
    rageE.Controls.INPUT_ENTER,
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_AIM,
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT
}

local TRUNK_BONE <const> = 'boot'
local REAR_LIGHT_BONES <const> = { 'taillight_l', 'taillight_r', 'brakelight_l', 'brakelight_r', 'reversinglight_l', 'reversinglight_r' }
local FRONT_SEAT_BONES <const> = { 'seat_dside_f', 'seat_pside_f' }
local REAR_WHEEL_BONES <const> = { 'wheel_lr', 'wheel_rr' }
local DOME_BONE <const> = 'interiorlight'
local REAR_PROMPT <const> = { mode = 'prompt', distance = 1.8, hintDistance = 3.5 }

local PARCEL_PROMPT <const> = { mode = 'prompt', distance = Rules.Reach, hintDistance = 3.0, promptOffset = vec3(0.0, 0.0, Rules.PromptLift) }

local INSIDE_SLACK <const> = 0.25

local DEST_BLIP <const> = { sprite = 1, colour = 5, name = 'delivery_blip_dest' }

local carry = nil

local objective = { blip = nil, at = nil }

local carrying = false
local unpacking = false
local bending = false
local atTruck = false
local handing = false
local handToken = 0
local pending = false
local askedAt = 0

local cargo = {}

local watched = {}

local rendering = {}

local askedAgain = {}

local rearTargets = {}

local rearActions = {}

local walkIns = {}

local grids = {}

local placing = nil

local chestTargets = {}

local handTargets = {}

local laid = {}

local laying = {}

local bound = {}

local function say(err)
    GAME.Notification(i18n(m.DeliveryErrorsMessage[err] or 'generic_error'))
end

local function askThen(event, onDone, ...)
    local elapsed = GetGameTimer() - askedAt

    if elapsed < 700 or (pending and elapsed < 3000) then
        return false
    end

    pending, askedAt = true, GetGameTimer()

    m:EmitServerCb(event, function(ok, answer)
        pending = false

        if not ok then
            say(answer)
        elseif onDone then
            onDone(answer)
        end
    end, ...)

    return true
end

local function ask(event, ...)
    askThen(event, nil, ...)
end

local function handsFree()
    return carry == nil and CPlayer().OnFoot
end

local function contentOf(label, qty)
    return ('%dx %s'):format(qty, label)
end

local function inGesture()
    return unpacking or bending or atTruck or handing
end

local function isBroken(needsCarton)
    local player = CPlayer()
    return (needsCarton and carry == nil) or player.Dead or player.InVehicle or IsPedRagdoll(player.Ped)
end

local function holdFor(ms, needsCarton, aborted)
    local endsAt = GetGameTimer() + ms

    while GetGameTimer() < endsAt do
        if isBroken(needsCarton) or (aborted and aborted()) then
            return false
        end

        for i = 1, #BLOCKED_CONTROLS do
            DisableControlAction(0, BLOCKED_CONTROLS[i], true)
        end

        DisableControlAction(0, rageE.Controls.INPUT_JUMP, true)

        Wait(0)
    end

    return true
end

local function askAndWait(event, ...)
    local accepted = false

    while GetGameTimer() - askedAt < 700 do
        Wait(0)
    end

    if not askThen(event, function()
        accepted = true
    end, ...) then
        return false
    end

    local giveUpAt <const> = GetGameTimer() + 3000

    while pending and GetGameTimer() < giveUpAt do
        Wait(25)
    end

    return accepted
end

local function rearDoorsOpen(vehicle, ratio)
    for i = 1, #Rules.RearDoors do
        local door = Rules.RearDoors[i]

        if GetIsDoorValid(vehicle, door) and GetVehicleDoorAngleRatio(vehicle, door) > (ratio or 0.0) then
            return true
        end
    end

    return false
end

local function throughRear(vehicle, start, finish, needsCarton, detail)
    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    local closed = not rearDoorsOpen(vehicle)
    if not askAndWait(start, netId, closed, detail) then
        return
    end

    if closed then
        local giveUpAt <const> = GetGameTimer() + 2500
        while not rearDoorsOpen(vehicle, 0.5) and GetGameTimer() < giveUpAt and not isBroken(needsCarton) do
            Wait(50)
        end
    end

    if not isBroken(needsCarton) then
        askAndWait(finish, netId, detail)
    end
end

local function startThroughRear(vehicle, ...)
    if inGesture() or not DoesEntityExist(vehicle) then
        return
    end

    local args = table.pack(...)

    atTruck = true

    m:Thread(function()
        local ok, err = pcall(throughRear, vehicle, table.unpack(args, 1, args.n))

        atTruck = false

        if not ok then
            IO.Warn(('delivery: a carton could not go through the rear of a vehicle: %s'):format(tostring(err)))
        end
    end)
end

local function loadAnchor(vehicle)
    if GetEntityBoneIndexByName(vehicle, TRUNK_BONE) ~= -1 then
        return TRUNK_BONE, nil
    end

    local min = GetModelDimensions(GetEntityModel(vehicle))

    return nil, vector3(0.0, min.y, 0.0)
end

local function dimensionsOf(vehicle)
    local min, max = GetModelDimensions(GetEntityModel(vehicle))

    return { min = min, max = max }
end

local function isWalkIn(vehicle)
    return GetVehicleClass(vehicle) == rageE.VehicleClass.COMMERCIAL
end

local function isInsideCargo(vehicle, dims, coords, slack)
    local at = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z)
    return Rules.IsInsideCargo(dims, at, slack)
end

local function boneOffsets(vehicle, names)
    local offsets = {}

    for i = 1, #names do
        local bone = GetEntityBoneIndexByName(vehicle, names[i])

        if bone ~= -1 then
            local at = GetWorldPositionOfEntityBone(vehicle, bone)
            offsets[#offsets + 1] = GetOffsetFromEntityGivenWorldCoords(vehicle, at.x, at.y, at.z)
        end
    end

    return offsets
end

local function probeOf(vehicle)
    local probe = { lights = {}, seats = {}, wheels = {} }

    for _, at in ipairs(boneOffsets(vehicle, REAR_LIGHT_BONES)) do
        probe.lights[#probe.lights + 1] = at.y
    end

    for _, at in ipairs(boneOffsets(vehicle, FRONT_SEAT_BONES)) do
        probe.seats[#probe.seats + 1] = { y = at.y, z = at.z }
    end

    for _, at in ipairs(boneOffsets(vehicle, REAR_WHEEL_BONES)) do
        probe.wheels[#probe.wheels + 1] = at.x
    end

    local dome = boneOffsets(vehicle, { DOME_BONE })[1]
    probe.dome = dome and dome.z

    return probe
end

local function vanGridOf(vehicle)
    local model = GetEntityModel(vehicle)

    if grids[model] then
        return grids[model]
    end

    local dims = dimensionsOf(vehicle)
    local anchors = Rules.CargoAnchors(dims, probeOf(vehicle))
    local grid = Rules.CargoGrid(dims, anchors, CFG.CargoFloorHeight)

    if next(anchors) then
        grids[model] = grid
    end

    return grid
end

local function loadVan(vehicle)
    local limit = math.min(vehicleMod.GetVehicleModelMaxParcels(GetEntityModel(vehicle)), Rules.GridCapacity(vanGridOf(vehicle)))
    local used = {}

    for _, entry in ipairs(Entity(vehicle).state[CARGO_KEY] or {}) do
        used[#used + 1] = entry.slot
    end

    if not Rules.FirstFreeSlot(used, limit) then
        return say(m.DELIVERY_ERRORS.FULL)
    end

    startThroughRear(vehicle, 'delivery:loadStart', 'delivery:load', true, limit)
end

local function toggleRearDoors(vehicle)
    if DoesEntityExist(vehicle) then
        ask('delivery:rearDoors', NetworkGetNetworkIdFromEntity(vehicle), not rearDoorsOpen(vehicle))
    end
end

local function rearAction(vehicle, truck, walkIn)
    if truck and walkIn then
        return {
            label = i18n(rearDoorsOpen(vehicle) and 'delivery_prompt_close_rear' or 'delivery_prompt_open_rear'),
            run = function()
                toggleRearDoors(vehicle)
            end
        }
    end

    if truck then
        return {
            label = i18n('delivery_help_load'),
            run = function()
                loadVan(vehicle)
            end
        }
    end

    return {
        label = i18n('delivery_prompt_unpack'),
        run = function()
            if DoesEntityExist(vehicle) then
                ask('delivery:unpackTrunk', NetworkGetNetworkIdFromEntity(vehicle), GetVehicleClass(vehicle))
            end
        end
    }
end

local function addRearTarget(vehicle)
    local bone, offset = loadAnchor(vehicle)
    local rear = target.Entity(vehicle, { mode = REAR_PROMPT.mode, distance = REAR_PROMPT.distance, hintDistance = REAR_PROMPT.hintDistance, promptBone = bone, promptOffset = offset })

    rear:AddOption(function()
        return rearActions[vehicle] and rearActions[vehicle].label or ''
    end, 'package')
        :SetExclusive()
        :ShowWhen(function()
            return carry ~= nil and placing == nil
        end)
        :on('select', function()
            local action = rearActions[vehicle]

            if action then
                action.run()
            end
        end)

    rearTargets[vehicle] = rear
end

local function chestAction(chest)
    return {
        label = i18n('delivery_prompt_unpack'),
        run = function()
            ask('delivery:unpackChest', chest.id)
        end
    }
end

local function addChestTarget(chest)
    local zone = target.Circle({ coords = chest.coords, radius = chest:GetReach() }, { mode = 'prompt' })
    local action = chestAction(chest)

    zone:AddOption(action.label, 'package')
        :SetExclusive()
        :ShowWhen(function()
            return carry ~= nil
        end)
        :on('select', action.run)

    chestTargets[chest.id] = zone
end

local function offerCarton(ped)
    local playerIndex = NetworkGetPlayerIndexFromPed(ped)
    local serverId = playerIndex ~= -1 and GetPlayerServerId(playerIndex) or 0

    if serverId < 1 then
        return
    end

    askThen('delivery:handOver', function()
        GAME.Notification(i18n('delivery_handover_sent'))
    end, serverId)
end

local function addHandTarget(ped)
    local hand = target.Entity(ped, HANDOVER_PROMPT)
    hand:AddOption(i18n('delivery_prompt_hand_over'), 'package')
        :ShowWhen(function()
            return carry ~= nil and not carry.validated and not inGesture()
        end)
        :on('select', function()
            offerCarton(ped)
        end)

    handTargets[ped] = hand
end

local function destroyUnseen(targets, seen)
    for key, one in pairs(targets) do
        if not seen[key] then
            one:Destroy()
            targets[key] = nil
        end
    end
end

local function clearAroundTargets()
    destroyUnseen(rearTargets, {})
    destroyUnseen(chestTargets, {})
    destroyUnseen(handTargets, {})
    table.wipe(rearActions)
    walkIns, placing = {}, nil
end

local function hasTrunk(vehicle)
    return NetworkGetEntityIsNetworked(vehicle) and not rageE.RandomPopulation[GetEntityPopulationType(vehicle)] and vehicleMod.DoesVehicleHaveTrunk(vehicle) and not vehicleMod.IsFlipped(vehicle)
end

local function scanAround(coords)
    local best, bestDistance = nil, 3.0
    local vehicles = GetGamePool('CVehicle')
    local seenVehicles, seenChests, seenPlayers = {}, {}, {}
    local scannedWalkIns = {}

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local capacity = #(coords - GetEntityCoords(vehicle)) <= 8.0 and vehicleMod.GetVehicleModelMaxParcels(GetEntityModel(vehicle)) or nil

        if capacity and (capacity > 0 or hasTrunk(vehicle)) then
            local truck = capacity > 0 and not (carry and carry.validated)
            local walkIn = capacity > 0 and isWalkIn(vehicle)
            if walkIn then
                scannedWalkIns[vehicle] = dimensionsOf(vehicle)
            end

            local action = rearAction(vehicle, truck, walkIn)

            rearActions[vehicle] = action
            seenVehicles[vehicle] = true

            if not rearTargets[vehicle] then
                addRearTarget(vehicle)
            end

            local distance = #(coords - vehicleMod.GetVehicleTrunkCoords(vehicle))

            if distance <= bestDistance then
                best, bestDistance = action, distance
            end
        end
    end

    local chests = worldEditorMod.GetNodeManager('chests')
    for _, chest in pairs(chests and chests:GetAllNodes() or {}) do
        if chest.coords and #(coords - chest.coords) <= 8.0 then
            seenChests[chest.id] = true

            if not chestTargets[chest.id] then
                addChestTarget(chest)
            end

            local distance = #(coords - chest.coords)

            if distance <= math.min(chest:GetReach(), bestDistance) then
                best, bestDistance = chestAction(chest), distance
            end
        end
    end

    for _, playerId in ipairs(carry and carry.validated and {} or GetActivePlayers()) do
        local ped = GetPlayerPed(playerId)

        if playerId ~= PlayerId() and ped ~= 0 and IsPedOnFoot(ped) and #(coords - GetEntityCoords(ped)) <= 4.0 then
            seenPlayers[ped] = true

            if not handTargets[ped] then
                addHandTarget(ped)
            end
        end
    end

    destroyUnseen(rearTargets, seenVehicles)
    destroyUnseen(chestTargets, seenChests)
    destroyUnseen(handTargets, seenPlayers)

    for vehicle in pairs(rearActions) do
        if not seenVehicles[vehicle] then
            rearActions[vehicle] = nil
        end
    end

    walkIns = scannedWalkIns

    return best
end

local function openInventoryOnLoots(ids)
    local giveUpAt <const> = GetGameTimer() + LOOTS_WAIT_MS
    local known = false

    while not known and GetGameTimer() < giveUpAt do
        known = true

        for i = 1, #ids do
            known = known and inventoryMod.IsDroppedLootCreated(ids[i])
        end

        if not known then
            Wait(100)
        end
    end

    if inventoryMod.OpenPersonalInventory then
        inventoryMod.OpenPersonalInventory()
    end
end

local function unpackCarton()
    local content = contentOf(carry.label, carry.qty)
    local ids = nil

    if askAndWait('delivery:unpackStart') then
        local playing = DoesAnimDictExist(UNPACK_DICT)
        local freeDict = playing and GAME.RequestAnimDict(UNPACK_DICT)

        if playing then
            TaskPlayAnim(CPlayer().Ped, UNPACK_DICT, UNPACK_CLIP, 8.0, -8.0, UNPACK_MS, UNPACK_FLAGS, 0.0, false, false, false)
        end

        inventoryMod.ShowProgressBar(UNPACK_MS, i18n('delivery_unpacking'), content)

        local ok = holdFor(UNPACK_MS, true)

        inventoryMod.HideProgressBar()

        if playing then
            StopAnimTask(CPlayer().Ped, UNPACK_DICT, UNPACK_CLIP, 1.0)
            freeDict()
        end

        if ok then
            askThen('delivery:unpack', function(answer)
                ids = answer
            end)

            local giveUpAt <const> = GetGameTimer() + LOOTS_WAIT_MS

            while pending and not ids and GetGameTimer() < giveUpAt do
                Wait(50)
            end
        end
    end

    unpacking = false

    if ids and not isBroken(false) then
        openInventoryOnLoots(ids)
    end
end

local function walkInAround(coords)
    for vehicle, dims in pairs(walkIns) do
        if DoesEntityExist(vehicle) and rearDoorsOpen(vehicle, 0.5) then
            local slack = placing and placing.vehicle == vehicle and INSIDE_SLACK or 0.0

            if isInsideCargo(vehicle, dims, coords, slack) then
                return vehicle, dims
            end
        end
    end

    return nil, nil
end

local function updatePlacement(ped)
    local vehicle, dims = walkInAround(GetEntityCoords(ped))
    if not vehicle or not dims or inGesture() or (carry and carry.validated) then
        placing = nil

        return
    end

    if not placing or placing.vehicle ~= vehicle then
        placing = { vehicle = vehicle, dims = dims }
    end
end

local function placeCarton()
    local context = placing

    if not context or not DoesEntityExist(context.vehicle) then
        return
    end

    local coords = GetEntityCoords(CPlayer().Ped)
    local at = GetOffsetFromEntityGivenWorldCoords(context.vehicle, coords.x, coords.y, coords.z)
    local position = Rules.PlacementAt(Entity(context.vehicle).state[CARGO_KEY] or {}, at)

    if not position then
        return say(m.DELIVERY_ERRORS.CONTAINER_FULL)
    end

    ask('delivery:place', NetworkGetNetworkIdFromEntity(context.vehicle), position.x, position.y, position.z)
end

local function bendDown(clip, aborted)
    local playing = DoesAnimDictExist(BEND_DICT)
    local freeDict = playing and GAME.RequestAnimDict(BEND_DICT)

    if playing then
        TaskPlayAnim(CPlayer().Ped, BEND_DICT, clip, 8.0, -8.0, BEND_MS, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    end

    local ok = holdFor(BEND_MS, false, aborted)

    if playing then
        StopAnimTask(CPlayer().Ped, BEND_DICT, clip, 1.0)
        freeDict()
    end

    return ok
end

local function bend(gesture)
    bending = true

    m:Thread(function()
        local ok, err = pcall(gesture)

        bending = false

        if not ok then
            IO.Warn(('delivery: a carton could not be put down or picked up: %s'):format(tostring(err)))
        end
    end)
end

local function putDownCarton()
    bend(function()
        local accepted = false

        if not askThen('delivery:put', function()
            accepted = true
        end) then
            return
        end

        bendDown(BEND_CLIPS.put, function()
            return not pending and not accepted
        end)
    end)
end

local function pickUpCarton(key)
    if inGesture() or not handsFree() then
        return
    end

    bend(function()
        if bendDown(BEND_CLIPS.pick) then
            ask('delivery:pickUp', Rules.CartonOfKey(key))
        end
    end)
end

local function carryLoop()
    local wasBlocked = CPlayer.GetFlag(E.PlayerFlags.BlockAnimations)
    local buttons <const> = rageMenu.InstructionalButton.New()
    local placeHint <const> = { label = i18n('delivery_prompt_place'), run = placeCarton }
    local puttable = false
    local current, promptUp = nil, false
    local useControl <const> = GAME.GetControl('context_primary')
    local unpackControl <const> = GAME.GetControl('context_secondary')

    buttons:Add(i18n('delivery_help_unpack'), UNPACK_KEY)
    buttons:Visible(true)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local freeDict = GAME.RequestAnimDict(CARRY_DICT)

    local ok, err = pcall(function()
        local action, hinted, scanAt, animAt, refusedAt = nil, nil, 0, 0, 0

        while carrying do
            local player = CPlayer()
            local ped = player.Ped
            local now = GetGameTimer()
            local useReleased, unpackReleased = useControl:JustReleased(), unpackControl:JustReleased()

            if useReleased and current and not promptUp and not inGesture() and not player.Dead then
                current.run()
            end

            if unpackReleased and not inGesture() and not player.Dead then
                unpacking = true
                m:Thread(unpackCarton)
            end

            for i = 1, #BLOCKED_CONTROLS do
                DisableControlAction(0, BLOCKED_CONTROLS[i], true)
            end

            if GetVehiclePedIsTryingToEnter(ped) ~= 0 then
                ClearPedTasks(ped)

                if now >= refusedAt then
                    refusedAt = now + 3000
                    say(m.DELIVERY_ERRORS.CARRYING)
                end
            end

            if now >= animAt then
                animAt = now + 250

                if not inGesture() and not player.Dead and not IsPedRagdoll(ped) and not IsEntityPlayingAnim(ped, CARRY_DICT, CARRY_ANIM, 3) then
                    TaskPlayAnim(ped, CARRY_DICT, CARRY_ANIM, 8.0, 8.0, -1, CARRY_FLAGS, 0.0, false, false, false)
                end
            end

            if now >= scanAt then
                scanAt = now + 500
                action = scanAround(GetEntityCoords(ped))
            end

            updatePlacement(ped)

            local canPut = carry ~= nil and not carry.validated

            if canPut ~= puttable then
                puttable = canPut
                buttons:Remove(nil, INPUT_PUT)

                if canPut then
                    buttons:Add(i18n('delivery_help_put'), INPUT_PUT)
                end
            end

            current = placing and placeHint or action
            promptUp = target.HasPrompt()

            if (current and current.label) ~= hinted then
                hinted = current and current.label
                buttons:Remove(nil, CONTEXT_KEY)

                if hinted then
                    buttons:Add(hinted, CONTEXT_KEY, 1)
                end
            end

            buttons:Draw()

            GAME.RequirePromptAimThisFrame()

            if not inGesture() and not player.Dead then
                if canPut and IsControlJustReleased(0, INPUT_PUT) and not IsPedSwimming(ped) and not IsPedFalling(ped) then
                    putDownCarton()
                end
            end

            Wait(0)
        end
    end)

    if not ok then
        carrying = false
        IO.Warn(('the carry of a carton failed: %s'):format(tostring(err)))
    end

    unpacking = false
    clearAroundTargets()
    buttons:Destroy()
    StopAnimTask(CPlayer().Ped, CARRY_DICT, CARRY_ANIM, 1.0)
    freeDict()

    if not wasBlocked then
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    end
end

local function syncCarrying()
    local should = carry ~= nil

    if should and not carrying then
        carrying = true
        m:Thread(carryLoop)
    elseif not should then
        carrying = false
    end
end

local function clearObjective()
    if objective.blip then
        objective.blip:Destroy()
    end

    objective.blip, objective.at = nil, nil
end

local function syncObjective()
    if not carry or carry.validated then
        return clearObjective()
    end

    local at = vec3(carry.dest.x, carry.dest.y, carry.dest.z)
    if objective.blip and objective.at == at then
        return
    end

    clearObjective()

    local blip = GAME.RegisterBlip(at)

    blip:SetSprite(DEST_BLIP.sprite)
    blip:SetColour(DEST_BLIP.colour)
    blip:SetName(i18n(DEST_BLIP.name))
    blip:SetAsShortRange(false)
    blip:SetRoute(true)
    blip:Init()

    objective.blip, objective.at = blip, at
end

local function applyCarry(state)
    carry = state
    syncCarrying()
    syncObjective()

    if not state or state.validated then
        GAME.ClearMissionText()

        return
    end

    GAME.MissionText(i18n('delivery_mission_carry', contentOf(state.label, state.qty), state.buyer), 60 * 60 * 1000)
end

m:OnNet('delivery:carry', applyCarry)

m:On('stockZone', function(job, zone, prompt)
    prompt:ShowWhen(function()
        return carry == nil
    end)

    zone:AddOption(i18n('delivery_prompt_store'), 'package')
        :ShowWhen(function()
            return carry ~= nil
        end)
        :on('select', function()
            ask('delivery:store', job.societyId)
        end)
end)

local function liftCarton(key)
    laying[key] = nil

    local one = laid[key]

    if one then
        laid[key] = nil
        one.target:Destroy()
        GAME.DeleteEntity(one.object)
    end
end

local function liftCartons(eventId)
    for key, from in pairs(laying) do
        if from == eventId then
            laying[key] = nil
        end
    end

    for key, one in pairs(laid) do
        if one.eventId == eventId then
            liftCarton(key)
        end
    end
end

local function layCarton(eventId, key, carton)
    if laid[key] or laying[key] then
        return
    end

    laying[key] = eventId
    local object = GAME.SpawnObject(PARCEL_MODEL, vec3(carton.x, carton.y, carton.z), false, false, true)

    local lifted = laying[key] ~= eventId
    if lifted or not DoesEntityExist(object) then
        if not lifted then
            laying[key] = nil
        end

        GAME.DeleteEntity(object)

        return
    end

    laying[key] = nil
    PlaceObjectOnGroundProperly(object)
    FreezeEntityPosition(object, true)

    local one = { eventId = eventId, object = object, target = target.Entity(object, PARCEL_PROMPT) }
    local onGround = Rules.IsGroundEvent(eventId)
    local carrier = not onGround and Rules.WarehouseSocietyId(eventId) or nil

    one.target:AddOption(function()
        return i18n('delivery_prompt_take_carton', contentOf(carton.label, carton.qty))
    end, 'package')
        :ShowWhen(function()
            return handsFree() and not inGesture() and (onGround or m.GetCurrentJob(carrier) ~= nil)
        end)
        :on('select', function()
            if onGround then
                pickUpCarton(key)
            else
                ask('delivery:take', Rules.CartonOfKey(key))
            end
        end)

    laid[key] = one
end

local function layCartonsOf(netEvent)
    for key, carton in pairs(netEvent.data.cartons or {}) do
        m:Thread(function()
            layCarton(netEvent.id, key, carton)
        end)
    end
end

local function bindCartons(netEvent)
    if bound[netEvent] or not (Rules.IsWarehouseEvent(netEvent.id) or Rules.IsGroundEvent(netEvent.id)) then
        return
    end

    bound[netEvent] = true

    netEvent:on('subscribed', function()
        layCartonsOf(netEvent)
    end)

    netEvent:on('unsubscribed', function()
        liftCartons(netEvent.id)
    end)

    netEvent:on('destroyed', function()
        liftCartons(netEvent.id)
        bound[netEvent] = nil
    end)

    if netEventMod.IsSubscribedTo(netEvent.id) then
        layCartonsOf(netEvent)
    end
end

netEventMod:On('netEventReplicatedCreated', bindCartons)

netEventMod:OnNet('delivery:cartonLaid', function(eventId, key, carton)
    layCarton(eventId, key, carton)
end)

netEventMod:OnNet('delivery:cartonLifted', function(key)
    liftCarton(key)
end)

local function entityOf(bagName)
    local giveUpAt <const> = GetGameTimer() + 5000
    local entity = GetEntityFromStateBagName(bagName)

    while (entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < giveUpAt do
        Wait(100)
        entity = GetEntityFromStateBagName(bagName)
    end

    return entity ~= 0 and DoesEntityExist(entity) and entity or nil
end

local function removeDrawn(drawn)
    drawn.target:Destroy()
    GAME.DeleteEntity(drawn.object)
end

local function freeCargo(vehicle)
    for _, drawn in pairs(cargo[vehicle] or {}) do
        removeDrawn(drawn)
    end

    cargo[vehicle], watched[vehicle] = nil, nil
end

local function slotOffset(vehicle, place)
    local grid = vanGridOf(vehicle)

    if place > Rules.GridCapacity(grid) then
        return nil
    end

    return Rules.CellOffset(grid, Rules.SlotCell(grid, place))
end

local function attachCarton(object, vehicle, place, at)
    AttachEntityToEntity(object, vehicle, 0, at.x, at.y, at.z, 0.0, 0.0, (place * 37) % 21 - 10.0, false, false, false, false, 2, true)
end

local function drawCarton(vehicle, place, at, entry)
    local object = GAME.SpawnObject(PARCEL_MODEL, GetEntityCoords(vehicle), false, false, true, true)

    if not DoesEntityExist(vehicle) then
        GAME.DeleteEntity(object)

        return nil
    end

    SetEntityCompletelyDisableCollision(object, false, true)
    attachCarton(object, vehicle, place, at)

    local drawn = { object = object, label = entry.label, qty = entry.qty, at = at }
    local dims = isWalkIn(vehicle) and dimensionsOf(vehicle) or nil

    drawn.target = target.Entity(object, PARCEL_PROMPT)
    drawn.target:AddOption(function()
        return i18n('delivery_prompt_unload_carton', contentOf(drawn.label, drawn.qty))
    end, 'package')
        :ShowWhen(function()
            return handsFree() and not atTruck and (not dims or isInsideCargo(vehicle, dims, GetEntityCoords(CPlayer().Ped), 0.0))
        end)
        :on('select', function()
            startThroughRear(vehicle, 'delivery:unloadStart', 'delivery:unload', false, place)
        end)

    return drawn
end

local function drawCargo(vehicle, entries)
    if not DoesEntityExist(vehicle) then
        return
    end

    local drawn = cargo[vehicle]
    if not drawn then
        drawn = {}
        cargo[vehicle] = drawn
    end

    if not watched[vehicle] then
        watched[vehicle] = true
        GAME.TrackEntityDeletion(vehicle, function()
            freeCargo(vehicle)
        end)
    end

    local wanted, top = {}, 0

    if type(entries) == 'table' then
        for i = 1, #entries do
            wanted[entries[i].slot] = entries[i]
            top = math.max(top, entries[i].slot)
        end
    end

    for place, one in pairs(drawn) do
        if not wanted[place] then
            removeDrawn(one)
            drawn[place] = nil
        else
            one.label, one.qty = wanted[place].label, wanted[place].qty
        end
    end

    if top > 0 then
        for place, entry in pairs(wanted) do
            local at = entry.x and { x = entry.x, y = entry.y, z = entry.z } or slotOffset(vehicle, place)
            local one = drawn[place]

            if at and not one then
                drawn[place] = drawCarton(vehicle, place, at, entry)
            elseif at and one and (one.at.x ~= at.x or one.at.y ~= at.y or one.at.z ~= at.z) then
                attachCarton(one.object, vehicle, place, at)
                one.at = at
            end
        end
    end

    if not next(drawn) then
        cargo[vehicle] = nil
    end
end

local function renderCargo(vehicle, entries)
    if rendering[vehicle] then
        askedAgain[vehicle] = { entries = entries }
        return
    end

    rendering[vehicle] = true

    local again = { entries = entries }

    while again do
        askedAgain[vehicle] = nil

        local ok, err = pcall(drawCargo, vehicle, again.entries)

        if not ok then
            IO.Warn(('delivery: the cargo of a vehicle could not be drawn: %s'):format(tostring(err)))
        end

        again = askedAgain[vehicle]
    end

    rendering[vehicle] = nil
end

AddStateBagChangeHandler(CARGO_KEY, nil, function(bagName, _, value)
    m:Thread(function()
        local vehicle <const> = entityOf(bagName)

        if vehicle then
            renderCargo(vehicle, value)
        end
    end)
end)

local function scanCargo()
    local vehicles = GetGamePool('CVehicle')

    for i = 1, #vehicles do
        local entries = Entity(vehicles[i]).state[CARGO_KEY]

        if entries then
            renderCargo(vehicles[i], entries)
        end
    end
end

m:OnNet('delivery:handOverAsked', function(giverServerId, label, qty)
    PlaySound(-1, 'NAV', 'HUD_AMMO_SHOP_SOUNDSET', false, 0, true)

    GAME.ChoiceNotification(nil, i18n('delivery_product'), i18n('delivery_handover_request', contentOf(label, qty)), nil, nil, function()
        m:EmitServerCb('delivery:handOverAnswer', function(ok, err)
            if not ok then
                say(err)
            end
        end, giverServerId, true)
    end, function(expired)
        if not expired then
            m:EmitServerCb('delivery:handOverAnswer', function() end, giverServerId, false)
        end
    end)
end)

local function playHandOver(role, partnerServerId)
    local token = handToken + 1

    local function aborted()
        return handToken ~= token
    end

    handToken, handing = token, true

    local partner = GetPlayerFromServerId(partnerServerId)
    local freeDict = GAME.RequestAnimDict(HANDOVER_DICT)

    if partner ~= -1 then
        TaskTurnPedToFaceEntity(CPlayer().Ped, GetPlayerPed(partner), HANDOVER_TURN_MS)
    end

    local ok = holdFor(HANDOVER_TURN_MS, false, aborted)

    if ok then
        TaskPlayAnim(CPlayer().Ped, HANDOVER_DICT, HANDOVER_CLIPS[role], 8.0, -8.0, HANDOVER_ANIM_MS, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
        ok = holdFor(HANDOVER_ANIM_MS, false, aborted)
    end

    if not ok then
        StopAnimTask(CPlayer().Ped, HANDOVER_DICT, HANDOVER_CLIPS[role], 1.0)
    end

    freeDict()

    if not aborted() then
        handing = false
    end
end

m:OnNet('delivery:handOverPlay', playHandOver)

m:OnNet('delivery:handOverStop', function()
    handToken, handing = handToken + 1, false
    StopAnimTask(CPlayer().Ped, HANDOVER_DICT, HANDOVER_CLIPS.giver, 1.0)
    StopAnimTask(CPlayer().Ped, HANDOVER_DICT, HANDOVER_CLIPS.receiver, 1.0)
end)

m:OnStart(function()
    for _, netEvent in pairs(netEventMod.NetEvent.List) do
        bindCartons(netEvent)
    end

    m:Thread(scanCargo)
end)