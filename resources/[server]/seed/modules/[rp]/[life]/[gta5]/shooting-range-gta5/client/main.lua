--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("shooting-range-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")

local ui = Modules.Get("ui")

local inventory = Modules.Get("inventory")

local weaponsMod = Modules.Get("weapons")

local jobsbuilder = Modules.Get("jobsbuilder")

local worldEditorMod = Modules.Get("world-editor")

local AMMO_RESERVE <const> = 200
local BLANKSHOT_READY_TIMEOUT_MS <const> = 1000

local BOARD_PLANE_MARGIN <const> = 0.03
local EDGE_ON_YAW <const> = 90.0
local RETURN_MS <const> = 500
local RANGE_CHECK_MS <const> = 1000
local WATCH_LEAVE_MARGIN <const> = 6.0
local HEAD_BONE <const> = 31086
local SIGHT_FLAGS <const> = 1 | 16
local SIGHT_TOLERANCE <const> = 0.3

local session = nil

local watchedRange = nil
local laneRigs = {}
local animatedRigs = {}
local isAnimating = false
local deployedLanes = {}
local shownTargets = {}

local function holsterInventoryWeapon()
    local activeWeapon = weaponsMod.activeWeapon

    if activeWeapon then
        weaponsMod.UnequipWeapon(activeWeapon.name, activeWeapon.uid)
        weaponsMod:EmitServer("unequipped", activeWeapon.name, activeWeapon.uid, `REASON_UNKNOWN`)
    end
end

local function spawnRig(spot, rest, carriageModel, boardModel)
    local headingRad = math.rad(spot.w)
    local right = vec3(math.cos(headingRad), math.sin(headingRad), 0.0)
    local restSide = (rest.x - spot.x) * right.x + (rest.y - spot.y) * right.y
    local position = spot.xyz + right * restSide

    local carriage = CreateObjectNoOffset(carriageModel, position.x, position.y, position.z, false, false, false)

    SetEntityHeading(carriage, spot.w)
    FreezeEntityPosition(carriage, true)
    SetEntityInvincible(carriage, true)

    local board = CreateObjectNoOffset(boardModel, position.x, position.y, position.z + CFG.TargetProps.pivotHeight, false, false, false)

    SetEntityHeading(board, spot.w + EDGE_ON_YAW)
    FreezeEntityPosition(board, true)
    SetEntityInvincible(board, true)
    SetEntityCollision(board, false, false)

    return {
        carriage = carriage,
        board = board,
        base = spot.xyz,
        heading = spot.w,
        right = right,
        yaw = EDGE_ON_YAW,
        restSide = restSide,
        side = restSide
    }
end

local function removeRig(rig)
    rig.removed = true
    animatedRigs[rig] = nil

    DeleteEntity(rig.board)
    DeleteEntity(rig.carriage)
end

local function animateRig(rig, now)
    local turn = rig.turn

    if turn then
        local progress = math.min((now - turn.startedAt) / CFG.TurnMs, 1.0)

        rig.yaw = turn.from + (turn.to - turn.from) * progress

        SetEntityHeading(rig.board, rig.heading + rig.yaw)

        if progress >= 1.0 then
            rig.turn = nil
        end
    end

    local slide = rig.slide
    local travel = rig.travel

    if slide or travel then
        if slide then
            local progress = math.min((now - slide.startedAt) / slide.durationMs, 1.0)

            rig.side = slide.from + (slide.to - slide.from) * progress * progress * (3.0 - 2.0 * progress)

            if progress >= 1.0 then
                rig.slide = nil
            end
        else
            local elapsed = (now - travel.startedAt) / 1000.0

            rig.side = travel.distance * math.sin(elapsed * travel.speed / travel.distance) * travel.direction
        end

        local position = rig.base + rig.right * rig.side

        SetEntityCoordsNoOffset(rig.carriage, position.x, position.y, position.z, false, false, false)
        SetEntityCoordsNoOffset(rig.board, position.x, position.y, position.z + CFG.TargetProps.pivotHeight, false, false, false)
    end

    return not rig.turn and not rig.travel and not rig.slide
end

local function animate(rig)
    animatedRigs[rig] = true

    if isAnimating then
        return
    end

    isAnimating = true

    m:Thread(function()
        while next(animatedRigs) do
            local now = GetGameTimer()

            for animated in pairs(animatedRigs) do
                if animateRig(animated, now) then
                    animatedRigs[animated] = nil
                end
            end

            Wait(0)
        end

        isAnimating = false
    end)
end

local function slideRig(rig, to, durationMs)
    rig.slide = { from = rig.side, to = to, startedAt = GetGameTimer(), durationMs = durationMs }

    animate(rig)
end

local function deployLane(laneIndex, difficultyIndex, durationMs)
    deployedLanes[laneIndex] = difficultyIndex

    for _, rig in ipairs(laneRigs[laneIndex] or {}) do
        slideRig(rig, 0.0, durationMs)
    end
end

local function stowLane(laneIndex)
    deployedLanes[laneIndex] = nil

    for _, rig in ipairs(laneRigs[laneIndex] or {}) do
        rig.travel = nil

        slideRig(rig, rig.restSide, CFG.DeployMs)
    end
end

local function getRig(laneIndex, slot)
    local rigs = laneRigs[laneIndex]

    return rigs and rigs[slot]
end

local function revealRig(rig, isCivilian, direction, difficulty, lane, isSolid, elapsedMs)
    local now = GetGameTimer() - elapsedMs
    local faceYaw = isCivilian and 180.0 or 0.0

    rig.direction = direction
    rig.faceYaw = faceYaw
    rig.turn = { from = faceYaw - direction * EDGE_ON_YAW, to = faceYaw, startedAt = now }
    rig.travel = difficulty.moveSpeed and {
        speed = difficulty.moveSpeed,
        distance = lane.moveDistance or CFG.DefaultMoveDistance,
        direction = direction,
        startedAt = now
    } or nil

    SetEntityCollision(rig.board, isSolid, isSolid)

    animate(rig)
end

local function hideRig(rig)
    if rig.removed then
        return
    end

    local edgeYaw = rig.turn and rig.turn.from or rig.faceYaw + rig.direction * EDGE_ON_YAW

    rig.turn = { from = rig.yaw, to = edgeYaw, startedAt = GetGameTimer() }

    if rig.travel then
        rig.travel = nil

        slideRig(rig, 0.0, RETURN_MS)
    end

    SetEntityCollision(rig.board, false, false)

    animate(rig)
end

local function showTarget(laneIndex, targetId, isCivilian, slot, direction, elapsedMs)
    local rig = getRig(laneIndex, slot)
    local difficulty = CFG.Difficulties[deployedLanes[laneIndex]]

    if not rig or not difficulty or not watchedRange then
        return
    end

    local isOwnLane = session ~= nil and session.rangeId == watchedRange.id and session.laneIndex == laneIndex

    revealRig(rig, isCivilian, direction, difficulty, watchedRange.lanes[laneIndex], isOwnLane, elapsedMs)

    shownTargets[laneIndex] = { id = targetId, isCivilian = isCivilian, rig = rig, shownAt = GetGameTimer() }
end

local function hideTarget(laneIndex)
    local shown = shownTargets[laneIndex]

    if shown then
        shownTargets[laneIndex] = nil

        hideRig(shown.rig)
    end
end

local function sendStats(current)
    ui.SendHud({
        action = "shootingRange_setStats",
        score = current.score,
        hits = current.hits,
        targets = current.targets,
        accuracy = current.shots > 0 and Utils.Math.Round(current.hits / current.shots * 100) or 0
    })
end

local function stopSession(keepHud)
    local current = session
    if not current then
        return
    end

    session = nil

    hideTarget(current.laneIndex)

    local ped = CPlayer().Ped

    RemoveWeaponFromPed(ped, current.weaponHash)
    SetCurrentPedWeapon(ped, `weapon_unarmed`, true)

    weaponsMod.EnableBlankshot(current.wasBlankShooting)

    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, nil)
    inventory.SetInventoryOpenable(true)

    ui.SendHud({ action = "shootingRange_setCountdown" })

    if not keepHud then
        ui.SendHud({ action = "shootingRange_setSession", visible = false })
    end
end

local function checkImpact(current, ped)
    local found, impact = GetPedLastWeaponImpactCoord(ped)

    if not found or impact == current.lastImpact then
        return
    end

    current.lastImpact = impact

    local shown = shownTargets[current.laneIndex]

    if not shown or GetGameTimer() - shown.shownAt < CFG.MinReactionMs then
        return
    end

    local offset = GetOffsetFromEntityGivenWorldCoords(shown.rig.board, impact.x, impact.y, impact.z)

    if math.abs(offset.y) > BOARD_PLANE_MARGIN then
        return
    end

    local zoneId = m.FindHitZone(shown.isCivilian, shown.isCivilian and -offset.x or offset.x, offset.z)

    if zoneId == "paper" then
        return
    end

    m:EmitServer("hit", current.id, shown.id, zoneId, current.shots)

    hideTarget(current.laneIndex)
end

local function startSessionThread(current)
    m:Thread(function()
        while session == current do
            local player = CPlayer()
            local ped = player.Ped

            if weaponsMod.activeWeapon then
                holsterInventoryWeapon()
            end

            if GetSelectedPedWeapon(ped) ~= current.weaponHash then
                SetCurrentPedWeapon(ped, current.weaponHash, true)
            end

            if current.live then
                if player.Shooting then
                    current.shots += 1

                    SetPedAmmo(ped, current.weaponHash, AMMO_RESERVE)
                    sendStats(current)
                end

                checkImpact(current, ped)
            else
                DisablePlayerFiring(player.ID, true)
            end

            Wait(0)
        end
    end)
end

m:OnNet("sessionStarted", function(sessionId, rangeId, laneIndex, difficultyIndex, weaponName)
    stopSession()

    local current = {
        id = sessionId,
        rangeId = rangeId,
        laneIndex = laneIndex,
        difficulty = CFG.Difficulties[difficultyIndex],
        weaponHash = GetHashKey(weaponName),
        live = false,
        shots = 0,
        hits = 0,
        targets = 0,
        score = 0,
        wasBlankShooting = weaponsMod.blankShotEnabled
    }

    session = current

    m:Thread(function()
        Wait(CFG.PreparationMs)

        for step = CFG.CountdownSteps, 1, -1 do
            if session ~= current then
                return
            end

            ui.SendHud({ action = "shootingRange_setCountdown", step = step, total = CFG.CountdownSteps })
            PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", false)

            Wait(1000)
        end
    end)

    inventory.SetInventoryOpenable(false)
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, true)

    holsterInventoryWeapon()

    if session ~= current then
        return
    end

    local ped = CPlayer().Ped

    GiveWeaponToPed(ped, current.weaponHash, AMMO_RESERVE, false, true)
    SetCurrentPedWeapon(ped, current.weaponHash, true)

    startSessionThread(current)

    local timeout = GetGameTimer() + BLANKSHOT_READY_TIMEOUT_MS
    while session == current and CPlayer().Weapon ~= current.weaponHash and GetGameTimer() < timeout do
        Wait(0)
    end

    if session ~= current then
        return
    end

    weaponsMod.EnableBlankshot(true)
end)

m:OnNet("sessionLive", function(sessionId)
    local current = session
    if not current or current.id ~= sessionId then
        return
    end

    current.live = true

    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET", false)

    ui.SendHud({ action = "shootingRange_setCountdown" })
    ui.SendHud({
        action = "shootingRange_setSession",
        visible = true,
        duration = current.difficulty.duration,
        difficulty = i18nU(("shooting_range_difficulty_%s"):format(current.difficulty.id))
    })
end)

m:OnNet("scored", function(sessionId, points, zoneId, score, hits, targets)
    local current = session
    if not current or current.id ~= sessionId then
        return
    end

    current.score = score
    current.hits = hits
    current.targets = targets

    sendStats(current)

    ui.SendHud({ action = "shootingRange_hit", points = points, zone = zoneId })
end)

m:OnNet("timeUp", function(sessionId)
    local current = session
    if not current or current.id ~= sessionId then
        return
    end

    current.live = false

    m:EmitServer("reportShots", current.id, current.shots)
end)

m:OnNet("sessionEnded", function(sessionId, results)
    if not session or session.id ~= sessionId then
        return
    end

    stopSession(true)

    ui.SendHud({ action = "shootingRange_setResults", results = results })
    ui.vueUi:Focus(true, false, "shootingRange")
end)

m:OnNet("sessionAborted", function(sessionId, reason)
    if not session or session.id ~= sessionId then
        return
    end

    stopSession()

    if reason then
        SEED.Notification(i18n(reason))
    end
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action ~= "shootingRange_close" then
            return
        end

        ui.vueUi:Unfocus("shootingRange")
        ui.SendHud({ action = "shootingRange_setSession", visible = false })

        cb({})
    end)
end)

local function isWatchingRange(rangeId)
    return watchedRange ~= nil and watchedRange.id == rangeId
end

m:OnNet("laneDeployed", function(rangeId, laneIndex, difficultyIndex)
    if isWatchingRange(rangeId) then
        deployLane(laneIndex, difficultyIndex, CFG.DeployMs)
    end
end)

m:OnNet("laneStowed", function(rangeId, laneIndex)
    if isWatchingRange(rangeId) then
        stowLane(laneIndex)
    end
end)

m:OnNet("targetShown", function(rangeId, laneIndex, targetId, isCivilian, slot, direction)
    if not isWatchingRange(rangeId) then
        return
    end

    showTarget(laneIndex, targetId, isCivilian, slot, direction, 0)

    local current = session

    if current and current.rangeId == rangeId and current.laneIndex == laneIndex and not isCivilian then
        current.targets += 1
        sendStats(current)
    end
end)

m:OnNet("targetHidden", function(rangeId, laneIndex)
    if isWatchingRange(rangeId) then
        hideTarget(laneIndex)
    end
end)

m:OnNet("rangeState", function(rangeId, lanes)
    if not isWatchingRange(rangeId) then
        return
    end

    for i = 1, #lanes do
        local state = lanes[i]

        deployLane(state.lane, state.difficulty, 1)

        if state.slot then
            showTarget(state.lane, nil, state.isCivilian, state.slot, state.direction, state.elapsedMs)
        end
    end
end)

local function startWatching(range)
    watchedRange = range

    local carriageModel = GetHashKey(CFG.TargetProps.carriage)
    local boardModel = GetHashKey(CFG.TargetProps.board)

    local releaseCarriage = SEED.RequestModel(carriageModel)
    local releaseBoard = SEED.RequestModel(boardModel)

    for laneIndex = 1, #range.lanes do
        local lane = range.lanes[laneIndex]
        local spots = lane.targets
        local rigs = {}

        for slot = 1, #spots do
            rigs[slot] = spawnRig(spots[slot], lane.rest, carriageModel, boardModel)
        end

        laneRigs[laneIndex] = rigs

        Wait(0)

        if watchedRange ~= range then
            break
        end
    end

    releaseCarriage()
    releaseBoard()

    if watchedRange == range then
        m:EmitServer("watchRange", range.id)
    end
end

local function removeAllRigs()
    for laneIndex, rigs in pairs(laneRigs) do
        laneRigs[laneIndex] = nil

        for slot = 1, #rigs do
            removeRig(rigs[slot])
        end
    end
end

local function stopWatching()
    watchedRange = nil

    m:EmitServer("unwatchRange")

    removeAllRigs()

    deployedLanes = {}
    shownTargets = {}
end

local function isNearRange(range, coords)
    local margin = range == watchedRange and WATCH_LEAVE_MARGIN or 0.0
    local radius = CFG.WatchRadius + margin
    local dx, dy = coords.x - range.center.x, coords.y - range.center.y

    return (dx * dx) + (dy * dy) <= radius * radius and math.abs(coords.z - range.center.z) <= CFG.WatchHeight + margin
end

local rangeNodes = worldEditorMod.GetNodeManager("shooting-ranges")

local function findNearRange(coords)
    if watchedRange and isNearRange(watchedRange, coords) then
        return watchedRange
    end

    for _, range in pairs(rangeNodes:GetAllNodes()) do
        if isNearRange(range, coords) then
            return range
        end
    end

    return nil
end

m:Thread(function()
    if not IsModelInCdimage(GetHashKey(CFG.TargetProps.carriage)) or not IsModelInCdimage(GetHashKey(CFG.TargetProps.board)) then
        IO.Warn("shooting-range: the target props are not streamed, no target will show")
        return
    end

    while true do
        local nearRange = findNearRange(CPlayer().Coords)

        if nearRange ~= watchedRange then
            if watchedRange then
                stopWatching()
            end

            if nearRange then
                startWatching(nearRange)
            end
        end

        Wait(RANGE_CHECK_MS)
    end
end)

m:OnStop(removeAllRigs)

local function openLeaderboard()
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    m:EmitServerCb("getBoard", function(board)
        if SEED.Classes.xMenu.IsAnyMenuOpened() then
            return
        end

        local menu = SEED.Classes.xMenu("shooting_range_board", i18nU("shooting_range"), i18nU("shooting_range_leaderboard_of", board.month), true, false)

        menu:AddSeparator(i18nU("shooting_range_top", #board.entries))

        if #board.entries == 0 then
            menu:AddButton(i18nU("shooting_range_no_score"))
        end

        for i = 1, #board.entries do
            local entry = board.entries[i]
            local difficulty = i18nU(("shooting_range_difficulty_%s"):format(entry.difficulty))

            menu:AddButton(("%d. %s"):format(i, entry.name), i18n("shooting_range_entry_desc", entry.date, difficulty, entry.accuracy))
                :SetRightText(tostring(entry.score))
        end

        if board.own and board.own.rank > #board.entries then
            menu:AddSeparator(i18nU("shooting_range_your_best"))
            menu:AddButton(("%d. %s"):format(board.own.rank, i18nU("shooting_range_you")))
                :SetRightText(tostring(board.own.score))
        end

        menu:Show(true)
    end)
end

local function startSession(rangeId, laneIndex, difficultyIndex, weaponIndex)
    m:EmitServerCb("startSession", function(errorCode)
        if errorCode then
            SEED.Notification(i18n(m.Errors[errorCode]))
        end
    end, rangeId, laneIndex, difficultyIndex, weaponIndex)
end

local function openTerminal(rangeId, laneIndex)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local options = {}
    local policeSchema = jobsbuilder.Schema("police")

    if policeSchema ~= nil and policeSchema:IsActive() then
        local weapons = {}

        for weaponIndex = 1, #CFG.Weapons do
            local weaponName = CFG.Weapons[weaponIndex]
            local weapon = weaponsMod.GetWeapon(weaponName)

            if weapon then
                local difficulties = {}

                for i = 1, #CFG.Difficulties do
                    local difficulty = CFG.Difficulties[i]

                    difficulties[i] = {
                        id = ("%d:%d"):format(weaponIndex, i),
                        label = ("%s · %d s"):format(i18nU(("shooting_range_difficulty_%s"):format(difficulty.id)), difficulty.duration),
                        icon = difficulty.icon
                    }
                end

                weapons[#weapons + 1] = { id = weaponName, label = weapon:GetName() or weaponName, icon = "crosshair", options = difficulties }
            end
        end

        options[1] = { id = "start", label = i18nU("shooting_range_start"), icon = "crosshair", options = weapons }
    end

    options[#options + 1] = { id = "leaderboard", label = i18nU("shooting_range_leaderboard"), icon = "trophy" }

    ui.OpenRadial(options, function(id)
        if id == "leaderboard" then
            openLeaderboard()
            return
        end

        local weaponIndex, difficultyIndex = id:match("^(%d+):(%d+)$")

        startSession(rangeId, laneIndex, tonumber(difficultyIndex), tonumber(weaponIndex))
    end)
end

local function isOnStand(lane)
    local offset = CPlayer().Coords - lane.terminal
    local side = offset.x * lane.right.x + offset.y * lane.right.y
    local ahead = offset.x * lane.forward.x + offset.y * lane.forward.y

    return math.abs(side) <= lane.halfWidth and ahead < 0.0
end

local function canSee(coords)
    local ped = CPlayer().Ped
    local eyes = GetPedBoneCoords(ped, HEAD_BONE, 0.0, 0.0, 0.0)
    local handle = StartExpensiveSynchronousShapeTestLosProbe(eyes.x, eyes.y, eyes.z, coords.x, coords.y, coords.z, SIGHT_FLAGS, ped, 4)
    local _, hit, hitCoords = GetShapeTestResult(handle)

    return not hit or hit == 0 or #(hitCoords - coords) <= SIGHT_TOLERANCE
end

local terminalsByRange = {}

rangeNodes:on("created", function(range)
    local terminals = {}
    local offset = range.promptOffset

    for laneIndex, lane in ipairs(range.lanes) do
        local terminal = target.Sphere({ coords = lane.terminal, radius = CFG.TerminalRadius }, {
            mode = "prompt",
            title = i18nU("shooting_range"),
            distance = CFG.TerminalDistance,
            promptOffset = lane.right * offset.x + lane.forward * offset.y + vec3(0.0, 0.0, offset.z)
        })

        terminal:AddOption(i18nU("shooting_range"), "crosshair")
            :ShowWhen(function(ctx)
                return not session and not ui.IsRadialOpen() and isOnStand(lane) and canSee(ctx.coords)
            end)
            :on("select", function()
                openTerminal(range.id, laneIndex)
            end)

        terminals[laneIndex] = terminal
    end

    terminalsByRange[range.id] = terminals
end)

rangeNodes:on("destroyed", function(range)
    for _, terminal in ipairs(terminalsByRange[range.id] or {}) do
        terminal:Destroy()
    end

    terminalsByRange[range.id] = nil

    if watchedRange == range then
        stopWatching()
    end
end)
