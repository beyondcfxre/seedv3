--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')
local CFG = m:CFG()

function m.SearchCharacterInventory(playerServerId, searchingAs)
    m:EmitServer('searchCharacterInventory', playerServerId, searchingAs)
end

if IS_RDR3 then
    GAME.RegisterControlHandler(0, `INPUT_DOCUMENT_PAGE_NEXT`, false, function()
        local _Player = CPlayer()
        if _Player.Dead or _Player.InVehicle then return end

        local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
        if not isShiftPressed then return end

        local closestPlayer, closestDistance = GAME.GetClosestPlayer()
        if closestDistance == -1 or closestDistance > 2.0 then
            GAME.Notification(i18n('inventory_no_player_nearby', RAGE_Color('Red'), RAGE_DefaultColor()))
            return
        end

        local playerServerId = GetPlayerServerId(closestPlayer)

        if not Player(playerServerId).state.hasHandsUp then
            GAME.Notification(i18n('target_needs_hands_up'))
            return
        end

        m.SearchCharacterInventory(playerServerId, m.SEARCHING_PLAYER_AS.CIVILIAN)
    end)
end

local SEARCH_APPROACH_MAX_DURATION <const> = 6000
local SEARCH_APPROACH_ATTEMPTS <const> = 3
local SEARCH_TARGET_STOP_MAX_DURATION <const> = 500
local SEARCH_TARGET_STOPPED_SPEED <const> = 0.2
local SEARCH_APPROACH_REACHED <const> = 0.06
local SEARCH_APPROACH_STOPPED_SPEED <const> = 0.3
local SEARCH_APPROACH_SETTLED_DISTANCE <const> = 0.35
local SEARCH_APPROACH_SETTLED_DURATION <const> = 250
local SEARCH_APPROACH_SETTLED_MIN_WALK <const> = 700
local SEARCH_WALK_END_SPEED <const> = 1.0
local SEARCH_WALK_END_DISTANCE <const> = 1.0
local SEARCH_WALK_SLOWEST_SPEED <const> = 0.9
local SEARCH_WALK_MARGIN <const> = 1500
local SEARCH_WALK_NEXT_WAYPOINT_DISTANCE <const> = 0.4
local SEARCH_WALK_LAST_TURN_DISTANCE <const> = 0.2
local SEARCH_WALK_CHECK_INTERVAL <const> = 200
local SEARCH_WALK_CHECK_MIN_DISTANCE <const> = 0.3
local SEARCH_WALK_STUCK_MOVE <const> = 0.05
local SEARCH_WALK_STUCK_DURATION <const> = 1000
local SEARCH_GRIP_DISTANCE <const> = 0.72
local SEARCH_GRIP_SIDEWAYS_EXTRA <const> = 0.2
local SEARCH_GRIP_TURN_DURATION <const> = 700
local SEARCH_GRIP_FACING_GAP <const> = 10.0
local SEARCH_GRIP_MAX_DURATION <const> = 2500
local SEARCH_PULL_MIN_DURATION <const> = 650
local SEARCH_PULL_WALK_BASE_DURATION <const> = 1800
local SEARCH_PULL_SLOWEST_SPEED <const> = 0.9
local SEARCH_PULL_WAIT_MARGIN <const> = 900
local SEARCH_PULL_REACHED <const> = 0.13
local SEARCH_PULL_FACING_GAP <const> = 3.0
local SEARCH_PULL_STOPPED_SPEED <const> = 0.2
local SEARCH_PULL_ACCEPTED_DISTANCE <const> = 0.3
local SEARCH_PULL_ACCEPTED_FACING_GAP <const> = 25.0
local SEARCH_OPEN_DELAY <const> = 300
local SEARCH_LOCKED_CONTROLS <const> = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 44, 140, 141, 142, 143 }
local SEARCH_EXIT_MAX_DURATION <const> = 6000
local SEARCH_EXIT_BLEND_IN <const> = 3.3
local SEARCH_EXIT_END_PHASE <const> = 0.985
local SEARCH_EXIT_START_DELAY <const> = 500
local SEARCH_FACING <const> = { FRONT = 1, AWAY = 2, TURNED = 3, BACK = 4 }

local function disableSearchLockedControls()
    for _, control in ipairs(SEARCH_LOCKED_CONTROLS) do
        DisableControlAction(0, control, true)
    end
end

local function getFriskAnim(searchingAs)
    local friskAnim = searchingAs == m.SEARCHING_PLAYER_AS.POLICE and CFG.PoliceSearchAnim
        or searchingAs == m.SEARCHING_PLAYER_AS.ILLEGAL and CFG.CrewSearchAnim
        or nil

    return friskAnim and DoesAnimDictExist(friskAnim.dict) and friskAnim or nil
end

local function getSearchLoopFacing(friskAnim, phase)
    local exit = friskAnim.exit

    if not exit or phase < exit.awayFrom or phase >= exit.backTo then
        return SEARCH_FACING.FRONT
    elseif phase < exit.awayTo then
        return SEARCH_FACING.AWAY
    elseif phase < exit.backFrom then
        return SEARCH_FACING.TURNED
    end

    return SEARCH_FACING.BACK
end

local function getSearchSpot(targetCoords, targetHeading, friskAnim)
    local radians = math.rad(targetHeading)
    local distance = friskAnim.isFaceToFace and friskAnim.distance or -friskAnim.distance
    local spot = targetCoords + vector3(-math.sin(radians) * distance, math.cos(radians) * distance, 0.0)
    local heading = targetHeading + (friskAnim.isFaceToFace and 180.0 or 0.0)

    return spot, heading % 360.0
end

local function placeForSearch(playerPed, targetPlayerPed, friskAnim, placement)
    local spot, heading = getSearchSpot(placement.targetCoords or GetEntityCoords(targetPlayerPed), placement.targetHeading or GetEntityHeading(targetPlayerPed), friskAnim)

    FreezeEntityPosition(playerPed, true)
    SetEntityCoordsNoOffset(playerPed, spot.x, spot.y, spot.z, placement.keepsTasks == true, false, true)
    SetEntityHeading(playerPed, heading)
end

local function getHeadingGap(a, b)
    local gap = math.abs(a - b) % 360.0

    return gap > 180.0 and 360.0 - gap or gap
end

local function getPullWalkDuration(distance)
    return SEARCH_PULL_WALK_BASE_DURATION + math.ceil(distance / SEARCH_PULL_SLOWEST_SPEED * 1000.0)
end

local stopCurrentSearchAnim = nil
local currentSearch = nil

local function isSearchInterrupted(targetServerId)
    return currentSearch ~= nil and currentSearch.targetServerId == targetServerId and currentSearch.isInterrupted
end

local function disableSearchCollision(ped, otherPlayerServerId)
    local otherPlayer = GetPlayerFromServerId(otherPlayerServerId)

    if otherPlayer ~= -1 then
        local otherPed = GetPlayerPed(otherPlayer)
        SetEntityNoCollisionEntity(ped, otherPed, true)
        SetEntityNoCollisionEntity(otherPed, ped, true)
    end
end

local SEARCH_ROUTE_CLEARANCE <const> = 0.8
local SEARCH_ROUTE_RINGS <const> = { 0.95, 1.4 }
local SEARCH_ROUTE_RING_STEP <const> = math.rad(45.0)
local SEARCH_ROUTE_ENTRY_SLICE_COS <const> = math.cos(math.rad(25.0))
local SEARCH_ROUTE_SAMPLE_STEP <const> = 0.05
local SEARCH_ROUTE_LEAVING_RATE <const> = 0.2

local SEARCH_WAY_TEST_FLAGS <const> = 1 | 2 | 16 | 64
local SEARCH_WAY_TEST_OPTIONS <const> = 4
local SEARCH_WAY_TEST_RADIUS <const> = 0.25
local SEARCH_WAY_TEST_HEIGHTS <const> = { 0.55, 1.05 }
local SEARCH_WAY_TEST_MAX_FRAMES <const> = 30
local SEARCH_WAY_GROUND_LOOK_FROM <const> = 1.4
local SEARCH_WAY_GROUND_STEP <const> = 0.4
local SEARCH_WAY_GROUND_MAX_RISE <const> = 0.45
local SEARCH_WAY_DEFAULT_PED_HEIGHT <const> = 1.0
local SEARCH_WAY_PED_RADIUS <const> = 0.55
local SEARCH_WAY_PED_MAX_HEIGHT_GAP <const> = 1.6

local function isClearOfTarget(from, to, center, axis, getClearance)
    local way = to.xy - from.xy
    local length = #way
    local steps = math.max(1, math.ceil(length / SEARCH_ROUTE_SAMPLE_STEP))

    for step = 0, steps do
        local offset = from.xy + way * (step / steps) - center.xy
        local distance = #offset

        if distance < getClearance(length * step / steps) then
            local isInEntrySlice = distance > 0.0 and (offset.x * axis.x + offset.y * axis.y) / distance >= SEARCH_ROUTE_ENTRY_SLICE_COS

            if not isInEntrySlice then
                return false
            end
        end
    end

    return true
end

local function pullRouteTight(from, center, axis, points)
    local startDistance = #(from.xy - center.xy)
    local route, length = {}, 0.0
    local current, nextIndex = from, 1

    local function getLeavingClearance(walked)
        return math.min(SEARCH_ROUTE_CLEARANCE, startDistance - 0.05 + walked * SEARCH_ROUTE_LEAVING_RATE)
    end

    local function getFullClearance()
        return SEARCH_ROUTE_CLEARANCE
    end

    local getClearance = getLeavingClearance

    while nextIndex <= #points do
        local reached = nil

        for index = #points, nextIndex, -1 do
            if isClearOfTarget(current, points[index], center, axis, getClearance) then
                reached = index
                break
            end
        end

        if not reached then
            return nil
        end

        route[#route + 1] = points[reached]
        length = length + #(points[reached].xy - current.xy)
        current, getClearance, nextIndex = points[reached], getFullClearance, reached + 1
    end

    return route, length
end

local function getCandidateRoutes(from, center, spot)
    local toSpot = spot.xy - center.xy
    local axis = toSpot / #toSpot
    local axisAngle = math.atan(axis.y, axis.x)
    local startOffset = from.xy - center.xy
    local startAngle = math.atan(startOffset.y, startOffset.x) - axisAngle
    local candidates = {}

    local function addCandidate(points)
        local route, length = pullRouteTight(from, center, axis, points)

        if route then
            candidates[#candidates + 1] = { route = route, length = length }
        end
    end

    addCandidate({ spot })

    for _, ring in ipairs(SEARCH_ROUTE_RINGS) do
        local entry = vector3(center.x + axis.x * ring, center.y + axis.y * ring, spot.z)

        addCandidate({ entry, spot })

        for _, side in ipairs({ 1.0, -1.0 }) do
            local span = (-side * startAngle) % (2.0 * math.pi)
            local points = {}

            for step = 1, math.floor(span / SEARCH_ROUTE_RING_STEP) do
                if span - step * SEARCH_ROUTE_RING_STEP >= SEARCH_ROUTE_RING_STEP / 2.0 then
                    local angle = axisAngle + startAngle + side * step * SEARCH_ROUTE_RING_STEP
                    points[#points + 1] = vector3(center.x + math.cos(angle) * ring, center.y + math.sin(angle) * ring, spot.z)
                end
            end

            points[#points + 1] = entry
            points[#points + 1] = spot
            addCandidate(points)
        end
    end

    table.sort(candidates, function(a, b)
        return a.length < b.length
    end)

    return candidates
end

function m.FindSearchRoute(from, center, spot, isWayFree)
    if not isWayFree(center, spot) then
        return nil
    end

    local tested = {}

    local function isHopFree(a, b)
        local key = ('%.2f:%.2f:%.2f:%.2f'):format(a.x, a.y, b.x, b.y)

        if tested[key] == nil then
            tested[key] = isWayFree(a, b)
        end

        return tested[key]
    end

    for _, candidate in ipairs(getCandidateRoutes(from, center, spot)) do
        local current, isFree = from, true

        for _, point in ipairs(candidate.route) do
            if not isHopFree(current, point) then
                isFree = false
                break
            end

            current = point
        end

        if isFree then
            return candidate.route, candidate.length
        end
    end

    return nil
end

local function isShapeTestHit(shapeTest)
    local status, hit = GetShapeTestResult(shapeTest)
    local frames = 0

    while status == 1 and frames < SEARCH_WAY_TEST_MAX_FRAMES do
        Wait(0)
        frames = frames + 1
        status, hit = GetShapeTestResult(shapeTest)
    end

    return status ~= 2 or hit == true or hit == 1
end

local function getGroundZ(x, y, fromZ)
    local isFound, z = GetGroundZFor_3dCoord(x, y, fromZ, false)

    return isFound and z or nil
end

local function isOtherPedInTheWay(from, way, playerPed, targetPed)
    local lengthSquared = way.x * way.x + way.y * way.y

    for _, ped in ipairs(GetGamePool('CPed')) do
        if ped ~= playerPed and ped ~= targetPed and IsEntityVisible(ped) and not IsPedInAnyVehicle(ped, false) and not IsPedDeadOrDying(ped, true) then
            local coords = GetEntityCoords(ped)
            local offset = coords.xy - from.xy
            local along = lengthSquared > 0.0 and math.max(0.0, math.min(1.0, (offset.x * way.x + offset.y * way.y) / lengthSquared)) or 0.0
            local closest = #(offset - way.xy * along)

            if closest < SEARCH_WAY_PED_RADIUS and closest < #offset - 0.01 and math.abs(coords.z - from.z) < SEARCH_WAY_PED_MAX_HEIGHT_GAP then
                return true
            end
        end
    end

    return false
end

function m.IsSearchWayFree(from, to, playerPed, targetPed)
    local way = to - from

    if isOtherPedInTheWay(from, way, playerPed, targetPed) then
        return false
    end

    local startGroundZ = getGroundZ(from.x, from.y, from.z + SEARCH_WAY_GROUND_LOOK_FROM - SEARCH_WAY_DEFAULT_PED_HEIGHT) or from.z - SEARCH_WAY_DEFAULT_PED_HEIGHT
    local endGroundZ = startGroundZ
    local steps = math.max(1, math.ceil(#way.xy / SEARCH_WAY_GROUND_STEP))

    for step = 1, steps do
        local point = from + way * (step / steps)
        local groundZ = getGroundZ(point.x, point.y, endGroundZ + SEARCH_WAY_GROUND_LOOK_FROM)

        if groundZ then
            if math.abs(groundZ - endGroundZ) > SEARCH_WAY_GROUND_MAX_RISE then
                return false
            end

            endGroundZ = groundZ
        end
    end

    local shapeTests = {}

    for index, height in ipairs(SEARCH_WAY_TEST_HEIGHTS) do
        shapeTests[index] = StartShapeTestCapsule(from.x, from.y, startGroundZ + height, to.x, to.y, endGroundZ + height, SEARCH_WAY_TEST_RADIUS, SEARCH_WAY_TEST_FLAGS, playerPed, SEARCH_WAY_TEST_OPTIONS)
    end

    local isFree = true

    for _, shapeTest in ipairs(shapeTests) do
        if isShapeTestHit(shapeTest) then
            isFree = false
        end
    end

    return isFree
end

local SEARCH_WALL_MAX_DISTANCE <const> = 1.5
local SEARCH_WALL_TEST_FLAGS <const> = 1
local SEARCH_WALL_SCAN_RAYS <const> = 16
local SEARCH_WALL_SCAN_RANGE <const> = 1.7
local SEARCH_WALL_SCAN_HEIGHT <const> = 1.25
local SEARCH_WALL_MAX_PLANES <const> = 3
local SEARCH_WALL_MAX_NORMAL_Z <const> = 0.2
local SEARCH_WALL_SAME_NORMAL_DOT <const> = 0.97
local SEARCH_WALL_SAME_PLANE_GAP <const> = 0.1
local SEARCH_WALL_SLIDES <const> = { 0.0, 0.3, -0.3, 0.6, -0.6 }
local SEARCH_WALL_CHECK_SIDES <const> = { -0.42, 0.0, 0.42 }
local SEARCH_WALL_CHECK_HEIGHTS <const> = { 0.9, 1.35, 1.65, 1.9 }
local SEARCH_WALL_CHECK_BEYOND <const> = 0.3
local SEARCH_WALL_FLATNESS <const> = 0.05
local SEARCH_WALL_KEEP_BEHIND <const> = 0.35
local SEARCH_WALL_KEEP_ASIDE <const> = 0.8
local SEARCH_WALL_WALK_CLEARANCE <const> = 0.55

local function probeWall(from, to)
    local _, hit, coords, normal = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, SEARCH_WALL_TEST_FLAGS, 0, SEARCH_WAY_TEST_OPTIONS))

    if hit == true or hit == 1 then
        return coords, normal
    end

    return nil, nil
end

local function getWallPlanesAround(center, rayZ)
    local from = vector3(center.x, center.y, rayZ)
    local planes = {}

    for step = 0, SEARCH_WALL_SCAN_RAYS - 1 do
        local angle = step / SEARCH_WALL_SCAN_RAYS * 2.0 * math.pi
        local hit, normal = probeWall(from, from + vector3(math.cos(angle), math.sin(angle), 0.0) * SEARCH_WALL_SCAN_RANGE)

        if hit and math.abs(normal.z) <= SEARCH_WALL_MAX_NORMAL_Z then
            local facing = normal.xy / #normal.xy
            local distance = (center.x - hit.x) * facing.x + (center.y - hit.y) * facing.y
            local isKnown = distance <= 0.0 or distance > SEARCH_WALL_MAX_DISTANCE

            for _, plane in ipairs(planes) do
                if plane.normal.x * facing.x + plane.normal.y * facing.y >= SEARCH_WALL_SAME_NORMAL_DOT and math.abs(plane.distance - distance) <= SEARCH_WALL_SAME_PLANE_GAP then
                    isKnown = true
                end
            end

            if not isKnown then
                planes[#planes + 1] = { normal = facing, distance = distance }
            end
        end
    end

    table.sort(planes, function(a, b)
        return a.distance < b.distance
    end)

    return planes
end

local function getGapToWall(x, y, z, normal, wallDistance)
    local from = vector3(x, y, z)
    local hit, hitNormal = probeWall(from, from - vector3(normal.x, normal.y, 0.0) * (wallDistance + SEARCH_WALL_CHECK_BEYOND))

    if not hit or math.abs(hitNormal.z) > SEARCH_WALL_MAX_NORMAL_Z then
        return nil
    end

    local facing = hitNormal.xy / #hitNormal.xy

    if facing.x * normal.x + facing.y * normal.y < SEARCH_WALL_SAME_NORMAL_DOT then
        return nil
    end

    return #(hit.xy - from.xy)
end

local function getWallSpot(center, centerGroundZ, plane, slide, wallAnim, isWayFree)
    local normal = plane.normal
    local side = vector2(-normal.y, normal.x)
    local x = center.x + normal.x * (wallAnim.wallDistance - plane.distance) + side.x * slide
    local y = center.y + normal.y * (wallAnim.wallDistance - plane.distance) + side.y * slide
    local groundZ = getGroundZ(x, y, centerGroundZ + SEARCH_WAY_GROUND_LOOK_FROM)

    if not groundZ or math.abs(groundZ - centerGroundZ) > SEARCH_WAY_GROUND_MAX_RISE then
        return nil
    end

    local gapAhead = wallAnim.wallDistance

    for _, across in ipairs(SEARCH_WALL_CHECK_SIDES) do
        for _, height in ipairs(SEARCH_WALL_CHECK_HEIGHTS) do
            local gap = getGapToWall(x + side.x * across, y + side.y * across, groundZ + height, normal, wallAnim.wallDistance)

            if not gap or math.abs(gap - wallAnim.wallDistance) > SEARCH_WALL_FLATNESS then
                return nil
            end

            if across == 0.0 then
                gapAhead = gap
            end
        end
    end

    x = x + normal.x * (wallAnim.wallDistance - gapAhead)
    y = y + normal.y * (wallAnim.wallDistance - gapAhead)

    local normal3 = vector3(normal.x, normal.y, 0.0)
    local side3 = vector3(side.x, side.y, 0.0)
    local spot = vector3(x, y, groundZ + (center.z - centerGroundZ))
    local searcherSpot = spot + normal3 * wallAnim.distance

    if not isWayFree(center, spot)
        or not isWayFree(spot, searcherSpot + normal3 * wallAnim.backRoom)
        or not isWayFree(searcherSpot - side3 * wallAnim.sideRoom, searcherSpot + side3 * wallAnim.sideRoom) then
        return nil
    end

    return { spot = spot, heading = GetHeadingFromVector_2d(-normal.x, -normal.y) % 360.0, normal = normal3, searcherSpot = searcherSpot }
end

function m.FindSearchWall(center, wallAnim, isWayFree)
    local centerGroundZ = getGroundZ(center.x, center.y, center.z + SEARCH_WAY_GROUND_LOOK_FROM - SEARCH_WAY_DEFAULT_PED_HEIGHT) or center.z - SEARCH_WAY_DEFAULT_PED_HEIGHT
    local planes = getWallPlanesAround(center, centerGroundZ + SEARCH_WALL_SCAN_HEIGHT)

    for index = 1, math.min(#planes, SEARCH_WALL_MAX_PLANES) do
        for _, slide in ipairs(SEARCH_WALL_SLIDES) do
            local wall = getWallSpot(center, centerGroundZ, planes[index], slide, wallAnim, isWayFree)

            if wall then
                return wall
            end
        end
    end

    return nil
end

local function walkSearchRoute(playerPed, targetServerId, route, heading, speed, endsAt, isWayFree)
    local index = 1
    local isSlowingDown = false
    local walkStartedAt = GetGameTimer()

    local function walkToWaypoint()
        local waypoint = route[index]
        local isLast = index == #route
        isSlowingDown = isLast and #(GetEntityCoords(playerPed).xy - waypoint.xy) <= SEARCH_WALK_END_DISTANCE

        if isLast then
            disableSearchCollision(playerPed, targetServerId)
        end

        TaskGoStraightToCoord(playerPed, waypoint.x, waypoint.y, waypoint.z, isSlowingDown and SEARCH_WALK_END_SPEED or speed, -1, heading, isLast and 0.05 or 0.0)
    end

    local function giveUp(isStuck)
        ClearPedTasks(playerPed)

        return false, isStuck
    end

    local now = GetGameTimer()
    local lastCoords, lastMovedAt = GetEntityCoords(playerPed), now
    local nextCheckAt, settledAt = now + SEARCH_WALK_CHECK_INTERVAL, nil

    walkToWaypoint()

    while true do
        now = GetGameTimer()

        if now >= endsAt or CPlayer().Dead or IsPedRagdoll(playerPed) or isSearchInterrupted(targetServerId) then
            return giveUp()
        end

        local coords = GetEntityCoords(playerPed)
        local waypoint = route[index]
        local distance = #(coords.xy - waypoint.xy)

        if index < #route then
            if distance <= (index + 1 == #route and SEARCH_WALK_LAST_TURN_DISTANCE or SEARCH_WALK_NEXT_WAYPOINT_DISTANCE) then
                index = index + 1
                waypoint = route[index]
                distance = #(coords.xy - waypoint.xy)
                walkToWaypoint()
            end
        else
            if not isSlowingDown and distance <= SEARCH_WALK_END_DISTANCE then
                walkToWaypoint()
            end

            local isStopped = GetEntitySpeed(playerPed) <= SEARCH_APPROACH_STOPPED_SPEED

            if isStopped and distance <= SEARCH_APPROACH_REACHED then
                return true
            end

            settledAt = isStopped and distance <= SEARCH_APPROACH_SETTLED_DISTANCE and now - walkStartedAt >= SEARCH_APPROACH_SETTLED_MIN_WALK and (settledAt or now) or nil

            if settledAt and now - settledAt >= SEARCH_APPROACH_SETTLED_DURATION then
                return true
            end
        end

        if now >= nextCheckAt then
            nextCheckAt = now + SEARCH_WALK_CHECK_INTERVAL

            if #(coords.xy - lastCoords.xy) >= SEARCH_WALK_STUCK_MOVE then
                lastCoords, lastMovedAt = coords, now
            elseif now - lastMovedAt >= SEARCH_WALK_STUCK_DURATION then
                return giveUp(true)
            end

            if distance > SEARCH_WALK_CHECK_MIN_DISTANCE and not isWayFree(coords, waypoint) then
                return giveUp()
            end
        end

        Wait(0)
    end
end

local function walkToSearchSpot(playerPed, targetServerId, center, spot, heading, speed, isWayFree)
    local endsAt = GetGameTimer() + SEARCH_APPROACH_MAX_DURATION

    for _ = 1, SEARCH_APPROACH_ATTEMPTS do
        local route, length = m.FindSearchRoute(GetEntityCoords(playerPed), center, spot, isWayFree)

        if not route or GetGameTimer() >= endsAt or isSearchInterrupted(targetServerId) then
            return false
        end

        local walkEndsAt = GetGameTimer() + SEARCH_WALK_MARGIN + math.ceil(length / SEARCH_WALK_SLOWEST_SPEED * 1000.0)

        local isThere, isStuck = walkSearchRoute(playerPed, targetServerId, route, heading, speed, math.min(walkEndsAt, endsAt), isWayFree)

        if isThere or isStuck then
            return isThere
        end
    end

    return false
end

local function getDirectionTo(from, to)
    local way = to.xy - from.xy
    local length = #way

    return length > 0.0 and way / length or vector2(0.0, 1.0)
end

local function isSearchedPlayerAt(targetPlayerPed, spot, heading, maxDistance, maxFacingGap)
    return #(GetEntityCoords(targetPlayerPed).xy - spot.xy) <= maxDistance and getHeadingGap(GetEntityHeading(targetPlayerPed), heading) <= maxFacingGap
end

local function waitForSearchedPlayer(playerPed, targetPlayerPed, targetServerId, spot, heading, walkDistance, minDuration)
    local startedAt = GetGameTimer()
    local maxDuration = getPullWalkDuration(walkDistance) + SEARCH_PULL_WAIT_MARGIN

    while GetGameTimer() - startedAt < maxDuration and not CPlayer().Dead and not isSearchInterrupted(targetServerId) do
        disableSearchCollision(playerPed, targetServerId)

        if GetGameTimer() - startedAt >= minDuration
            and GetEntitySpeed(targetPlayerPed) <= SEARCH_PULL_STOPPED_SPEED
            and isSearchedPlayerAt(targetPlayerPed, spot, heading, SEARCH_PULL_REACHED, SEARCH_PULL_FACING_GAP) then
            return true
        end

        Wait(0)
    end

    if isSearchInterrupted(targetServerId) then
        return false
    end

    return isSearchedPlayerAt(targetPlayerPed, spot, heading, SEARCH_PULL_ACCEPTED_DISTANCE, SEARCH_PULL_ACCEPTED_FACING_GAP)
end

local function getGripDistance(targetPlayerPed, heading)
    return SEARCH_GRIP_DISTANCE + SEARCH_GRIP_SIDEWAYS_EXTRA * math.abs(math.sin(math.rad(GetEntityHeading(targetPlayerPed) - heading)))
end

local function startGrabClip(playerPed)
    local grabAnim = CFG.SearchGrabAnim

    if not grabAnim or not DoesAnimDictExist(grabAnim.dict) then
        return function() end
    end

    local freeGrabDict = GAME.RequestAnimDict(grabAnim.dict)

    TaskPlayAnim(playerPed, grabAnim.dict, grabAnim.anim, 8.0, -4.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HOLD_LAST_FRAME, 0.0, false, false, false)

    return function()
        StopAnimTask(playerPed, grabAnim.dict, grabAnim.anim, 4.0)
        freeGrabDict()
    end
end

local function pullSearchedPlayer(playerPed, targetPlayerPed, targetServerId, friskAnim, isWayFree)
    local center = GetEntityCoords(targetPlayerPed)
    local coords = GetEntityCoords(playerPed)
    local direction = getDirectionTo(coords, center)
    local heading = GetHeadingFromVector_2d(direction.x, direction.y)
    local gripDistance = getGripDistance(targetPlayerPed, heading)

    if #(center.xy - coords.xy) > gripDistance then
        local gripSpot = vector3(center.x - direction.x * gripDistance, center.y - direction.y * gripDistance, center.z)

        if not isWayFree(coords, gripSpot) or not walkSearchRoute(playerPed, targetServerId, { gripSpot }, heading, SEARCH_WALK_END_SPEED, GetGameTimer() + SEARCH_GRIP_MAX_DURATION, isWayFree) then
            return nil
        end
    else
        local turnEndsAt = GetGameTimer() + SEARCH_GRIP_TURN_DURATION

        TaskAchieveHeading(playerPed, heading, SEARCH_GRIP_TURN_DURATION)

        while GetGameTimer() < turnEndsAt and getHeadingGap(GetEntityHeading(playerPed), heading) > SEARCH_GRIP_FACING_GAP do
            Wait(0)
        end
    end

    if CPlayer().Dead or IsPedRagdoll(playerPed) then
        return nil
    end

    coords = GetEntityCoords(playerPed)
    direction = getDirectionTo(coords, center)
    heading = GetHeadingFromVector_2d(direction.x, direction.y)

    local pullSpot = vector3(coords.x + direction.x * friskAnim.distance, coords.y + direction.y * friskAnim.distance, center.z)
    local pullHeading = (friskAnim.isFaceToFace and heading + 180.0 or heading) % 360.0

    if not isWayFree(center, pullSpot) then
        return nil
    end

    local stopGrabClip = friskAnim.grabsArm and startGrabClip(playerPed) or nil

    m:EmitServer('pullSearchedPlayer', pullSpot.x, pullSpot.y, pullSpot.z, pullHeading, false, stopGrabClip ~= nil)

    local isThere = waitForSearchedPlayer(playerPed, targetPlayerPed, targetServerId, pullSpot, pullHeading, #(pullSpot.xy - center.xy), stopGrabClip and SEARCH_PULL_MIN_DURATION or 0)

    if stopGrabClip then
        stopGrabClip()
    end

    return isThere and pullHeading or nil
end

local function isSearcherInTheWay(coords, center, wall)
    local offset = coords.xy - wall.spot.xy
    local along = offset.x * wall.normal.x + offset.y * wall.normal.y
    local across = offset.x * -wall.normal.y + offset.y * wall.normal.x

    if along < SEARCH_WALL_KEEP_BEHIND and math.abs(across) < SEARCH_WALL_KEEP_ASIDE then
        return true
    end

    local way = wall.spot.xy - center.xy
    local lengthSquared = way.x * way.x + way.y * way.y
    local fromCenter = coords.xy - center.xy
    local progress = lengthSquared > 0.0 and (fromCenter.x * way.x + fromCenter.y * way.y) / lengthSquared or 0.0

    return progress > 0.0 and #(fromCenter - way * math.min(progress, 1.0)) < SEARCH_WALL_WALK_CLEARANCE
end

local function bringSearchedToWall(playerPed, targetPlayerPed, targetServerId, friskAnim, isWayFree)
    local wallAnim = friskAnim.wall

    if not wallAnim or not DoesAnimDictExist(wallAnim.dict) then
        return nil
    end

    local center = GetEntityCoords(targetPlayerPed)
    local wall = m.FindSearchWall(center, wallAnim, isWayFree)

    if not wall then
        return nil
    end

    local coords = GetEntityCoords(playerPed)
    local mustGoRound = isSearcherInTheWay(coords, center, wall)
    local headingToTarget = wall.heading
    local asideSpot = center + wall.normal * getGripDistance(targetPlayerPed, headingToTarget)

    if (mustGoRound and not m.FindSearchRoute(coords, center, asideSpot, isWayFree)) or not m.FindSearchRoute(mustGoRound and asideSpot or coords, wall.spot, wall.searcherSpot, isWayFree) then
        return nil
    end

    m:EmitServer('setSearchedPose', true)

    if mustGoRound then
        if not walkToSearchSpot(playerPed, targetServerId, center, asideSpot, headingToTarget, wallAnim.approachSpeed, isWayFree) then
            return nil
        end
    else
        TaskTurnPedToFaceEntity(playerPed, targetPlayerPed, SEARCH_GRIP_TURN_DURATION)
    end

    m:EmitServer('pullSearchedPlayer', wall.spot.x, wall.spot.y, wall.spot.z, wall.heading, true, false)

    local isThere = waitForSearchedPlayer(playerPed, targetPlayerPed, targetServerId, wall.spot, wall.heading, #(wall.spot.xy - center.xy), 0)

    if not isThere or not walkToSearchSpot(playerPed, targetServerId, wall.spot, wall.searcherSpot, wall.heading, wallAnim.approachSpeed, isWayFree) then
        return nil
    end

    return wall
end

local function getIntoFriskPlace(playerPed, targetPlayerPed, targetServerId, friskAnim, isTargetPosing)
    local isGettingIntoPlace = true

    m:ThreadNow(function()
        while isGettingIntoPlace do
            disableSearchLockedControls()
            Wait(0)
        end
    end)

    local targetStopEndsAt = GetGameTimer() + SEARCH_TARGET_STOP_MAX_DURATION

    while GetGameTimer() < targetStopEndsAt and not CPlayer().Dead and GetEntitySpeed(targetPlayerPed) > SEARCH_TARGET_STOPPED_SPEED do
        Wait(0)
    end

    local function isWayFree(from, to)
        return m.IsSearchWayFree(from, to, playerPed, targetPlayerPed)
    end

    local placement = nil
    local wall = isTargetPosing and bringSearchedToWall(playerPed, targetPlayerPed, targetServerId, friskAnim, isWayFree) or nil

    if wall then
        placement = { anim = friskAnim.wall, targetCoords = wall.spot, targetHeading = wall.heading }
    elseif not isSearchInterrupted(targetServerId) then
        if isTargetPosing then
            m:EmitServer('setSearchedPose', false)
        end

        local center = GetEntityCoords(targetPlayerPed)
        local spot, heading = getSearchSpot(center, GetEntityHeading(targetPlayerPed), friskAnim)

        if walkToSearchSpot(playerPed, targetServerId, center, spot, heading, friskAnim.approachSpeed, isWayFree) then
            placement = { anim = friskAnim }
        elseif isTargetPosing and not isSearchInterrupted(targetServerId) then
            local pulledHeading = pullSearchedPlayer(playerPed, targetPlayerPed, targetServerId, friskAnim, isWayFree)

            if pulledHeading then
                placement = { anim = friskAnim, targetHeading = pulledHeading, keepsTasks = true }
            end
        end
    end

    isGettingIntoPlace = false

    return placement
end

m:OnNet('openCharacterInventory', function(targetServerId, inventoryId, searchingAs, isTargetPosing)
    local isAnimatedSearch <const> = searchingAs ~= m.SEARCHING_PLAYER_AS.ADMIN
    local friskAnim = isAnimatedSearch and getFriskAnim(searchingAs) or nil
    local basicAnim = isAnimatedSearch and not friskAnim and CFG.SearchAnim or nil
    local isPlayingSearchAnim = false
    local isTurningTargetBack = false
    local freeAnimDict = nil
    local search <const> = { targetServerId = targetServerId, isInterrupted = false }

    local function endFrisk(ped)
        StopAnimTask(ped, friskAnim.dict, friskAnim.searcherIntro, 2.0)
        StopAnimTask(ped, friskAnim.dict, friskAnim.searcherLoop, 2.0)

        if friskAnim.exit then
            StopAnimTask(ped, friskAnim.dict, friskAnim.exit.searcher, 2.0)
        end

        FreezeEntityPosition(ped, false)
        freeAnimDict()
    end

    local function turnTargetBack(ped)
        local exit <const> = friskAnim.exit
        local dict <const> = friskAnim.dict

        if not exit or search.isInterrupted or not IsEntityPlayingAnim(ped, dict, friskAnim.searcherLoop, 3) then
            return false
        end

        local targetPed = GetPlayerPed(GetPlayerFromServerId(targetServerId))

        if not IsEntityPlayingAnim(targetPed, dict, friskAnim.targetLoop, 3)
            or getSearchLoopFacing(friskAnim, GetEntityAnimCurrentTime(ped, dict, friskAnim.searcherLoop)) == SEARCH_FACING.FRONT then
            return false
        end

        isTurningTargetBack = true

        m:ThreadNow(function()
            local endsAt <const> = GetGameTimer() + SEARCH_EXIT_MAX_DURATION
            local askedAt, isSeen = nil, false

            while isTurningTargetBack and GetGameTimer() < endsAt do
                local player = CPlayer()
                local playerPed = player.Ped

                if player.Dead or IsPedRagdoll(playerPed) then
                    break
                end

                disableSearchCollision(playerPed, targetServerId)

                if askedAt then
                    if IsEntityPlayingAnim(playerPed, dict, exit.searcher, 3) then
                        isSeen = true

                        if GetEntityAnimCurrentTime(playerPed, dict, exit.searcher) >= exit.searcherEnd then
                            break
                        end
                    elseif isSeen or GetGameTimer() - askedAt > SEARCH_EXIT_START_DELAY then
                        break
                    end
                elseif not IsEntityPlayingAnim(playerPed, dict, friskAnim.searcherLoop, 3) then
                    break
                else
                    local facing = getSearchLoopFacing(friskAnim, GetEntityAnimCurrentTime(playerPed, dict, friskAnim.searcherLoop))

                    if facing == SEARCH_FACING.FRONT then
                        break
                    elseif facing == SEARCH_FACING.TURNED then
                        TaskPlayAnim(playerPed, dict, exit.searcher, SEARCH_EXIT_BLEND_IN, -2.0, -1, rageE.AF.HOLD_LAST_FRAME, 0.0, false, false, false)
                        askedAt = GetGameTimer()
                    end
                end

                Wait(0)
            end

            if isTurningTargetBack then
                isTurningTargetBack = false
                endFrisk(CPlayer().Ped)
            end
        end)

        return true
    end

    local function stopSearchAnim()
        if isTurningTargetBack then
            isTurningTargetBack = false
            endFrisk(CPlayer().Ped)

            return true
        end

        if not isPlayingSearchAnim then
            return false
        end

        isPlayingSearchAnim = false

        local ped = CPlayer().Ped

        if friskAnim then
            if not turnTargetBack(ped) then
                endFrisk(ped)
            end
        else
            StopAnimTask(ped, basicAnim.dict, basicAnim.anim, 2.0)
        end

        return true
    end

    local hooks = {
        ['removeTargetItem'] = function(data, cb)
            m:EmitServer('getTargetItem', targetServerId, data.itemUid, data.amount, data.fromInventoryId, data.toInventoryId, data.appendToLast, data.toSlot, data.fromSlot)
            cb()
        end,
        ['addTargetItem'] = function(data, cb)
            m:EmitServer('giveItem', targetServerId, data.itemUid, data.amount, data.fromSlot, data.fromInventoryId)
            cb()
        end,
        ['dropTargetItem'] = function(data, cb)
            m:EmitServer('dropTargetItem', targetServerId, data.itemUid, data.amount, data.fromSlot)
            cb()
        end,
        ['pickupToTarget'] = function(data, cb)
            m:EmitServer('putTargetLoot', targetServerId, data.lootId, data.toSlot)
            cb()
        end,
        ['closed'] = function()
            stopSearchAnim()
            m:EmitServer('stopCharacterInventorySearch')
        end
    }

    local isInventoryOpened = false

    if (friskAnim or basicAnim) and stopCurrentSearchAnim then
        stopCurrentSearchAnim()
    end

    stopCurrentSearchAnim = stopSearchAnim
    currentSearch = search

    local placement = nil

    if friskAnim then
        freeAnimDict = GAME.RequestAnimDict(friskAnim.dict)
        placement = getIntoFriskPlace(CPlayer().Ped, GetPlayerPed(GetPlayerFromServerId(targetServerId)), targetServerId, friskAnim, isTargetPosing)

        if search.isInterrupted then
            freeAnimDict()
            return
        end

        if not placement then
            freeAnimDict()
            friskAnim, basicAnim = nil, CFG.SearchAnim
        elseif placement.anim ~= friskAnim then
            freeAnimDict()
            friskAnim = placement.anim
            freeAnimDict = GAME.RequestAnimDict(friskAnim.dict)
        end
    end

    if friskAnim then
        local playerPed = CPlayer().Ped
        local targetPlayerPed = GetPlayerPed(GetPlayerFromServerId(targetServerId))

        placeForSearch(playerPed, targetPlayerPed, friskAnim, placement)
        TaskPlayAnim(playerPed, friskAnim.dict, friskAnim.searcherIntro, 8.0, -2.0, -1, rageE.AF.HOLD_LAST_FRAME, 0.0, false, false, false)
        isPlayingSearchAnim = true

        m:ThreadNow(function()
            local introEndsAt <const> = GetGameTimer() + friskAnim.introDuration
            local phase = 0.0

            while isPlayingSearchAnim do
                if isInventoryOpened and (not m.currentInventoryData or m.currentInventoryData.hooks ~= hooks) then
                    stopSearchAnim()
                    m:EmitServer('stopCharacterInventorySearch')
                    return
                end

                local player = CPlayer()
                local ped = player.Ped

                disableSearchCollision(ped, targetServerId)

                if GetGameTimer() >= introEndsAt then
                    if IsEntityPlayingAnim(ped, friskAnim.dict, friskAnim.searcherLoop, 3) then
                        phase = math.max(GetEntityAnimCurrentTime(ped, friskAnim.dict, friskAnim.searcherLoop), 0.0)
                    elseif not player.Dead and not IsPedRagdoll(ped) then
                        TaskPlayAnim(ped, friskAnim.dict, friskAnim.searcherLoop, 1000.0, -2.0, -1, rageE.AF.LOOPING, phase, false, false, false)
                    end
                end

                Wait(100)
            end
        end)

        Wait(SEARCH_OPEN_DELAY)
    elseif basicAnim then
        local freeBasicAnimDict = GAME.RequestAnimDict(basicAnim.dict)
        local playerPed = CPlayer().Ped
        local targetPlayerPed = GetPlayerPed(GetPlayerFromServerId(targetServerId))

        GAME.StartPedSequenceTask(playerPed, function(sequenceId)
            TaskTurnPedToFaceEntity(sequenceId, targetPlayerPed, 1500)
            TaskPlayAnim(sequenceId, basicAnim.dict, basicAnim.anim, 8.0, -8.0, -1, rageE.AF.SECONDARY | rageE.AF.UPPERBODY | rageE.AF.LOOPING)
            isPlayingSearchAnim = true
        end)

        freeBasicAnimDict()

        Wait(1500)
    end

    if search.isInterrupted then
        stopSearchAnim()
        return
    end

    search.inventoryId = inventoryId

    m.OpenInventory({
        target = {
            id = inventoryId,
            name = i18n('inventory_target_inventory')
        },
        hooks = hooks,
        reachesOwnContainers = true
    })

    if isPlayingSearchAnim and (not m.currentInventoryData or m.currentInventoryData.hooks ~= hooks) then
        stopSearchAnim()
        m:EmitServer('stopCharacterInventorySearch')
        return
    end

    isInventoryOpened = true

    if search.isInterrupted then
        m.CloseInventory(inventoryId)
    end
end)

m:OnNet('characterSearchInterrupted', function(targetServerId)
    local search = currentSearch

    if not search or search.targetServerId ~= targetServerId then
        return
    end

    search.isInterrupted = true

    if search.inventoryId then
        m.CloseInventory(search.inventoryId)
    end
end)

local SEARCHED_ENTER_SPEED <const> = 0.3
local SEARCHED_KEEP_SPEED <const> = 1.0
local SEARCHED_MAX_GAP <const> = 1.0
local SEARCHED_RETRY_DELAY <const> = 1000
local SEARCHED_MOVE_INPUT <const> = 0.1
local SEARCHED_LEAVE_MOVE_DURATION <const> = 300
local SEARCHED_LEAVE_CONTROLS <const> = { 22, 23 }
local SEARCHED_START_DELAY <const> = 500
local SEARCHED_PLACEMENT_MAX_DURATION <const> = 12000
local SEARCHED_SYNC_GAP <const> = 0.05
local SEARCHED_PULL_DELAY <const> = 200
local SEARCHED_PULL_TURN_ONLY_DISTANCE <const> = 0.12
local SEARCHED_PULL_REACHED <const> = 0.08
local SEARCHED_PULL_FACING_GAP <const> = 6.0
local SEARCHED_PULL_STOPPED_SPEED <const> = 0.3
local SEARCHED_POSE_CHOICE_MAX_DURATION <const> = 1500
local SEARCHED_WALL_CLIP_DELAY <const> = 200
local SEARCHED_WALL_SPOT_GAP <const> = 0.15
local HANDS_UP_DICT <const> = 'random@mugging3'
local HANDS_UP_ANIM <const> = 'handsup_standing_base'

local function isMoveInputOn()
    if math.abs(GetControlNormal(0, 30)) > SEARCHED_MOVE_INPUT or math.abs(GetControlNormal(0, 31)) > SEARCHED_MOVE_INPUT then
        return true
    end

    for _, control in ipairs(SEARCHED_LEAVE_CONTROLS) do
        if IsControlPressed(0, control) then
            return true
        end
    end

    return false
end

local currentSearchedBy = nil
local currentSearchPull = nil
local currentSearchWallChoice = nil

m:OnNet('characterSearchEnded', function()
    currentSearchedBy = nil
end)

m:OnNet('characterSearchPose', function(isAtWall)
    if currentSearchedBy then
        currentSearchWallChoice = isAtWall
    end
end)

m:OnNet('characterSearchPulled', function(x, y, z, heading, isAtWall, isGrabbed)
    currentSearchPull = currentSearchedBy and { spot = vector3(x, y, z), heading = heading, isAtWall = isAtWall, isGrabbed = isGrabbed } or nil
end)

local function followSearchPull(ped, pull, now)
    pull.startsAt = pull.startsAt or now + (pull.isGrabbed and SEARCHED_PULL_DELAY or 0)

    if now < pull.startsAt then
        return
    end

    local coords = GetEntityCoords(ped)
    local distance = #(coords.xy - pull.spot.xy)

    if not pull.endsAt then
        local walkDuration = getPullWalkDuration(distance)

        pull.endsAt = now + walkDuration
        pull.isTurningOnly = distance <= SEARCHED_PULL_TURN_ONLY_DISTANCE
        FreezeEntityPosition(ped, false)

        if pull.isTurningOnly then
            TaskAchieveHeading(ped, pull.heading, walkDuration)
        else
            TaskGoStraightToCoord(ped, pull.spot.x, pull.spot.y, pull.spot.z, 1.0, -1, pull.heading, 0.05)
        end

        return
    end

    local isInPlace = (pull.isTurningOnly or distance <= SEARCHED_PULL_REACHED)
        and getHeadingGap(GetEntityHeading(ped), pull.heading) <= SEARCHED_PULL_FACING_GAP
        and GetEntitySpeed(ped) <= SEARCHED_PULL_STOPPED_SPEED

    if isInPlace or now >= pull.endsAt then
        if not isInPlace then
            ClearPedTasks(ped)
        end

        if pull.isAtWall then
            pull.isAtSpot = distance <= SEARCH_PULL_ACCEPTED_DISTANCE

            if pull.isAtSpot then
                SetEntityCoordsNoOffset(ped, pull.spot.x, pull.spot.y, coords.z, true, false, true)
            end
        end

        if not pull.isAtWall or pull.isAtSpot then
            SetEntityHeading(ped, pull.heading)
        end

        FreezeEntityPosition(ped, true)
        pull.isOver, pull.overAt = true, now
    end
end

local localHasHandsUp = LocalPlayer.state.hasHandsUp == true

AddStateBagChangeHandler('hasHandsUp', nil, function(bagName, _, value)
    if GetPlayerFromStateBagName(bagName) == PlayerId() then
        localHasHandsUp = value == true
    end
end)

m:OnNet('characterSearchStarted', function(searcherServerId, searchingAs, endsWhenLeaving)
    local searchedAnim = CFG.SearchedAnim
    if not searchedAnim or not DoesAnimDictExist(searchedAnim.dict) then
        return
    end

    local friskAnim <const> = getFriskAnim(searchingAs)
    local wallAnim <const> = friskAnim and friskAnim.wall and DoesAnimDictExist(friskAnim.wall.dict) and friskAnim.wall or nil
    local basicAnim <const> = CFG.SearchAnim
    local token = {}
    currentSearchedBy = token
    currentSearchPull = nil
    currentSearchWallChoice = nil

    local freeAnimDict = GAME.RequestAnimDict(searchedAnim.dict)
    local freeFriskAnimDict = friskAnim and friskAnim.dict ~= searchedAnim.dict and GAME.RequestAnimDict(friskAnim.dict) or nil
    local freeWallAnimDict = wallAnim and GAME.RequestAnimDict(wallAnim.dict) or nil
    local activeAnim = friskAnim
    local wallSpot = nil
    local holdFlags <const> = rageE.AF.HOLD_LAST_FRAME | rageE.AF.ABORT_ON_PED_MOVEMENT
    local loopFlags <const> = rageE.AF.LOOPING | rageE.AF.ABORT_ON_PED_MOVEMENT
    local currentClip, isClipSeen, clipAskedAt, retryAt = nil, false, 0, 0
    local placementEndsAt = GetGameTimer() + SEARCHED_PLACEMENT_MAX_DURATION
    local poseChoiceEndsAt = GetGameTimer() + SEARCHED_POSE_CHOICE_MAX_DURATION
    local isPlacing = friskAnim ~= nil
    local moveStartedAt, hasLeft = nil, false

    m:ThreadNow(function()
        while isPlacing and currentSearchedBy == token do
            disableSearchLockedControls()
            Wait(0)
        end
    end)

    local function stopClip(ped)
        if not friskAnim then
            return
        end

        FreezeEntityPosition(ped, false)

        if currentClip then
            StopAnimTask(ped, activeAnim.dict, currentClip, 2.0)
            currentClip, isClipSeen = nil, false
        end
    end

    local function turnBack()
        local exit <const> = friskAnim and friskAnim.exit

        if not exit or activeAnim ~= friskAnim then
            return
        end

        local dict <const> = friskAnim.dict
        local endsAt <const> = GetGameTimer() + SEARCH_EXIT_MAX_DURATION

        while currentClip and currentSearchedBy == nil and GetGameTimer() < endsAt do
            local player = CPlayer()
            local ped = player.Ped

            if player.Dead or IsPedRagdoll(ped) or not localHasHandsUp or isMoveInputOn() then
                return
            end

            if IsEntityPlayingAnim(ped, dict, currentClip, 3) then
                isClipSeen = true
            elseif isClipSeen or GetGameTimer() - clipAskedAt > SEARCH_EXIT_START_DELAY then
                return
            end

            disableSearchCollision(ped, searcherServerId)

            local searcher = GetPlayerFromServerId(searcherServerId)
            local searcherPed = searcher ~= -1 and GetPlayerPed(searcher) or 0
            local searcherClip = searcherPed ~= 0 and (IsEntityPlayingAnim(searcherPed, dict, exit.searcher, 3) and exit.searcher
                or IsEntityPlayingAnim(searcherPed, dict, friskAnim.searcherLoop, 3) and friskAnim.searcherLoop) or nil
            local searcherPhase = searcherClip and math.max(GetEntityAnimCurrentTime(searcherPed, dict, searcherClip), 0.0) or nil
            local phase = isClipSeen and GetEntityAnimCurrentTime(ped, dict, currentClip) or 0.0
            local followsSearcher = false

            if currentClip == exit.target then
                if phase >= SEARCH_EXIT_END_PHASE then
                    return
                end

                followsSearcher = searcherClip == exit.searcher
            elseif currentClip == friskAnim.targetLoop then
                local facing = getSearchLoopFacing(friskAnim, phase)

                if isClipSeen and facing == SEARCH_FACING.FRONT then
                    return
                end

                if searcherClip == exit.searcher or (isClipSeen and facing == SEARCH_FACING.TURNED) then
                    TaskPlayAnim(ped, dict, exit.target, SEARCH_EXIT_BLEND_IN, -2.0, -1, holdFlags, searcherClip == exit.searcher and searcherPhase or 0.0, false, false, false)
                    currentClip, isClipSeen, clipAskedAt = exit.target, false, GetGameTimer()
                else
                    followsSearcher = searcherClip == friskAnim.searcherLoop
                end
            else
                return
            end

            if followsSearcher and isClipSeen then
                local gap = math.abs(phase - searcherPhase)

                if math.min(gap, 1.0 - gap) * GetAnimDuration(dict, currentClip) > SEARCHED_SYNC_GAP then
                    SetEntityAnimCurrentTime(ped, dict, currentClip, searcherPhase)
                end
            end

            Wait(0)
        end
    end

    local function isSearcherPlaying(searcherPed, anim)
        return anim and (IsEntityPlayingAnim(searcherPed, anim.dict, anim.searcherIntro, 3) or IsEntityPlayingAnim(searcherPed, anim.dict, anim.searcherLoop, 3))
    end

    local function setHandsOnHeadPose(ped, isShown)
        local isPlaying = IsEntityPlayingAnim(ped, searchedAnim.dict, searchedAnim.handsOnHead, 3)

        if isShown and not isPlaying then
            TaskPlayAnim(ped, searchedAnim.dict, searchedAnim.handsOnHead, 2.0, -2.0, -1, 49, 0.0, false, false, false)
        elseif not isShown and isPlaying then
            StopAnimTask(ped, searchedAnim.dict, searchedAnim.handsOnHead, 2.0)
        end
    end

    while currentSearchedBy == token do
        local player = CPlayer()
        local ped = player.Ped
        local now = GetGameTimer()
        local searcher = GetPlayerFromServerId(searcherServerId)

        if searcher == -1 then
            break
        end

        local searcherPed = GetPlayerPed(searcher)
        local handsUp = localHasHandsUp

        if friskAnim then
            disableSearchCollision(ped, searcherServerId)
        end

        if wallSpot and currentSearchWallChoice == false then
            stopClip(ped)
            wallSpot, activeAnim = nil, friskAnim
        end

        if isPlacing then
            isPlacing = now < placementEndsAt
                and not player.Dead
                and not IsPedRagdoll(ped)
                and not isSearcherPlaying(searcherPed, friskAnim)
                and not isSearcherPlaying(searcherPed, wallAnim)
                and not IsEntityPlayingAnim(searcherPed, basicAnim.dict, basicAnim.anim, 3)
        end

        if endsWhenLeaving and not hasLeft then
            local isMoving = not isPlacing and (isMoveInputOn() or IsPedJumping(ped) or IsPedInAnyVehicle(ped, true))
            moveStartedAt = isMoving and (moveStartedAt or now) or nil

            if not handsUp or player.Dead or (not isPlacing and IsPedRagdoll(ped)) or (moveStartedAt and now - moveStartedAt >= SEARCHED_LEAVE_MOVE_DURATION) then
                hasLeft = true
                m:EmitServer('leaveCharacterSearch')
            end
        end

        if currentClip then
            if IsEntityPlayingAnim(ped, activeAnim.dict, currentClip, 3) then
                isClipSeen = true
            elseif isClipSeen then
                currentClip, isClipSeen = nil, false
                retryAt = now + SEARCHED_RETRY_DELAY
            end
        end

        if math.abs(GetControlNormal(0, 30)) > SEARCHED_MOVE_INPUT or math.abs(GetControlNormal(0, 31)) > SEARCHED_MOVE_INPUT then
            retryAt = now + SEARCHED_RETRY_DELAY
        end

        local isClipPose = friskAnim
            and handsUp
            and now >= retryAt
            and not player.Dead
            and not IsPedRagdoll(ped)
            and GetEntitySpeed(ped) < (currentClip and SEARCHED_KEEP_SPEED or SEARCHED_ENTER_SPEED)
            and #(GetEntityCoords(ped) - GetEntityCoords(searcherPed)) < activeAnim.distance + SEARCHED_MAX_GAP
            and (not wallSpot or #(GetEntityCoords(ped).xy - wallSpot.xy) <= SEARCHED_WALL_SPOT_GAP)

        if isPlacing then
            local pull = currentSearchPull

            if pull and not pull.isOver then
                followSearchPull(ped, pull, now)
            elseif pull and pull.isAtWall and pull.isAtSpot and currentSearchWallChoice ~= false and wallAnim then
                FreezeEntityPosition(ped, true)
                wallSpot, activeAnim = pull.spot, wallAnim

                if not currentClip and now >= pull.overAt + SEARCHED_WALL_CLIP_DELAY then
                    setHandsOnHeadPose(ped, false)
                    StopAnimTask(ped, HANDS_UP_DICT, HANDS_UP_ANIM, 4.0)
                    TaskPlayAnim(ped, wallAnim.dict, wallAnim.targetEnter, 4.0, -2.0, -1, holdFlags, 0.0, false, false, false)
                    currentClip, isClipSeen, clipAskedAt = wallAnim.targetEnter, false, now
                end
            else
                FreezeEntityPosition(ped, not IsEntityInAir(ped))
            end

            if currentSearchWallChoice == false or (currentSearchWallChoice == nil and now >= poseChoiceEndsAt) or (pull and pull.isAtWall and pull.isOver and not pull.isAtSpot) then
                setHandsOnHeadPose(ped, handsUp)
            end
        elseif isClipPose then
            local wantedClip, phase, flags = activeAnim.targetIdle, nil, loopFlags

            local exit = activeAnim.exit

            if activeAnim.targetLoop and IsEntityPlayingAnim(searcherPed, activeAnim.dict, activeAnim.searcherLoop, 3) then
                wantedClip, phase = activeAnim.targetLoop, GetEntityAnimCurrentTime(searcherPed, activeAnim.dict, activeAnim.searcherLoop)
            elseif activeAnim.targetIntro and IsEntityPlayingAnim(searcherPed, activeAnim.dict, activeAnim.searcherIntro, 3) then
                wantedClip, phase, flags = activeAnim.targetIntro, GetEntityAnimCurrentTime(searcherPed, activeAnim.dict, activeAnim.searcherIntro), holdFlags
            elseif exit and IsEntityPlayingAnim(searcherPed, activeAnim.dict, exit.searcher, 3) then
                wantedClip, phase, flags = exit.target, GetEntityAnimCurrentTime(searcherPed, activeAnim.dict, exit.searcher), holdFlags
            elseif exit and currentClip and IsEntityPlayingAnim(ped, activeAnim.dict, currentClip, 3)
                and (currentClip == exit.target
                    or (currentClip == activeAnim.targetLoop and getSearchLoopFacing(activeAnim, GetEntityAnimCurrentTime(ped, activeAnim.dict, currentClip)) ~= SEARCH_FACING.FRONT)) then
                wantedClip, flags = currentClip, currentClip == exit.target and holdFlags or loopFlags
            end

            phase = phase and math.max(phase, 0.0)

            local isEnteringWall = currentClip ~= nil and currentClip == activeAnim.targetEnter

            if isEnteringWall and now - clipAskedAt < activeAnim.enterDuration then
                wantedClip = currentClip
            end

            if wantedClip ~= currentClip or (not isClipSeen and now - clipAskedAt > SEARCHED_START_DELAY) then
                setHandsOnHeadPose(ped, false)
                FreezeEntityPosition(ped, true)

                local blendIn = (isEnteringWall or (currentClip == activeAnim.targetIntro and wantedClip == activeAnim.targetLoop)) and 1000.0
                    or (exit and wantedClip == exit.target) and SEARCH_EXIT_BLEND_IN
                    or 4.0
                TaskPlayAnim(ped, activeAnim.dict, wantedClip, blendIn, -2.0, -1, flags, phase or 0.0, false, false, false)
                currentClip, isClipSeen, clipAskedAt = wantedClip, false, now
            elseif phase and isClipSeen then
                local gap = math.abs(GetEntityAnimCurrentTime(ped, activeAnim.dict, currentClip) - phase)

                if math.min(gap, 1.0 - gap) * GetAnimDuration(activeAnim.dict, currentClip) > SEARCHED_SYNC_GAP then
                    SetEntityAnimCurrentTime(ped, activeAnim.dict, currentClip, phase)
                end
            end
        else
            stopClip(ped)
            setHandsOnHeadPose(ped, handsUp and not player.Dead and not IsPedRagdoll(ped))
        end

        Wait(50)
    end

    isPlacing = false

    if currentSearchedBy == token then
        currentSearchedBy = nil
    end

    local ped = CPlayer().Ped

    if currentSearchPull and currentSearchPull.endsAt and not currentSearchPull.isOver then
        ClearPedTasks(ped)
    end

    currentSearchPull, currentSearchWallChoice = nil, nil
    turnBack()
    ped = CPlayer().Ped
    stopClip(ped)
    setHandsOnHeadPose(ped, false)
    freeAnimDict()

    if freeFriskAnimDict then
        freeFriskAnimDict()
    end

    if freeWallAnimDict then
        freeWallAnimDict()
    end

    if localHasHandsUp and currentSearchedBy == nil then
        local freeHandsUpDict = GAME.RequestAnimDict(HANDS_UP_DICT)
        TaskPlayAnim(ped, HANDS_UP_DICT, HANDS_UP_ANIM, 2.0, -2.0, -1, 49, 0.0, false, false, false)
        freeHandsUpDict()
    end
end)
