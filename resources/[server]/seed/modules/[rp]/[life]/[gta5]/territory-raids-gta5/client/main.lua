--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("territory-raids-gta5")
local CFG = m:CFG()

local netEvents = Modules.Get("net-event")

local ui = Modules.Get("ui")

local worldEditorMod = Modules.Get("world-editor")

local spotNodes <const> = worldEditorMod.GetNodeManager("territory-raid-spots")

local spots = {}
local nearbySpot
local residentStates = {}

local function isResidentAlive(spot, index)
    local ped <const> = spot.peds[index]

    return ped ~= nil and not IsEntityDead(ped)
end

local function say(ped, speeches, params)
    PlayPedAmbientSpeechNative(ped, speeches[math.random(#speeches)], params)
end

local function shoutInFear(spot)
    for index, ped in pairs(spot.peds) do
        if isResidentAlive(spot, index) then
            say(ped, CFG.ResidentSpeeches.fear, "SPEECH_PARAMS_FORCE_SHOUTED")
        end
    end
end

local function planElapsed(spot)
    return GetCloudTimeAsInt() - spot.planStartedAt
end

local function residentSlot(spot, index)
    local gather <const> = m.GetGatherPoint(spot.seed, spot.center, m.GetGatherStep(spot.seed, planElapsed(spot)))
    local angle <const> = (index - 1) / #spot.pattern * 2.0 * math.pi
    local slot <const> = vec3(gather.x + math.cos(angle) * CFG.ResidentCircleRadius, gather.y + math.sin(angle) * CFG.ResidentCircleRadius, gather.z)

    return slot, GetHeadingFromVector_2d(gather.x - slot.x, gather.y - slot.y)
end

local function removeResidents(spot)
    for _, ped in pairs(spot.peds) do
        residentStates[ped] = nil

        DeleteEntity(ped)
    end

    spot.peds = {}
    spot.spawning = nil
end

local function spawnResidents(spot)
    local spawning <const> = {}

    spot.spawning = spawning

    for index, resident in ipairs(spot.pattern) do
        if not spot.downed[index] then
            local slot <const>, heading <const> = residentSlot(spot, index)
            local ped <const> = GAME.SpawnPed(resident.model, slot, heading, false, true)

            if spot.spawning ~= spawning then
                DeleteEntity(ped)

                return
            end

            for _, variation in ipairs(resident.components or {}) do
                SetPedComponentVariation(ped, variation.component, variation.drawable, variation.texture, 0)
            end

            spot.peds[index] = ped
        end
    end
end

local function applyState(spot, data)
    local previousPhase <const> = spot.phase

    spot.pattern = m.ResidentPatterns[spot.patternId] or {}
    spot.phase = data.phase
    spot.seed = data.seed
    spot.planStartedAt = data.planStartedAt
    spot.downed = data.downed
    spot.ownerId = data.ownerId

    if not data.spawned then
        removeResidents(spot)

        return
    end

    for index in pairs(data.downed) do
        if isResidentAlive(spot, index) then
            SetEntityHealth(spot.peds[index], 0)
        end
    end

    if not spot.spawning and spot.phase ~= m.ResidentPhase.FLEE then
        m:Thread(function()
            spawnResidents(spot)
        end)
    elseif previousPhase and previousPhase ~= spot.phase and spot.phase ~= m.ResidentPhase.CALM then
        shoutInFear(spot)
    end
end

local function addSpot(node)
    local spot <const> = {
        id = node.id,
        patternId = node.patternId,
        center = node.center,
        peds = {},
        nextChatAt = 0,
        nextGreetAt = 0,
        nextPanicAt = 0,
    }

    spot.netEvent = netEvents.NetEvent(m.SpotNetEventId(spot.id), spot.center, 0, {}, CFG.SpotNearbyDistance)

    spot.netEvent:on("subscribed", function(_, data)
        nearbySpot = spot

        applyState(spot, data)
    end)

    spot.netEvent:on("unsubscribed", function()
        if nearbySpot == spot then
            nearbySpot = nil
        end

        spot.phase = nil

        removeResidents(spot)
    end)

    spots[spot.id] = spot
end

local function removeSpot(node)
    local spot <const> = spots[node.id]

    removeResidents(spot)

    netEvents.NetEvent.List[spot.netEvent:GetId()] = nil

    if nearbySpot == spot then
        nearbySpot = nil
    end

    spots[node.id] = nil
end

spotNodes:on("created", addSpot)
spotNodes:on("destroyed", removeSpot)

netEvents:OnNet("raid:state", function(spotId, data)
    applyState(spots[spotId], data)
end)

m:OnStop(function()
    for _, spot in pairs(spots) do
        removeResidents(spot)
    end
end)

local SLOT_REACHED_DISTANCE <const> = 1.0

local function joinGroup(ped, spot, index, state)
    local slot <const>, heading <const> = residentSlot(spot, index)

    if #(GetEntityCoords(ped) - slot) > SLOT_REACHED_DISTANCE then
        if state.settled or GetEntitySpeed(ped) < 0.1 then
            state.settled = false

            TaskFollowNavMeshToCoord(ped, slot.x, slot.y, slot.z, 1.0, -1, 0.25, rageE.NavScriptFlags.DEFAULT, heading)
        end

        return
    end

    if not state.settled then
        state.settled = true

        local coords <const> = GetEntityCoords(ped)
        TaskStartScenarioAtPosition(ped, CFG.ResidentScenarios[(index - 1) % #CFG.ResidentScenarios + 1], coords.x, coords.y, coords.z, heading, 0, true, false)
    end
end

local FLEE_DISTANCE <const> = 100.0

local function applyPhase(ped, spot, index)
    SetBlockingOfNonTemporaryEvents(ped, spot.phase ~= m.ResidentPhase.FLEE)

    if spot.phase == m.ResidentPhase.CALM then
        return
    end

    ClearPedTasksImmediately(ped)

    if spot.phase == m.ResidentPhase.RAID then
        TaskCower(ped, -1)

        return
    end

    local angle <const> = m.SeededRandom(spot.seed, index, 9) * 2.0 * math.pi
    local direction <const> = vec3(math.cos(angle), math.sin(angle), 0.0)
    local target <const> = spot.center + direction * FLEE_DISTANCE

    TaskFollowNavMeshToCoord(ped, target.x, target.y, target.z, 3.0, -1, 0.25, rageE.NavScriptFlags.GO_FAR_AS_POSSIBLE_IF_TARGET_NAVMESH_NOT_LOADED, GetHeadingFromVector_2d(direction.x, direction.y))
end

local function updateResident(spot, index, ped)
    local state = residentStates[ped]

    if not state or state.phase ~= spot.phase then
        state = { phase = spot.phase, settled = false }
        residentStates[ped] = state

        applyPhase(ped, spot, index)
    end

    if spot.phase == m.ResidentPhase.CALM then
        joinGroup(ped, spot, index, state)
    end
end

local function reportDeaths(spot)
    if spot.ownerId ~= CPlayer().ServerID then
        return
    end

    for index, ped in pairs(spot.peds) do
        if not spot.downed[index] and IsEntityDead(ped) then
            spot.downed[index] = true

            m:EmitServer("residentDown", spot.id, index)
        end
    end
end

local function startResidentConversation(spot)
    local now <const> = GetGameTimer()
    local count <const> = #spot.pattern

    if now < spot.nextChatAt or count < 2 then
        return
    end

    spot.nextChatAt = now + CFG.ResidentChatInterval * 1000

    if math.random() >= CFG.ResidentChatChance then
        return
    end

    local speakerIndex <const> = math.random(count)
    local replierIndex <const> = (speakerIndex + math.random(count - 1) - 1) % count + 1
    local speaker <const> = spot.peds[speakerIndex]

    if not isResidentAlive(spot, speakerIndex) or GetEntitySpeed(speaker) > 0.2 then
        return
    end

    say(speaker, CFG.ResidentSpeeches.chat, "SPEECH_PARAMS_FORCE_NORMAL")

    SEED.SetTimeout(CFG.ResidentChatReplyDelay, function()
        if isResidentAlive(spot, replierIndex) then
            say(spot.peds[replierIndex], CFG.ResidentSpeeches.reply, "SPEECH_PARAMS_FORCE_NORMAL")
        end
    end)
end

local function talkToNearbyPlayer(spot)
    local now <const> = GetGameTimer()

    if now < spot.nextGreetAt then
        return
    end

    local playerPed <const> = CPlayer().Ped
    local playerCoords <const> = GetEntityCoords(playerPed)
    local closestPed
    local closestDistance = CFG.ResidentGreetDistance

    for index, ped in pairs(spot.peds) do
        local distance <const> = isResidentAlive(spot, index) and #(GetEntityCoords(ped) - playerCoords)

        if distance and distance < closestDistance then
            closestPed = ped
            closestDistance = distance
        end
    end

    if not closestPed then
        return
    end

    spot.nextGreetAt = now + CFG.ResidentGreetCooldown * 1000

    if IsPedArmed(playerPed, rageE.WeaponCheckFlags.INCLUDE_GUN) then
        say(closestPed, CFG.ResidentSpeeches.threat, "SPEECH_PARAMS_FORCE_SHOUTED")

        return
    end

    say(closestPed, CFG.ResidentSpeeches.greet, "SPEECH_PARAMS_FORCE_NORMAL")
end

local function panic(spot)
    local now <const> = GetGameTimer()

    if now < spot.nextPanicAt or #spot.pattern == 0 then
        return
    end

    spot.nextPanicAt = now + CFG.ResidentPanicInterval * 1000

    local index <const> = math.random(#spot.pattern)

    if isResidentAlive(spot, index) then
        say(spot.peds[index], CFG.ResidentSpeeches.fear, "SPEECH_PARAMS_FORCE_SHOUTED")
    end
end

m:Thread(function()
    while true do
        Wait(CFG.ResidentDriveInterval)

        if nearbySpot then
            reportDeaths(nearbySpot)

            for index, ped in pairs(nearbySpot.peds) do
                if isResidentAlive(nearbySpot, index) then
                    updateResident(nearbySpot, index, ped)
                end
            end

            if nearbySpot.phase == m.ResidentPhase.CALM then
                startResidentConversation(nearbySpot)
                talkToNearbyPlayer(nearbySpot)
            elseif nearbySpot.phase == m.ResidentPhase.RAID then
                panic(nearbySpot)
            end
        end
    end
end)

local function isCalmResident(spot, entity)
    if spot.phase ~= m.ResidentPhase.CALM then
        return false
    end

    for _, ped in pairs(spot.peds) do
        if ped == entity then
            return true
        end
    end

    return false
end

m:Thread(function()
    while true do
        Wait(250)

        if nearbySpot then
            local found <const>, entity <const> = GetEntityPlayerIsFreeAimingAt(CPlayer().ID)

            if found and isCalmResident(nearbySpot, entity) then
                m:EmitServer("attemptRaid", nearbySpot.id)

                Wait(2000)
            end
        end
    end
end)

local raidZoneBlip
local raidEndsAt

local function createZoneBlip(center)
    return GAME.RegisterBlip(vec3(center.x, center.y, center.z), true)
        :SetRadius(CFG.RaidZoneRadius)
        :SetColour(CFG.ZoneBlip.colour)
        :SetAlpha(CFG.ZoneBlip.alpha)
        :SetDisplay(CFG.ZoneBlip.display)
        :SetAsShortRange(false)
        :SetFlashes(true)
        :Init()
end

m:OnNet("raidStarted", function(duration, center)
    raidEndsAt = GetGameTimer() + duration * 1000
    raidZoneBlip = createZoneBlip(center)

    PlaySoundFrontend(-1, "LOOSE_MATCH", "HUD_MINI_GAME_SOUNDSET", false)
    PlaySoundFrontend(-1, "Oneshot_Final", "MP_MISSION_COUNTDOWN_SOUNDSET", false)
    PlaySoundFrontend(-1, "Boss_Message_Orange", "GTAO_Boss_Goons_FM_Soundset", false)

    PrepareMusicEvent("JOSH3_COPS")
    TriggerMusicEvent("JOSH3_COPS")

    ui.ShowSplash(i18n("raid_started"), "", 4500)

    m:Thread(function()
        while raidEndsAt do
            local remaining <const> = Utils.Math.Round((raidEndsAt - GetGameTimer()) / 1000)

            if remaining > 0 then
                GAME.MissionText(i18n(remaining > 1 and "raid_stay_near_group" or "raid_stay_near_group_one", remaining))
            end

            Wait(0)
        end
    end)
end)

local function raidEndMessage(reason, granted)
    if reason ~= m.RaidEndReason.SUCCESS then
        if reason == m.RaidEndReason.LEFT_ZONE then
            return i18n("raid_left_zone")
        end

        if reason == m.RaidEndReason.DIED then
            return i18n("raid_died")
        end

        return i18n("raid_cancelled")
    end

    if granted <= 0 then
        return i18n("raid_influence_capped")
    end

    return i18n("raid_influence_granted", granted)
end

m:OnNet("raidEnded", function(reason, granted)
    raidEndsAt = nil

    if raidZoneBlip then
        raidZoneBlip:Remove()
        raidZoneBlip = nil
    end

    GAME.ClearMissionText()

    PrepareMusicEvent("JOSH3_COPS_LOST")
    TriggerMusicEvent("JOSH3_COPS_LOST")

    ui.ShowSplash(i18n(reason == m.RaidEndReason.SUCCESS and "raid_succeeded" or "raid_failed"), raidEndMessage(reason, granted), 10000)
end)

local defenderBlips = {}
local defenderZoneBlips = {}

m:OnNet("defenderAlert", function(payload)
    local existing <const> = defenderBlips[payload.spotId]

    if existing then
        existing:Remove()
        defenderZoneBlips[payload.spotId]:Remove()
    end

    local coords <const> = vec3(payload.center.x, payload.center.y, payload.center.z)
    local blip <const> = GAME.RegisterBlip(coords)
    blip:SetSprite(CFG.DefenderBlip.sprite)
    blip:SetColour(CFG.DefenderBlip.colour)
    blip:SetScale(CFG.DefenderBlip.scale)
    blip:SetName(CFG.DefenderBlip.name)
    blip:SetAsShortRange(false)
    blip:Pulse()
    blip:Init()

    defenderBlips[payload.spotId] = blip
    defenderZoneBlips[payload.spotId] = createZoneBlip(coords)

    GAME.ChoiceNotification(
        i18n("raid_in_progress"),
        payload.territoryLabel or i18n("illegal_territory"),
        i18n("raid_defender_alert"),
        "DIA_SHOP",
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )

    PlaySoundFrontend(-1, "Start_Squelch", "CB_RADIO_SFX", false)
end)

m:OnNet("defenderClear", function(payload)
    local blip <const> = defenderBlips[payload.spotId]

    if blip then
        blip:Remove()

        defenderZoneBlips[payload.spotId]:Remove()
        defenderBlips[payload.spotId] = nil
        defenderZoneBlips[payload.spotId] = nil
    end

    GAME.Notification(i18n(payload.success and "raid_succeeded" or "raid_defender_won"))
end)
