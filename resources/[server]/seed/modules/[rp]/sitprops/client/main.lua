--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("sitprops")
local CFG = m:CFG()

local target = Modules.Get('target')
local ui <const> = Modules.Get('ui')
local peds <const> = Modules.Get('peds')
local items <const> = Modules.Get('items')

local ATTACH_PERSON_REACH <const> = 2.0
local PROP_GESTURE_DICT <const> = 'gestures@f@standing@casual'
local PROP_GESTURE_CLIP <const> = 'gesture_hand_down'
local PROP_GESTURE_DURATION <const> = 1000

local PROP_FIND_RADIUS <const> = 1.0
local STAND_EDGE_MARGIN <const> = 0.3

m.standUpDisabledNextFrame = false
m.held = false
m.movesAsked = 0

local function getSeatsByDistance(offsets, entity, aimCoords)
    local order = {}
    local distances = {}

    for i = 1, #offsets do
        local offset = offsets[i]

        order[i] = i
        distances[i] = #(GetOffsetFromEntityInWorldCoords(entity, offset.x, offset.y, offset.z) - aimCoords)
    end

    table.sort(order, function(a, b)
        return distances[a] < distances[b]
    end)

    return order
end

local function getSeatWidth(isLay, emote)
    if isLay then
        return CFG.Objects.BenchLayAnimation.width
    end

    return (emote or m.GetSitPresetEmote())?.options?.sitWidth or CFG.Objects.SitAnimation.width
end

local function getAmbientSitters(object)
    local modelMin <const>, modelMax <const> = GetModelDimensions(GetEntityModel(object))
    local pool <const> = GetGamePool("CPed")
    local sitters = {}

    for i = 1, #pool do
        local ped <const> = pool[i]

        if not IsPedAPlayer(ped) and (GetEntityAttachedTo(ped) == object or IsPedUsingAnyScenario(ped)) then
            local coords <const> = GetEntityCoords(ped)
            local offset <const> = GetOffsetFromEntityGivenWorldCoords(object, coords.x, coords.y, coords.z)

            if offset.x > modelMin.x and offset.x < modelMax.x and offset.y > modelMin.y and offset.y < modelMax.y then
                sitters[#sitters + 1] = offset
            end
        end
    end

    return sitters
end

local function getSeatedOthers(object)
    local modelMin <const>, modelMax <const> = GetModelDimensions(GetEntityModel(object))
    local players <const> = GetActivePlayers()
    local ownId <const> = CPlayer().ID
    local seated = getAmbientSitters(object)

    for i = 1, #players do
        local player <const> = players[i]

        if player ~= ownId and SEED.GetPlayerState(GetPlayerServerId(player)).sitSeat then
            local coords <const> = GetEntityCoords(GetPlayerPed(player))
            local offset <const> = GetOffsetFromEntityGivenWorldCoords(object, coords.x, coords.y, coords.z)

            if offset.x > modelMin.x and offset.x < modelMax.x and offset.y > modelMin.y and offset.y < modelMax.y then
                seated[#seated + 1] = offset
            end
        end
    end

    return seated
end

local function getBenchAim(object, targetCoords, isLay, width)
    local model = GetEntityModel(object)
    local modelMin, modelMax = GetModelDimensions(model)
    local aim = GetOffsetFromEntityGivenWorldCoords(object, targetCoords.x, targetCoords.y, targetCoords.z)

    local range = CFG.Locations[m.GetObjectIndexFromModel(model)].benchRange or vec2(modelMin.x, modelMax.x)
    local sitters <const> = getAmbientSitters(object)
    local blocked = {}

    for i = 1, #sitters do
        blocked[i] = { x = sitters[i].x, width = CFG.Objects.SitAnimation.width }
    end

    return { x = aim.x, width = width or getSeatWidth(isLay), min = range.x, max = range.y, lay = isLay, blocked = blocked }
end

m.GetBenchAim = getBenchAim

local function getSeatKey(object)
    if NetworkGetEntityIsNetworked(object) then
        return 'net:' .. NetworkGetNetworkIdFromEntity(object)
    end

    local coords = GetEntityCoords(object)

    return ('%d:%.1f:%.1f:%.1f'):format(GetEntityModel(object), coords.x, coords.y, coords.z)
end

m.GetSeatKey = getSeatKey

local currObject = {}
local seatBlocks = {}

local function setSeatBlock(serverId, block)
    if seatBlocks[serverId] then
        RemoveScenarioBlockingArea(seatBlocks[serverId], false)

        seatBlocks[serverId] = nil
    end

    if block then
        local from <const>, to <const> = block.coords - vec3(block.reach, block.reach, block.reach), block.coords + vec3(block.reach, block.reach, block.reach)

        seatBlocks[serverId] = AddScenarioBlockingArea(from.x, from.y, from.z, to.x, to.y, to.z, false, false, true, false)
    end
end

AddStateBagChangeHandler("sitSeat", nil, function(bagName, _, seat)
    local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))

    if serverId and serverId ~= CPlayer().ServerID then
        setSeatBlock(serverId, seat?.block)
    end
end)

AddEventHandler("onPlayerDropped", function(serverId)
    setSeatBlock(serverId, nil)
end)

m:OnStop(function()
    for serverId in pairs(seatBlocks) do
        setSeatBlock(serverId, nil)
    end
end)

local function shareSeatBlock(block)
    setSeatBlock(CPlayer().ServerID, block)
    m.ShareSeatBlock(block)
end

local function blockAmbientSitters()
    local location <const> = CFG.Locations[currObject.cfgIdx]
    local offset <const> = currObject.animOffset or m.SeatValue(location.animOffset, currObject.seatIndex)
    local isLay <const> = (currObject.anim or m.animSelected) == m.AnimTypes.BENCH_LAY

    local block <const> = {
        coords = GetOffsetFromEntityInWorldCoords(currObject.id, offset.x, offset.y, offset.z),
        reach = (getSeatWidth(isLay) + CFG.Objects.SitAnimation.width) * 0.5 + m.SeatGap
    }

    shareSeatBlock(block)
end

local function startSeated(benchX, seatIndex, transition)
    if benchX then
        local animOffset = CFG.Locations[currObject.cfgIdx].animOffset
        currObject.animOffset = vec3(benchX, animOffset.y, animOffset.z)
    end

    currObject.seatIndex = seatIndex

    blockAmbientSitters()

    return m.TriggerAnim(currObject, seatIndex, nil, transition)
end

local function takeSeat(seat, transition)
    m:EmitServerCb("enter", function(success, benchX, seatIndex)
        if not success then
            GAME.Notification(i18n('seat_already_taken'))
            table.wipe(currObject)

            return
        end

        startSeated(benchX, seatIndex, transition)
    end, getSeatKey(currObject.id), seat)
end

local function getSeatRequest(object, cfgIdx, hitCoords, anim)
    local objectData = CFG.Locations[cfgIdx]

    if objectData.bench then
        return getBenchAim(object, hitCoords, anim == m.AnimTypes.BENCH_LAY)
    end

    local sitters <const> = getAmbientSitters(object)

    if type(objectData.animOffset) == 'table' then
        local indices = {}

        for _, index in ipairs(getSeatsByDistance(objectData.animOffset, object, hitCoords)) do
            local isFree = true

            for i = 1, #sitters do
                isFree = isFree and #(sitters[i].xy - objectData.animOffset[index].xy) > CFG.Objects.SitAnimation.width
            end

            if isFree then
                indices[#indices + 1] = index
            end
        end

        return { indices = indices }
    end

    return #sitters > 0 and { indices = {} } or {}
end

function m.Enter(object)
    currObject = object
    takeSeat({})
end

function m.RefreshSeat(emote)
    if not m.inUse or not currObject.id or currObject.stand then
        return false
    end

    if not m.UsesSitEmote(currObject, currObject.seatIndex) then
        return false
    end

    if not CFG.Locations[currObject.cfgIdx].bench then
        currObject.emote = emote
        m.TriggerAnim(currObject, currObject.seatIndex, nil, m.Transitions.SLIDE)

        return true
    end

    emote = emote or m.GetSitPresetEmote() or false

    m:EmitServerCb("resize", function(success, benchX)
        if not m.inUse then
            return
        end

        if not success then
            GAME.Notification(i18n('sitprops_no_room'))
            return
        end

        currObject.animOffset = vec3(benchX, currObject.animOffset.y, currObject.animOffset.z)
        currObject.emote = emote
        m.TriggerAnim(currObject, currObject.seatIndex, nil, m.Transitions.SLIDE)
    end, getSeatWidth(false, emote))

    return true
end

local function isSeatPoseKept(ped)
    local seatAnim <const> = m.seatAnim
    if not seatAnim or m.inTransition then
        return true
    end

    if seatAnim.dict and IsEntityPlayingAnim(ped, seatAnim.dict, seatAnim.anim, 3) then
        return true
    end

    return IsPedUsingAnyScenario(ped) or GetScriptTaskStatus(ped, `SCRIPT_TASK_PLAY_ANIM`) ~= 7
end

local locationsObjectsModels = {}
local locationsObjectsModelsToIdx = {}

local cfgLocations = CFG.Locations
for i = 1, #cfgLocations do
    local objModel = cfgLocations[i].object
    locationsObjectsModels[objModel] = true
    locationsObjectsModelsToIdx[objModel] = i
end

local function getObjectIndexFromModel(objectModel)
    return locationsObjectsModelsToIdx[objectModel]
end

m.GetObjectIndexFromModel = getObjectIndexFromModel

local cfgStandLocations = CFG.StandLocations or {}
local standLocationsByModel = {}

for i = 1, #cfgStandLocations do
    standLocationsByModel[cfgStandLocations[i].object] = cfgStandLocations[i]
end

local function getStandPlacement(object, hitCoords, location)
    local center <const> = GetEntityCoords(object)
    local contact = hitCoords
    local normalX, normalY = hitCoords.x - center.x, hitCoords.y - center.y

    if location.shape == 'box' then
        local modelMin <const>, modelMax <const> = GetModelDimensions(GetEntityModel(object))
        local localHit <const> = GetOffsetFromEntityGivenWorldCoords(object, hitCoords.x, hitCoords.y, hitCoords.z)
        local faces <const> = {
            { distance = localHit.x - modelMin.x, x = -1.0, y = 0.0 },
            { distance = modelMax.x - localHit.x, x = 1.0, y = 0.0 },
            { distance = localHit.y - modelMin.y, x = 0.0, y = -1.0 },
            { distance = modelMax.y - localHit.y, x = 0.0, y = 1.0 }
        }
        local face = faces[1]

        for i = 2, #faces do
            if faces[i].distance < face.distance then
                face = faces[i]
            end
        end

        local contactX, contactY

        if face.x ~= 0.0 then
            contactX = face.x < 0.0 and modelMin.x or modelMax.x
            contactY = math.min(math.max(localHit.y, modelMin.y + STAND_EDGE_MARGIN), modelMax.y - STAND_EDGE_MARGIN)
        else
            contactX = math.min(math.max(localHit.x, modelMin.x + STAND_EDGE_MARGIN), modelMax.x - STAND_EDGE_MARGIN)
            contactY = face.y < 0.0 and modelMin.y or modelMax.y
        end

        local outward <const> = GetOffsetFromEntityInWorldCoords(object, face.x, face.y, 0.0) - GetOffsetFromEntityInWorldCoords(object, 0.0, 0.0, 0.0)
        contact = GetOffsetFromEntityInWorldCoords(object, contactX, contactY, localHit.z)
        normalX, normalY = outward.x, outward.y
    end

    local length = math.sqrt(normalX * normalX + normalY * normalY)
    if length < 0.01 then
        local playerCoords <const> = CPlayer().Coords
        normalX, normalY = playerCoords.x - center.x, playerCoords.y - center.y
        length = math.sqrt(normalX * normalX + normalY * normalY)
    end

    local depth <const> = CFG.Objects.StandAnimation.depth
    return {
        coords = vec3(contact.x + normalX / length * depth, contact.y + normalY / length * depth, contact.z),
        heading = GetHeadingFromVector_2d(normalX, normalY)
    }
end

local function getStandCoords(ped, coords)
    local start <const> = GetEntityCoords(ped)
    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(coords.x, coords.y, start.z + 1.0, false)
    return vec3(coords.x, coords.y, found and groundZ + GetEntityHeightAboveGround(ped) or start.z)
end

local function notifyError(err)
    local labels <const> = {
        [m.Errors.GENERIC] = 'generic_error',
        [m.Errors.TOO_FAR] = 'you_are_too_far_away',
        [m.Errors.NOT_CUFFED] = 'the_player_must_be_handcuffed',
        [m.Errors.SEAT_TAKEN] = 'seat_already_taken',
        [m.Errors.ATTACHED] = 'sitprops_person_attached',
        [m.Errors.NOT_ATTACHED] = 'sitprops_person_not_attached',
        [m.Errors.SELF_CUFFED] = 'peds_action_cuffed',
        [m.Errors.TARGET_IN_VEHICLE] = 'items_cuffs_target_in_vehicle',
        [m.Errors.TARGET_BUSY] = 'peds_action_target_attached'
    }

    GAME.Notification(i18n(labels[err] or 'generic_error'))
end

function m.GetAttachableModels()
    local models = {}

    for i = 1, #cfgLocations do
        if not cfgLocations[i].bed then
            models[#models + 1] = cfgLocations[i].object
        end
    end

    for i = 1, #cfgStandLocations do
        models[#models + 1] = cfgStandLocations[i].object
    end

    return models
end

function m.IsHeld()
    return m.held
end

function m.IsPedAttached(ped)
    local playerIndex <const> = NetworkGetPlayerIndexFromPed(ped)
    if playerIndex == -1 then
        return false
    end

    return SEED.GetPlayerState(GetPlayerServerId(playerIndex)).attachedToProp == true
end

function m.GetClosestFreeCuffedPerson()
    local coords <const> = CPlayer().Coords
    local cuffed <const> = items.GetCuffedPlayerTargets(coords, ATTACH_PERSON_REACH, ATTACH_PERSON_REACH)
    local closest, closestDistance = nil, ATTACH_PERSON_REACH

    for _, found in pairs(cuffed) do
        local ped <const> = found.entity
        local distance <const> = #(GetEntityCoords(ped) - coords)

        if distance <= closestDistance and GetEntityAttachedTo(ped) == 0 and not IsPedInAnyVehicle(ped, true) and not IsEntityDead(ped) and not m.IsPedAttached(ped) then
            closest, closestDistance = found.data, distance
        end
    end

    return closest
end

function m.CanAttachPerson()
    return not items.IsPlayerCuffed() and (peds.AttachInfos.isHolder or m.GetClosestFreeCuffedPerson() ~= nil)
end

local function playPropGesture()
    local freeDict <const> = GAME.RequestAnimDict(PROP_GESTURE_DICT)
    TaskPlayAnim(CPlayer().Ped, PROP_GESTURE_DICT, PROP_GESTURE_CLIP, 8.0, -8.0, PROP_GESTURE_DURATION, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    freeDict()
end

function m.AttachEscorted(object, hitCoords, request)
    local attachInfos <const> = peds.AttachInfos
    local model <const> = GetEntityModel(object)
    local cfgIdx <const> = getObjectIndexFromModel(model)
    local standLocation <const> = standLocationsByModel[model]
    local targetServerId <const> = attachInfos.isHolder and attachInfos.pairId or m.GetClosestFreeCuffedPerson()

    if not targetServerId or (not cfgIdx and not standLocation) then
        return
    end

    local prop <const> = {
        key = getSeatKey(object),
        model = model,
        coords = GetEntityCoords(object),
        netId = NetworkGetEntityIsNetworked(object) and NetworkGetNetworkIdFromEntity(object) or nil
    }

    local seat
    if cfgIdx then
        seat = getSeatRequest(object, cfgIdx, hitCoords, m.AnimTypes.SIT)
    else
        prop.stand = getStandPlacement(object, hitCoords, standLocation)
        seat = {}
    end

    local err <const> = request(targetServerId, prop, seat)

    if err then
        notifyError(err)

        return
    end

    attachInfos.isHolder = false
    playPropGesture()
end

function m.DetachEscorted(targetServerId, request)
    local err <const> = request(targetServerId)

    if err then
        notifyError(err)
        return
    end

    playPropGesture()
end

local function findProp(prop)
    if prop.netId then
        local object <const> = NetworkGetEntityFromNetworkId(prop.netId)

        if object ~= 0 and DoesEntityExist(object) then
            return object
        end

        return nil
    end

    local object <const> = GetClosestObjectOfType(prop.coords.x, prop.coords.y, prop.coords.z, PROP_FIND_RADIUS, prop.model, false, false, false)
    if object ~= 0 then
        return object
    end

    return nil
end

local function isPropLost(object)
    return not DoesEntityExist(object.id) or HasObjectBeenBroken(object.id, 0) or #(GetEntityCoords(object.id) - object.propCoords) > 1.0
end

m:OnNet('seatEscorted', function(prop, benchX, seatIndex)
    local attachInfos <const> = peds.AttachInfos
    local ped <const> = CPlayer().Ped

    attachInfos.isHolded = false
    attachInfos.pairId = nil

    if GetEntityAttachedTo(ped) ~= 0 then
        DetachEntity(ped, true, false)
    end

    local object <const> = findProp(prop)
    local cfgIdx <const> = getObjectIndexFromModel(prop.model)

    if not object or (not cfgIdx and not prop.stand) then
        m:EmitServer('leave')

        return
    end

    if m.inUse then
        m.StandUp(true)
    end

    currObject.id = object
    currObject.propCoords = GetEntityCoords(object)
    currObject.emote = false
    m.animSelected = m.AnimTypes.SIT
    m.held = true

    if prop.stand then
        currObject.stand = { coords = getStandCoords(ped, prop.stand.coords), heading = prop.stand.heading }
        m.TriggerAnim(currObject)

        return
    end

    currObject.cfgIdx = cfgIdx
    startSeated(benchX, seatIndex)
end)

m:OnNet('releaseEscorted', function()
    if m.held then
        m.StandUp()
    end
end)

m:OnStart(function()
    m.inUse = false
    m.PlayerLastCoords = vector3(0.0, 0.0, 0.0)

    m.animSelected = 0
    local canSleep = false

    if IS_GTA5 then
        local function canSit()
            return not m.inUse and canSleep and not items.IsPlayerCuffed() and not CPlayer.GetFlag(E.PlayerFlags.BlockAnimations)
        end

        local function sit(object, cfgIdx, anim, hitCoords)
            if currObject.id == object then
                return
            end

            currObject.id = object
            currObject.cfgIdx = cfgIdx
            m.animSelected = anim

            takeSeat(getSeatRequest(object, cfgIdx, hitCoords, anim), m.Transitions.ENTER)
        end

        for i = 1, #CFG.Locations do
            if i % 10 == 0 then
                Wait(0)
            end

            local cfgLocation = cfgLocations[i]
            local t = target.Model(cfgLocation.object, { distance = 2.0 })

            local function addSitOption(label, icon, anim)
                t:AddOption(label, icon):ShowWhen(canSit):on('select', function(ctx)
                    sit(ctx.entity, i, anim, ctx.coords)
                end)
            end

            addSitOption(i18n("sit"), 'armchair', m.AnimTypes.SIT)

            if cfgLocation.bench then
                addSitOption(i18n("sitprops_lie_down"), 'bed', m.AnimTypes.BENCH_LAY)
            end

            if cfgLocation.bed then
                addSitOption(i18n("sitprops_lie_back"), 'armchair', m.AnimTypes.BED_BACK)
                addSitOption(i18n("sitprops_lie_stomach"), 'bed', m.AnimTypes.BED_STOMACH)
            end
        end

        local attachedServerIds <const> = {}
        local attachedPeds <const> = {}

        AddStateBagChangeHandler('attachedToProp', nil, function(bagName, _, value)
            local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))

            if serverId and serverId ~= CPlayer().ServerID then
                attachedServerIds[serverId] = value ~= nil and true or nil
            end
        end)

        local activePlayers <const> = GetActivePlayers()

        for i = 1, #activePlayers do
            local serverId <const> = GetPlayerServerId(activePlayers[i])

            if serverId ~= CPlayer().ServerID and SEED.GetPlayerState(serverId).attachedToProp ~= nil then
                attachedServerIds[serverId] = true
            end

            if serverId ~= CPlayer().ServerID then
                setSeatBlock(serverId, SEED.GetPlayerState(serverId).sitSeat?.block)
            end
        end

        target.PreferPeds(function()
            table.wipe(attachedPeds)

            for serverId in pairs(attachedServerIds) do
                local playerIndex <const> = GetPlayerFromServerId(serverId)

                if playerIndex == -1 then
                    attachedServerIds[serverId] = nil
                else
                    attachedPeds[#attachedPeds + 1] = GetPlayerPed(playerIndex)
                end
            end

            return attachedPeds
        end)

        local SIT_REACH <const> = 2.0
        local SIT_SCAN_DELAY <const> = 300
        local sitHints <const> = ui.Hints.New()

        local nearSeats = nil
        local aimedSeat = nil
        local shownLabel = nil

        GAME.GetControl('context_secondary'):on('pressed', function()
            if m.inUse then
                if not m.held and not m.standUpDisabledNextFrame and not m.inTransition then
                    m:Thread(function()
                        m.PlayGetUp(currObject)
                    end)
                end

                return
            end

            local aimed <const> = aimedSeat
            if aimed and canSit() and DoesEntityExist(aimed.candidate.object) then
                local candidate <const>, offset <const> = aimed.candidate, aimed.offset
                sit(candidate.object, candidate.cfgIdx, candidate.bed and m.AnimTypes.BED_BACK or m.AnimTypes.SIT, GetOffsetFromEntityInWorldCoords(candidate.object, offset.x, offset.y, offset.z))
            end
        end)

        local BED_POSES <const> = { m.AnimTypes.SIT, m.AnimTypes.BED_BACK, m.AnimTypes.BED_STOMACH }
        local BENCH_POSES <const> = { m.AnimTypes.SIT, m.AnimTypes.BENCH_LAY }

        local function isOnBed()
            return m.inUse and not m.inTransition and currObject.cfgIdx and cfgLocations[currObject.cfgIdx].bed or false
        end

        local function isOnBench()
            return m.inUse and not m.inTransition and currObject.cfgIdx and cfgLocations[currObject.cfgIdx].bench and currObject.animOffset ~= nil or false
        end

        local function switchPose(step)
            local onBench <const> = isOnBench()

            if not onBench and not isOnBed() then return end

            local poses <const> = onBench and BENCH_POSES or BED_POSES
            local current <const> = currObject.anim or m.animSelected
            local nextPose = poses[1]

            for i = 1, #poses do
                if poses[i] == current then
                    nextPose = poses[(i - 1 + step) % #poses + 1]
                end
            end

            if not onBench then
                currObject.anim = nextPose
                m.TriggerAnim(currObject, currObject.seatIndex, nil, m.Transitions.SLIDE)

                return
            end

            m:EmitServerCb("resize", function(success, benchX)
                if not m.inUse then
                    return
                end

                if not success then
                    GAME.Notification(i18n('sitprops_no_room'))

                    return
                end

                currObject.animOffset = vec3(benchX, currObject.animOffset.y, currObject.animOffset.z)
                currObject.anim = nextPose
                m.TriggerAnim(currObject, currObject.seatIndex, nil, m.Transitions.SLIDE)
            end, getSeatWidth(nextPose == m.AnimTypes.BENCH_LAY))
        end

        GAME.RegisterControl('sit_posture_prev', i18n("sitprops_control_bed_prev"), 'up'):on('pressed', function()
            switchPose(-1)
        end)

        GAME.RegisterControl('sit_posture_next', i18n("sitprops_control_bed_next"), 'down'):on('pressed', function()
            switchPose(1)
        end)

        local function hasSeatPositions()
            if not m.inUse or m.inTransition or not currObject.cfgIdx or currObject.stand or m.IsMovable(currObject) or (currObject.anim or m.animSelected) == m.AnimTypes.BENCH_LAY then
                return false
            end

            local location <const> = cfgLocations[currObject.cfgIdx]

            return isOnBench() or (not location.bench and type(location.animOffset) == 'table' and #location.animOffset > 1)
        end

        local scootReach <const> = m.GetScootReach()
        local waitingStep = nil

        local function moveSeat(step)
            local location <const> = cfgLocations[currObject.cfgIdx]
            local offset <const> = currObject.animOffset or location.animOffset[currObject.seatIndex]
            local facing <const> = math.rad(currObject.direction or m.SeatValue(location.direction, currObject.seatIndex) or 180.0)
            local shift <const> = step * (location.bench and scootReach or getSeatWidth(false) + m.SeatGap)
            local coords <const> = GetOffsetFromEntityInWorldCoords(currObject.id, offset.x + math.cos(facing) * shift, offset.y + math.sin(facing) * shift, offset.z)
            local request <const> = getSeatRequest(currObject.id, currObject.cfgIdx, coords, m.AnimTypes.SIT)

            request.exact = location.bench

            m.movesAsked = m.movesAsked + 1

            m:EmitServerCb("enter", function(success, benchX, seatIndex)
                local seated <const> = m.inUse

                if not seated and success then
                    m:EmitServer("leave")
                end

                if seated and not success then
                    GAME.Notification(i18n('sitprops_no_room'))
                end

                local isQueued = false

                if seated and success and not (seatIndex == currObject.seatIndex and (not benchX or vec3(benchX, 0.0, 0.0).x == currObject.animOffset.x)) then
                    isQueued = startSeated(benchX, seatIndex, m.Transitions.SCOOT)
                end

                if not isQueued then
                    m.EndMove()
                end
            end, getSeatKey(currObject.id), request)
        end

        function m.EndMove()
            m.movesAsked = m.movesAsked - 1

            local waiting <const> = waitingStep

            waitingStep = nil

            if waiting and m.inUse then
                moveSeat(waiting)
            end
        end

        local function pressMove(step)
            if m.held or m.posing then
                return
            end

            if m.movesAsked > 1 then
                waitingStep = step

                return
            end

            if m.movesAsked > 0 or hasSeatPositions() then
                moveSeat(step)
            end
        end

        GAME.RegisterControl('sit_move_left', i18n("sitprops_control_move_left"), 'left'):on('pressed', function()
            pressMove(-1)
        end)

        GAME.RegisterControl('sit_move_right', i18n("sitprops_control_move_right"), 'right'):on('pressed', function()
            pressMove(1)
        end)

        local SIT_SIGHT_FLAGS <const> = 17
        local SIT_SIGHT_HEIGHT <const> = 0.4

        local function isSeatReachable(ped, object, seat, coords)
            local handle <const> = StartExpensiveSynchronousShapeTestLosProbe(coords.x, coords.y, coords.z + SIT_SIGHT_HEIGHT, seat.x, seat.y, seat.z, SIT_SIGHT_FLAGS, ped, 4)
            local _, hit, _, _, entityHit = GetShapeTestResult(handle)

            return not hit or entityHit == object
        end

        local function getNearestSeatOffset(location, model, playerOffset)
            local seatOffset <const> = location.animOffset

            if location.bench then
                local modelMin <const>, modelMax <const> = GetModelDimensions(model)
                local range <const> = location.benchRange or vec2(modelMin.x, modelMax.x)

                return vec3(math.min(math.max(playerOffset.x, range.x), range.y), seatOffset.y, seatOffset.z)
            end

            if type(seatOffset) ~= 'table' then
                return seatOffset
            end

            local nearest, nearestDistance = seatOffset[1], math.huge

            for i = 1, #seatOffset do
                local distance <const> = #(seatOffset[i] - playerOffset)

                if distance < nearestDistance then
                    nearest, nearestDistance = seatOffset[i], distance
                end
            end

            return nearest
        end

        local function newSeatCandidate(object, model, cfgIdx)
            local location <const> = cfgLocations[cfgIdx]
            local modelMin <const>, modelMax <const> = GetModelDimensions(model)
            local others <const> = getSeatedOthers(object)
            local bodyWidth <const> = CFG.Objects.SitAnimation.width
            local candidate = { object = object, cfgIdx = cfgIdx, bed = location.bed, top = modelMax.z, min = modelMin, max = modelMax }

            if location.bench then
                local range <const> = location.benchRange or vec2(modelMin.x, modelMax.x)
                local seatOffset <const> = location.animOffset
                local bodies = {}

                for i = 1, #others do
                    bodies[i] = { x = others[i].x, width = bodyWidth }
                end

                local width <const> = getSeatWidth(false)

                candidate.bench = {
                    range = range,
                    y = seatOffset.y,
                    z = seatOffset.z,
                    width = width,
                    bodies = bodies,
                    from = GetOffsetFromEntityInWorldCoords(object, range.x, seatOffset.y, seatOffset.z),
                    to = GetOffsetFromEntityInWorldCoords(object, range.y, seatOffset.y, seatOffset.z)
                }

                return candidate
            end

            local offsets <const> = type(location.animOffset) == 'table' and location.animOffset or { location.animOffset }

            candidate.seats = {}

            for i = 1, #offsets do
                local offset <const> = offsets[i]
                local isFree = true

                for j = 1, #others do
                    isFree = isFree and #(others[j].xy - offset.xy) > bodyWidth
                end

                candidate.seats[i] = { offset = offset, coords = GetOffsetFromEntityInWorldCoords(object, offset.x, offset.y, offset.z), free = isFree }
            end

            return candidate
        end

        local cachedSeatObjects = {}
        local cachedSeatObjectsLen = 0
        local SEAT_CACHE_BUFFER <const> = 1.5

        local function findNearSeats()
            local Player <const> = CPlayer()
            local coords <const> = Player.Coords
            local candidates = nil

            if SEED.ShouldRescanObjects('sitprops', coords, 0.75, 4000) then
                local objects <const> = SEED.GetStaticObjects(4000, coords)
                local cacheLen = 0

                for i = 1, #objects do
                    local object <const> = objects[i]
                    local model <const> = GetEntityModel(object)

                    if locationsObjectsModels[model] then
                        local cfgIdx <const> = getObjectIndexFromModel(model)
                        local playerOffset <const> = GetOffsetFromEntityGivenWorldCoords(object, coords.x, coords.y, coords.z)
                        local seatOffset <const> = getNearestSeatOffset(cfgLocations[cfgIdx], model, playerOffset)
                        local dist <const> = #(seatOffset - playerOffset)

                        if dist < SIT_REACH + SEAT_CACHE_BUFFER then
                            cacheLen = cacheLen + 1
                            cachedSeatObjects[cacheLen] = object

                            if dist < SIT_REACH then
                                local seat <const> = GetOffsetFromEntityInWorldCoords(object, seatOffset.x, seatOffset.y, seatOffset.z)

                                if isSeatReachable(Player.Ped, object, seat, coords) then
                                    if not candidates then candidates = {} end
                                    candidates[#candidates + 1] = newSeatCandidate(object, model, cfgIdx)
                                end
                            end
                        end
                    end
                end

                for i = cacheLen + 1, cachedSeatObjectsLen do
                    cachedSeatObjects[i] = nil
                end
                cachedSeatObjectsLen = cacheLen
            elseif cachedSeatObjectsLen > 0 then
                for i = 1, cachedSeatObjectsLen do
                    local object <const> = cachedSeatObjects[i]

                    if DoesEntityExist(object) then
                        local model <const> = GetEntityModel(object)

                        if locationsObjectsModels[model] then
                            local cfgIdx <const> = getObjectIndexFromModel(model)
                            local playerOffset <const> = GetOffsetFromEntityGivenWorldCoords(object, coords.x, coords.y, coords.z)
                            local seatOffset <const> = getNearestSeatOffset(cfgLocations[cfgIdx], model, playerOffset)

                            if #(seatOffset - playerOffset) < SIT_REACH then
                                local seat <const> = GetOffsetFromEntityInWorldCoords(object, seatOffset.x, seatOffset.y, seatOffset.z)

                                if isSeatReachable(Player.Ped, object, seat, coords) then
                                    if not candidates then candidates = {} end
                                    candidates[#candidates + 1] = newSeatCandidate(object, model, cfgIdx)
                                end
                            end
                        end
                    end
                end
            end

            return candidates
        end

        local function dot(a, b)
            return a.x * b.x + a.y * b.y + a.z * b.z
        end

        local function getSightAngle(camCoords, camDirection, point)
            local toPoint <const> = point - camCoords
            local length <const> = #toPoint

            if length < 0.001 then
                return 0.0
            end

            return math.acos(math.min(math.max(dot(camDirection, toPoint) / length, -1.0), 1.0))
        end

        local function getSegmentAim(from, to, camCoords, camDirection)
            local along <const> = to - from
            local gap <const> = from - camCoords
            local alongSquared <const> = dot(along, along)
            local facing <const> = dot(along, camDirection)
            local denominator <const> = alongSquared - facing * facing

            if denominator < 0.0001 then
                return 0.5
            end

            return math.min(math.max((facing * dot(camDirection, gap) - dot(along, gap)) / denominator, 0.0), 1.0)
        end

        local function getSegmentProjection(from, to, point)
            local along <const> = to - from
            local alongSquared <const> = dot(along, along)

            if alongSquared < 0.0001 then
                return 0.5
            end

            return math.min(math.max(dot(point - from, along) / alongSquared, 0.0), 1.0)
        end

        local function pickSeat(candidates, along, score)
            local picked, pickedScore = nil, math.huge

            local function consider(candidate, offset, isFree)
                local value <const> = score(GetOffsetFromEntityInWorldCoords(candidate.object, offset.x, offset.y, offset.z))

                if not picked or (isFree and not picked.free) or (isFree == picked.free and value < pickedScore) then
                    picked, pickedScore = { candidate = candidate, offset = offset, free = isFree }, value
                end
            end

            for i = 1, #candidates do
                local candidate <const> = candidates[i]
                local bench <const> = candidate.bench

                if bench then
                    local aimX <const> = bench.range.x + (bench.range.y - bench.range.x) * along(bench.from, bench.to)
                    local spotX <const> = m.PickBenchSpot({ x = aimX, width = bench.width, min = bench.range.x, max = bench.range.y }, bench.bodies)

                    consider(candidate, vec3(spotX or aimX, bench.y, bench.z), spotX ~= nil)
                else
                    for j = 1, #candidate.seats do
                        local seat <const> = candidate.seats[j]

                        consider(candidate, seat.offset, seat.free)
                    end
                end
            end

            return picked
        end

        local SEAT_AIM_LENGTH <const> = 15.0
        local SEAT_AIM_MARGIN <const> = 0.2
        local aimProbe, probedObject, probedDistance = nil, 0, math.huge

        local function probeSight(camCoords, camDirection)
            if aimProbe then
                local status <const>, hit <const>, endCoords <const>, _, entity <const> = GetShapeTestResult(aimProbe)
                if status == rageE.ShapeTestStatus.ResultsNotready then
                    return probedObject, probedDistance
                end

                local isHit <const> = status == rageE.ShapeTestStatus.ResultsReady and hit

                probedObject = isHit and entity or 0
                probedDistance = isHit and #(endCoords - camCoords) or math.huge
            end

            local to <const> = camCoords + camDirection * SEAT_AIM_LENGTH
            aimProbe = StartShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, to.x, to.y, to.z, SIT_SIGHT_FLAGS, CPlayer().Ped, 4)

            return probedObject, probedDistance
        end

        local AXES <const> = { 'x', 'y', 'z' }

        local function getBoundsEntry(candidate, camCoords, camDirection)
            local origin <const> = GetOffsetFromEntityGivenWorldCoords(candidate.object, camCoords.x, camCoords.y, camCoords.z)
            local ahead <const> = camCoords + camDirection
            local direction <const> = GetOffsetFromEntityGivenWorldCoords(candidate.object, ahead.x, ahead.y, ahead.z) - origin
            local entry, exit = 0.0, SEAT_AIM_LENGTH

            for _, axis in ipairs(AXES) do
                local from <const>, towards <const> = origin[axis], direction[axis]
                local low <const>, high <const> = candidate.min[axis] - SEAT_AIM_MARGIN, candidate.max[axis] + SEAT_AIM_MARGIN

                if math.abs(towards) < 0.000001 then
                    if from < low or from > high then
                        return nil
                    end
                else
                    local near, far = (low - from) / towards, (high - from) / towards

                    if near > far then
                        near, far = far, near
                    end

                    entry, exit = math.max(entry, near), math.min(exit, far)

                    if entry > exit then
                        return nil
                    end
                end
            end

            return entry
        end

        local function getAimedCandidate(candidates, camCoords, camDirection)
            local hitObject <const>, hitDistance <const> = probeSight(camCoords, camDirection)
            local aimed, aimedEntry = nil, math.huge

            for i = 1, #candidates do
                local candidate <const> = candidates[i]
                local entry <const> = getBoundsEntry(candidate, camCoords, camDirection)

                if entry and entry < aimedEntry and (candidate.object == hitObject or entry <= hitDistance + SEAT_AIM_MARGIN) then
                    aimed, aimedEntry = candidate, entry
                end
            end

            return aimed
        end

        local function getAimedSeat(candidates)
            local camCoords <const> = GetFinalRenderedCamCoord()
            local camDirection <const> = Utils.Math.RotationToDirection(GetFinalRenderedCamRot(2))
            local aimedCandidate <const> = getAimedCandidate(candidates, camCoords, camDirection)

            if aimedCandidate then
                local seat <const> = pickSeat({ aimedCandidate }, function(from, to)
                    return getSegmentAim(from, to, camCoords, camDirection)
                end, function(point)
                    return getSightAngle(camCoords, camDirection, point)
                end)

                if seat then
                    seat.aimed = true
                end

                return seat
            end

            local playerCoords <const> = CPlayer().Coords

            return pickSeat(candidates, function(from, to)
                return getSegmentProjection(from, to, playerCoords)
            end, function(point)
                return #(point - playerCoords)
            end)
        end

        local SEAT_ARROW_HEIGHT <const> = 0.35
        local SEAT_ARROW_SCALE <const> = 0.15
        local SEAT_ARROW_ALPHA <const> = 220

        local function drawSeatArrow(aimed)
            local candidate <const>, offset <const> = aimed.candidate, aimed.offset
            local coords <const> = GetOffsetFromEntityInWorldCoords(candidate.object, offset.x, offset.y, candidate.top)

            DrawMarker(rageE.MarkerType.ARROW, coords.x, coords.y, coords.z + SEAT_ARROW_HEIGHT, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, SEAT_ARROW_SCALE, SEAT_ARROW_SCALE, SEAT_ARROW_SCALE, 255, 255, 255, SEAT_ARROW_ALPHA, false, true, 2, false, nil, nil, false)
        end

        local SEAT_SWITCH_DELAY <const> = 100
        local pendingSeat, pendingSince = nil, 0

        local function isSameSeat(a, b)
            return a ~= nil and b ~= nil and a.candidate.object == b.candidate.object and #(a.offset - b.offset) < 0.01
        end

        local function debounceSeat(picked)
            local shown <const> = aimedSeat

            if not picked or not shown or isSameSeat(picked, shown) or not DoesEntityExist(shown.candidate.object) then
                pendingSeat = nil

                return picked
            end

            if not isSameSeat(picked, pendingSeat) then
                pendingSeat, pendingSince = picked, GetGameTimer()
            end

            if GetGameTimer() - pendingSince < SEAT_SWITCH_DELAY then
                return shown
            end

            pendingSeat = nil

            return picked
        end

        local SEAT_AIM_IDLE_DELAY <const> = 100

        m:Thread(function()
            while true do
                if nearSeats and canSit() and not IsNuiFocused() then
                    aimedSeat = debounceSeat(getAimedSeat(nearSeats))

                    if aimedSeat and DoesEntityExist(aimedSeat.candidate.object) then
                        local offset <const> = aimedSeat.offset

                        if aimedSeat.free then
                            drawSeatArrow(aimedSeat)
                        end

                        if aimedSeat.aimed then
                            SEED.ShowAimCursorThisFrame(#(CPlayer().Coords - GetOffsetFromEntityInWorldCoords(aimedSeat.candidate.object, offset.x, offset.y, offset.z)))
                        end
                    end

                    Wait(0)
                else
                    aimedSeat, pendingSeat = nil, nil
                    aimProbe, probedObject, probedDistance = nil, 0, math.huge

                    Wait(SEAT_AIM_IDLE_DELAY)
                end
            end
        end)

        m:Thread(function()
            while true do
                local Player <const> = CPlayer()
                local label = nil

                if m.inUse then
                    nearSeats = nil
                    label = not m.held and not m.inTransition and i18n("sitprops_stand_up") or nil
                elseif canSit() and Player.OnFoot and not Player.Dead and not IsNuiFocused() then
                    nearSeats = findNearSeats()

                    if nearSeats then
                        local candidate <const> = aimedSeat and aimedSeat.candidate or nearSeats[1]

                        label = i18n(candidate.bed and "sitprops_lie_down" or "sit")
                    end
                else
                    nearSeats = nil
                end

                local hasPoses <const> = isOnBed() or isOnBench()
                local hasPositions <const> = hasSeatPositions()
                local hintState <const> = label and ('%s:%s:%s'):format(label, hasPoses, hasPositions)

                if m.movesAsked == 0 and hintState ~= shownLabel then
                    shownLabel = hintState

                    if label then
                        local hints <const> = { { label, 'context_secondary' } }

                        if hasPositions then
                            hints[#hints + 1] = { i18n("sitprops_change_pose"), { 'sit_move_left', 'sit_move_right' } }
                        end

                        if hasPoses then
                            hints[#hints + 1] = { i18n("sitprops_change_posture"), { 'sit_posture_prev', 'sit_posture_next' } }
                        end

                        sitHints:Set(hints):Show()
                    else
                        sitHints:Hide()
                    end
                end

                Wait(SIT_SCAN_DELAY)
            end
        end)
    elseif IS_RDR3 then
        m:Thread(function()
            while true do
                Wait(500)

                local inUse = m.inUse

                if not inUse and canSleep then
                    local playerCoords = CPlayer().Coords
                    local object, objectDistance = GAME.GetClosestObject(playerCoords, locationsObjectsModels)

                    if object ~= 0 and objectDistance ~= -1 and objectDistance < 2.0 then
                        if not currObject or currObject.id ~= object and DoesEntityExist(object) then
                            currObject.id = object
                            currObject.netId = NetworkGetEntityIsNetworked(object) and NetworkGetNetworkIdFromEntity(object) or 0
                            currObject.cfgIdx = getObjectIndexFromModel(GetEntityModel(object))
                        end
                    end
                end
            end
        end)
    end

    local function standUp(keepSeat)
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

        local Player = CPlayer()
        if GetEntityAttachedTo(Player.Ped) ~= 0 then
            DetachEntity(Player.Ped, true, true)
        end

        FreezeEntityPosition(Player.Ped, false)
        ClearPedTasksImmediately(Player.Ped)

        local playerLastCoords = m.PlayerLastCoords
        if currObject.id and m.IsMovable(currObject) or #(playerLastCoords - Player.Coords) < 10.0 then
            SetEntityCoordsNoOffset(Player.Ped, playerLastCoords.x, playerLastCoords.y, playerLastCoords.z, false, false, false)
        end

        m.inUse = false
        m.held = false

        if not keepSeat then
            m:EmitServer("leave")
        end

        shareSeatBlock(nil)
        table.wipe(currObject)
    end

    m.StandUp = standUp

    m:Thread(function()
        local sitPrompt, standUpPrompt = nil, nil

        while true do
            local inUse = m.inUse
            canSleep = true

            if currObject.id then
                if inUse then
                    canSleep = false

                    DisableCamCollisionForEntity(currObject.id)
                    SetEntityNoCollisionEntity(CPlayer().Ped, currObject.id, true)

                    if IS_GTA5 then
                        m.standUpDisabledNextFrame = false

                        if m.held and (not items.IsPlayerCuffed() or CPlayer().Dead or isPropLost(currObject)) then
                            standUp()
                        elseif not isSeatPoseKept(CPlayer().Ped) then
                            m.TriggerAnim(currObject, currObject.seatIndex)
                        end
                    elseif IS_RDR3 then
                        if not standUpPrompt then
                            if sitPrompt then
                                sitPrompt:Delete()
                                sitPrompt = nil
                            end

                            standUpPrompt = SEED.Classes.Prompt('hold', CFG.Text.Standup, `INPUT_ARREST`)
                            standUpPrompt:on('completed', function()
                                standUpPrompt:Delete()
                                standUpPrompt = nil
                                standUp()
                            end)
                        end
                    end
                else
                    if IS_RDR3 then
                        local objCoords = GetEntityCoords(currObject.id, false)
                        local distance = #(objCoords - CPlayer().Coords)

                        if distance < 1.8 then
                            canSleep = false

                            if not sitPrompt then
                                sitPrompt = SEED.Classes.Prompt('hold', CFG.Text.SitOnChair, `INPUT_ARREST`)

                                sitPrompt:on('completed', function()
                                    if not currObject or CPlayer().KnockedOut then return end
                                    TriggerEvent(m:EventFormatter("sit"))
                                end)
                            end
                        else
                            table.wipe(currObject)
                        end
                    end
                end
            else
                if sitPrompt then
                    sitPrompt:Delete()
                    sitPrompt = nil
                end
            end

            if canSleep then
                Wait(250)
            end

            Wait(0)
        end
    end)
end)
