--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('police-tape-gta5')

local CFG = m:CFG()

local items = Modules.Get('items')

local ui = Modules.Get('ui')

local target <const> = Modules.Get('target')

local jobsbuilder = Modules.Get('jobsbuilder')

local REFRESH_TICK_MS <const> = 50

local CONTROL_PLACE <const> = 24
local CONTROL_BACK <const> = 25
local CONTROL_CANCEL <const> = { 177, 200 }
local CONTROL_STYLE_NEXT <const> = 15
local CONTROL_STYLE_PREV <const> = 14
local CONTROL_POST <const> = 74
local CONTROL_CURSOR_X <const> = 239
local CONTROL_CURSOR_Y <const> = 240

local PLACING_CONTROLS <const> = { 30, 31, 32, 33, 34, 35, 21, 249 }

local AIM_REACH <const> = 60.0

local GHOST_ALPHA <const> = 150
local MARKER_SIZE <const> = 0.07
local MARKER_OK <const> = { 70, 220, 120 }
local MARKER_BAD <const> = { 235, 70, 60 }

local REMOVAL_LOOK_WEIGHT <const> = 0.5
local REMOVAL_KEEP_FACTOR <const> = 0.85

local tapes = {}

local posts = {}

local drawnCount = 0
local refreshRequested = false

local pressableShapes = {}
local watching = false

local isPlacing = false
local styleIndex = 1

local postIndex = 1

local POST_BODY_SHARE <const> = 0.6
local POST_TOP_RADIUS <const> = 0.03

local postInfos = {}

local function postInfo(index)
    local info = postInfos[index]

    if info == nil then
        local post <const> = CFG.Posts[index]
        info = false

        if post and IsModelInCdimage(post.model) then
            local freeModel <const> = SEED.RequestModel(post.model)
            local minimum <const>, maximum <const> = GetModelDimensions(post.model)
            freeModel()

            info = {
                model = post.model,
                top = maximum.z - (post.tieDrop or CFG.Placement.PostTieDrop),
                bottom = minimum.z,
                radius = math.min(maximum.x - minimum.x, maximum.y - minimum.y) * 0.5,
            }
        end

        postInfos[index] = info
    end

    return info or nil
end

local function nextPost(index, step)
    for _ = 1, #CFG.Posts do
        index = (index - 1 + step) % #CFG.Posts + 1

        if postInfo(index) then
            return index
        end
    end

    return index
end

local function postKey(coords)
    return ('%.2f:%.2f:%.2f'):format(coords.x, coords.y, coords.z)
end

local function spawnPost(index, tie, heading)
    local info <const> = postInfo(index)
    if not info then
        return nil
    end

    local entity <const> = SEED.SpawnObject(info.model, vector3(tie.x, tie.y, tie.z - info.top), false, false, true)

    if not entity or entity == 0 then
        return nil
    end

    SetEntityHeading(entity, heading + 90.0)
    FreezeEntityPosition(entity, true)
    SetEntityCollision(entity, false, false)

    return entity
end

local function headingOf(a, b)
    return GetHeadingFromVector_2d(b.x - a.x, b.y - a.y)
end

local function hasJob(schemaName)
    local schema <const> = jobsbuilder.SchemaManager:Get(schemaName)

    if schema then
        local currentJobs <const> = jobsbuilder.GetCurrentJobs()

        for i = 1, #currentJobs do
            if schema:IsJobActive(currentJobs[i]) then
                return true
            end
        end
    end

    return false
end

local function hasTapeJob()
    for i = 1, #CFG.Jobs do
        if hasJob(CFG.Jobs[i]) then
            return true
        end
    end

    return false
end

local function placeableStyles()
    local styles = {}

    for i = 1, #CFG.Styles do
        if hasJob(CFG.Styles[i].job) then
            styles[#styles + 1] = i
        end
    end

    return styles
end

local function stepStyle(styles, step)
    for i = 1, #styles do
        if styles[i] == styleIndex then
            return styles[(i - 1 + step) % #styles + 1]
        end
    end

    return styles[1]
end

local function playTieAnimation()
    local animation <const> = CFG.Animation

    m:Thread(function()
        local freeAnimDict <const> = SEED.RequestAnimDict(animation.dict)
        TaskPlayAnim(CPlayer().Ped, animation.dict, animation.name, 8.0, -8.0, animation.duration, 48, 0.0, false, false, false)
        Wait(animation.duration)
        freeAnimDict()
    end)
end

local promptTape = nil

local removalPrompt = nil

local function removalPoint(tape, coords)
    return #(coords - tape.a) <= #(coords - tape.b) and tape.a or tape.b
end

local function setSelected(tape, selected)
    tape.shape.selected = selected

    if tape.halves then
        tape.halves[1].selected, tape.halves[2].selected = selected, selected
    end
end

local function setPromptTape(tape)
    if promptTape and promptTape ~= tape then
        setSelected(promptTape, false)
    end

    promptTape = tape

    if not tape then
        if removalPrompt then
            removalPrompt:Remove()
            removalPrompt = nil
        end

        return
    end

    local coords <const> = removalPoint(tape, CPlayer().Coords)

    if removalPrompt then
        removalPrompt.coords = coords
    else
        removalPrompt = GAME.AddPrompt3D({
            text = i18n('police_tape_take_down'),
            coords = coords,
            distance = CFG.Removal.Distance,
            hintDistance = CFG.Removal.HintDistance,
            enabled = function(prompt)
                local current <const> = promptTape

                if not current then
                    return false
                end

                setSelected(current, prompt.focused)

                return true
            end,
            onInteract = function()
                if promptTape then
                    playTieAnimation()
                    m:EmitServer('remove', promptTape.id)
                end
            end,
        })
    end
end

local function refreshRemovalPrompt()
    if not next(tapes) and not promptTape then
        return
    end

    local player <const> = CPlayer()

    if isPlacing or not player.OnFoot or target.IsPaused() or (items ~= nil and items.IsPlayerCuffed()) then
        setPromptTape(nil)
        return
    end

    local coords <const> = player.Coords
    local reach <const> = CFG.Removal.HintDistance
    local anyTape <const> = CPlayer.HasPermission(CFG.StaffPermission) or hasTapeJob()
    local characterId <const> = tostring(CPlayer.GetCharacterIdentifier())
    local camera <const>, look <const> = SEED.ScreenPositionToCameraRay(0.5, 0.5)
    local best, bestScore = nil, math.huge

    for _, tape in pairs(tapes) do
        local distance <const> = #(coords - removalPoint(tape, coords))

        if distance <= reach and (anyTape or tape.o == characterId) then
            local toMiddle <const> = (tape.a + tape.b) * 0.5 - camera
            local facing <const> = (toMiddle.x * look.x + toMiddle.y * look.y + toMiddle.z * look.z) / math.max(#toMiddle, 1e-3)
            local score = distance * (1.0 + REMOVAL_LOOK_WEIGHT * (1.0 - facing))

            if tape == promptTape then
                score = score * REMOVAL_KEEP_FACTOR
            end

            if score < bestScore then
                best, bestScore = tape, score
            end
        end
    end

    setPromptTape(best)
end

local function postBody(index, tie)
    local info <const> = index and postInfo(index)
    if not info then
        return nil
    end

    return {
        x = tie.x,
        y = tie.y,
        bottom = tie.z - info.top + info.bottom,
        top = tie.z + 0.05,
        bottomRadius = info.radius * POST_BODY_SHARE,
        topRadius = POST_TOP_RADIUS,
    }
end

local function tear(tape, animate)
    local cam <const> = GetFinalRenderedCamCoord()

    animate = animate and m.TapeDistance(tape.shape, cam.x, cam.y, cam.z) <= CFG.Render.DrawDistance

    tape.shape.removed = true
    tape.halves = m.NewTornHalves(tape.shape, tape.t, animate, postBody(tape.ap, tape.a), postBody(tape.bp, tape.b))
end

function m.TearTape(tapeId, at)
    local tape <const> = tapes[tapeId]

    if tape and not tape.t then
        tape.t = at
        tear(tape, true)
        refreshRequested = true
    end
end

local function refresh()
    if not next(tapes) and drawnCount == 0 and not next(posts) then
        return
    end

    local cam <const> = GetFinalRenderedCamCoord()
    local drawDistance <const> = CFG.Render.DrawDistance
    local physicsDistance <const> = CFG.Physics.Distance
    local near, nearLen = {}, 0
    local pressable, pressableLen = {}, 0
    local distances = {}
    local wantedPosts = {}

    for _, tape in pairs(tapes) do
        local shape <const> = tape.shape
        local distance <const> = m.TapeDistance(shape, cam.x, cam.y, cam.z)

        if distance <= drawDistance then
            if tape.halves then
                for i = 1, 2 do
                    nearLen = nearLen + 1
                    near[nearLen] = tape.halves[i]
                    distances[tape.halves[i]] = m.TapeDistance(tape.halves[i], cam.x, cam.y, cam.z)
                end
            else
                nearLen = nearLen + 1
                near[nearLen] = shape
                distances[shape] = distance

                if distance <= physicsDistance then
                    pressableLen = pressableLen + 1
                    pressable[pressableLen] = shape
                end
            end

            if tape.ap then
                wantedPosts[postKey(tape.a)] = wantedPosts[postKey(tape.a)] or { coords = tape.a, index = tape.ap, heading = headingOf(tape.a, tape.b) }
            end

            if tape.bp then
                wantedPosts[postKey(tape.b)] = wantedPosts[postKey(tape.b)] or { coords = tape.b, index = tape.bp, heading = headingOf(tape.a, tape.b) }
            end
        end
    end

    table.sort(near, function(a, b)
        return distances[a] < distances[b]
    end)

    drawnCount = nearLen
    m.SetDrawnTapes(near)

    pressableShapes = pressable

    for key, post in pairs(posts) do
        if not wantedPosts[key] then
            SEED.DeleteEntity(post.entity)
            posts[key] = nil
        end
    end

    for key, wanted in pairs(wantedPosts) do
        if not posts[key] then
            local entity <const> = spawnPost(wanted.index, wanted.coords, wanted.heading)

            if entity then
                posts[key] = { coords = wanted.coords, index = wanted.index, entity = entity }
            end
        end
    end
end

local function addTape(data)
    if type(data) ~= 'table' or tapes[data.id] or not CFG.Styles[data.s] then
        return
    end

    data.shape = m.TapeShape(data.a, data.b, data.s)
    data.shape.id = data.id
    tapes[data.id] = data

    if data.t then
        tear(data, false)
    end
end

local function removeTape(tapeId)
    local tape <const> = tapes[tapeId]
    if not tape then
        return
    end

    tape.shape.removed = true

    if tape.halves then
        tape.halves[1].removed, tape.halves[2].removed = true, true
    end

    if promptTape == tape then
        setPromptTape(nil)
    end

    tapes[tapeId] = nil
end

m:OnNet('addTape', function(data)
    addTape(data)
    refreshRequested = true
end)

m:OnNet('removeTapes', function(tapeIds)
    for i = 1, #tapeIds do
        removeTape(tapeIds[i])
    end

    refreshRequested = true
end)

m:OnNet('tearTape', function(tapeId, at)
    if type(at) == 'number' then
        m.TearTape(tapeId, at)
    end
end)

m:OnNet('restoreTape', function(data)
    if type(data) == 'table' and tapes[data.id] then
        removeTape(data.id)
        addTape(data)

        if tapes[data.id] then
            tapes[data.id].shape.tearSent = true
        end

        refreshRequested = true
    end
end)

m:OnNet('syncTapes', function(added, removedIds)
    for i = 1, #removedIds do
        removeTape(removedIds[i])
    end

    for i = 1, #added do
        addTape(added[i])
    end

    refreshRequested = true
end)

local function isStaticSurface(entity)
    return entity == 0 or not (NetworkGetEntityIsNetworked(entity) or IsEntityAttached(entity)
        or IsEntityAVehicle(entity) or IsEntityAPed(entity))
end

local function didHit(hit)
    return hit == true or hit == 1
end

local function postNear(ground)
    local snap <const> = CFG.Placement.PostSnap

    for _, post in pairs(posts) do
        local tie <const> = post.coords

        if #(tie.xy - ground.xy) <= snap and math.abs(tie.z - ground.z) < 2.0 then
            return tie, post.index
        end
    end

    return nil, nil
end

local function tieOn(index, ground)
    local info <const> = postInfo(index)
    local height <const> = info and info.top - info.bottom or 1.0

    return vector3(ground.x, ground.y, ground.z + height)
end

local function aimAt(player)
    local origin <const>, direction <const> = SEED.ScreenPositionToCameraRay(
        GetDisabledControlNormal(0, CONTROL_CURSOR_X),
        GetDisabledControlNormal(0, CONTROL_CURSOR_Y)
    )
    local to <const> = origin + direction * AIM_REACH

    local handle <const> = StartExpensiveSynchronousShapeTestLosProbe(origin.x, origin.y, origin.z, to.x, to.y, to.z, 1 | 2 | 8 | 16, player.Ped, 7)
    local _, hit, pos, normal, entity = GetShapeTestResult(handle)

    if not didHit(hit) then
        return {}
    end

    if not isStaticSurface(entity) then
        return { at = pos, reason = i18n('police_tape_aim_no_hold') }
    end

    if #(pos - player.Coords) > CFG.Placement.Reach then
        return { at = pos, reason = i18n('police_tape_aim_too_far') }
    end

    normal = normal / #normal

    if normal.z >= CFG.Placement.GroundNormalZ then
        local tie <const>, index <const> = postNear(pos)

        if tie then
            return { p = tie, post = index }
        end

        return { p = tieOn(postIndex, pos), post = postIndex, ground = pos }
    end

    return { p = pos + normal * CFG.Placement.SurfaceOffset }
end

local function checkStretch(a, b, ped)
    local length <const> = #(b - a)

    if length > CFG.Placement.MaxLength then
        return i18n('police_tape_aim_too_long', math.floor(CFG.Placement.MaxLength))
    end

    if length < CFG.Placement.MinLength then
        return i18n('police_tape_aim_too_short')
    end

    local inset <const> = (b - a) / length * 0.15
    local from <const>, to <const> = a + inset, b - inset
    local handle <const> = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 1 | 16, ped, 7)
    local _, hit = GetShapeTestResult(handle)

    if didHit(hit) then
        return i18n('police_tape_aim_blocked')
    end

    return nil
end

local ghosts = {}

local function showGhost(slot, index, ground, heading)
    local ghost = ghosts[slot]

    if ghost and (not ground or ghost.index ~= index) then
        SEED.DeleteEntity(ghost.entity)
        ghosts[slot], ghost = nil, nil
    end

    if not ground then
        return
    end

    local tie <const> = tieOn(index, ground)

    if not ghost then
        local spawned <const> = spawnPost(index, tie, heading)

        if not spawned then
            return
        end

        SetEntityAlpha(spawned, GHOST_ALPHA, false)
        ghost = { entity = spawned, index = index }
        ghosts[slot] = ghost
    end

    local info <const> = postInfo(index)

    SetEntityCoordsNoOffset(ghost.entity, tie.x, tie.y, tie.z - (info and info.top or 0.0), false, false, false)
    SetEntityHeading(ghost.entity, heading + 90.0)
end

local function dropGhosts()
    for slot, ghost in pairs(ghosts) do
        SEED.DeleteEntity(ghost.entity)
        ghosts[slot] = nil
    end
end

local function drawEndMarker(point, colour)
    DrawMarker(28, point.x, point.y, point.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, MARKER_SIZE, MARKER_SIZE, MARKER_SIZE,
        colour[1], colour[2], colour[3], 210, false, false, 2, false, nil, nil, false)
end

local function placingHints(started, styleChoice, postChoice)
    local hints <const> = {
        { i18n(started and 'police_tape_hint_tie_off' or 'police_tape_hint_start'), CONTROL_PLACE },
    }

    if styleChoice then
        hints[#hints + 1] = { i18n('police_tape_hint_style', i18n(CFG.Styles[styleIndex].labelKey)), { CONTROL_STYLE_NEXT, CONTROL_STYLE_PREV } }
    end

    if postChoice then
        hints[#hints + 1] = { i18n('police_tape_hint_post', i18n(CFG.Posts[postIndex].labelKey)), CONTROL_POST }
    end

    hints[#hints + 1] = { i18n(started and 'police_tape_hint_restart' or 'police_tape_hint_finish'), CONTROL_BACK }

    return hints
end

m:OnNet('startPlacing', function()
    if isPlacing then
        return
    end

    local styles <const> = placeableStyles()

    if not styles[1] then
        return
    end

    isPlacing = true

    styleIndex = stepStyle(styles, 0)

    if not postInfo(postIndex) then
        postIndex = nextPost(postIndex, 1)
    end

    local postChoice <const> = nextPost(postIndex, 1) ~= postIndex

    local player <const> = CPlayer()
    local hints <const> = ui.Hints.New()

    local start = nil
    local hintsStarted, hintsStyle, hintsPost = nil, nil, nil

    while true do
        if player.Dead or player.InVehicle or player.KnockedOut or (items ~= nil and items.IsPlayerCuffed()) or IsPedRagdoll(player.Ped) then
            break
        end

        DisableAllControlActions(0)

        for i = 1, #PLACING_CONTROLS do
            EnableControlAction(0, PLACING_CONTROLS[i], true)
        end

        SetMouseCursorActiveThisFrame()

        if hintsStarted ~= (start ~= nil) or hintsStyle ~= styleIndex or hintsPost ~= postIndex then
            hintsStarted, hintsStyle, hintsPost = start ~= nil, styleIndex, postIndex
            hints:Set(placingHints(hintsStarted, styles[2] ~= nil, postChoice)):Show()
        end

        local aim <const> = aimAt(player)
        local reason = aim.reason

        if aim.p and start then
            reason = checkStretch(start.p, aim.p, player.Ped)
        end

        local valid <const> = aim.p ~= nil and reason == nil

        if start then
            drawEndMarker(start.p, MARKER_OK)
        end

        local aimed <const> = aim.p or aim.at

        if aimed then
            drawEndMarker(aimed, valid and MARKER_OK or MARKER_BAD)
        end

        local heading <const> = start and aim.p and headingOf(start.p, aim.p) or GetGameplayCamRot(2).z

        showGhost('start', start and start.post or postIndex, start and start.ground, heading)
        showGhost('aim', aim.post or postIndex, aim.ground, heading)

        if start and aim.p then
            local shape <const> = m.TapeShape(start.p, aim.p, styleIndex)
            shape.phase = 0.0
            shape.alpha = 190
            shape.invalid = not valid
            m.SetPreviewTape(shape)
        else
            m.SetPreviewTape(nil)
        end

        if IsDisabledControlJustReleased(0, CONTROL_PLACE) then
            if valid and not start then
                start = { p = aim.p, post = aim.post, ground = aim.ground }
            elseif valid then
                m:EmitServer('place', start.p, aim.p, start.post or false, aim.post or false, styleIndex)
                playTieAnimation()

                start = { p = aim.p, post = aim.post }
            elseif reason then
                SEED.Notification(reason)
            end
        elseif IsDisabledControlJustReleased(0, CONTROL_BACK) then
            if not start then
                break
            end

            start = nil
        elseif IsDisabledControlJustReleased(0, CONTROL_CANCEL[1]) or IsDisabledControlJustReleased(0, CONTROL_CANCEL[2]) then
            break
        elseif IsDisabledControlJustReleased(0, CONTROL_STYLE_NEXT) then
            styleIndex = stepStyle(styles, 1)
        elseif IsDisabledControlJustReleased(0, CONTROL_STYLE_PREV) then
            styleIndex = stepStyle(styles, -1)
        elseif postChoice and IsDisabledControlJustReleased(0, CONTROL_POST) then
            postIndex = nextPost(postIndex, 1)

            if start and start.ground then
                start = { p = tieOn(postIndex, start.ground), post = postIndex, ground = start.ground }
            end
        end

        Wait(0)
    end

    hints:Destroy()
    m.SetPreviewTape(nil)
    dropGhosts()

    isPlacing = false
end)

function m.RequestPlacing()
    if not isPlacing then
        m:EmitServer('requestPlacing')
    end
end

m:OnStart(function()
    m:Thread(function()
        local nextRefreshAt, nextWatchAt, nextRemovalAt = 0, 0, 0

        while true do
            Wait(REFRESH_TICK_MS)

            local now <const> = GetGameTimer()

            if refreshRequested or now >= nextRefreshAt then
                refreshRequested = false
                nextRefreshAt = now + CFG.Render.RefreshMs
                refresh()
            end

            if now >= nextRemovalAt then
                nextRemovalAt = now + CFG.Removal.RefreshMs
                refreshRemovalPrompt()
            end

            if (pressableShapes[1] or watching) and now >= nextWatchAt then
                nextWatchAt = now + CFG.Physics.CandidateRefreshMs
                watching = pressableShapes[1] ~= nil
                m.WatchTapes(pressableShapes)
            end
        end
    end)
end)

m:OnStop(function()
    for _, post in pairs(posts) do
        SEED.DeleteEntity(post.entity)
    end

    setPromptTape(nil)
    dropGhosts()
end)
