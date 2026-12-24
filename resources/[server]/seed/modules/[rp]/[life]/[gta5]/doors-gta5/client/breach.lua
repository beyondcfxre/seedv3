--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local worldEditorMod = Modules.Get('world-editor')

local RAM <const> = m.Ram
local LOCK_INSET <const> = 0.15
local APPROACH_TIMEOUT <const> = 3500
local BLEND <const> = 8.0
local PUNCH_BLEND <const> = 4.0
local CLIP_END <const> = 0.98
local MAX_DRIFT <const> = 1.0
local FINISH_TIMEOUT <const> = 5000
local CARRY_BLOCKED_CONTROLS <const> = { 21, 22, 23 }
local HITS <const> = {
    [1] = { volume = 0.3, shake = 0.06, splinters = 0.7, jolt = 0.012 },
    [2] = { volume = 0.5, shake = 0.16, splinters = 1.2, jolt = 0.03 },
    [3] = { volume = 1.0, shake = 0.35, splinters = 2.0, jolt = 0.0 }
}
local FALL_MS <const> = 620
local SETTLE_MS <const> = 220
local SPLAY_YAW <const> = math.rad(9.0)
local SPLAY_SLIDE <const> = 0.18
local SECOND_LEAF_DELAY <const> = 110
local LEAF_HIDE_RADIUS <const> = 0.6
local FX_ASSET <const> = 'core'
local DIRECTION_CONTROLS <const> = {
    up = { 172, 32 },
    right = { 175, 35 },
    down = { 173, 33 },
    left = { 174, 34 }
}
local HIT_CONTROLS <const> = { 24, 22 }
local LOOK_CONTROLS <const> = { 1, 2 }
local INPUT_CANCEL <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE

local SoundsIID = IID.NewFactory(1, 0xFFFF)

local targetProviders = {}

function m.RegisterBreachTargets(kind, provider)
    targetProviders[kind] = provider
end

local function resolveDoor(id)
    local groupId, doorIdx = tostring(id):match('^(.+):(%d+)$')
    local doorsGroup = groupId and m.GetDoorsGroup(groupId)

    return doorsGroup, doorsGroup and doorsGroup.doors[tonumber(doorIdx)]
end

local function vec(t)
    return vector3(t[1], t[2], t[3])
end

local function pack(v)
    return { v.x, v.y, v.z }
end

local function flat(v)
    local f = vector3(v.x, v.y, 0.0)
    local length = #f

    return length > 0.0001 and f / length or vector3(0.0, 1.0, 0.0)
end

local function playSoundAt(file, volume, coords)
    local audio = Modules.Get('audio')
    if not audio then
        return
    end

    local url = ('%s/client/sounds/%s'):format(m:GetCfxNuiPath(), file)
    audio.CPlayUrlPos(('breach:%u'):format(SoundsIID:NextId()), url, E.SoundTypes.EFFECT, volume, coords)
end

local function playParticles(name, coords, scale)
    m:Thread(function()
        RequestNamedPtfxAsset(FX_ASSET)

        local timeout = GetGameTimer() + 2000
        while not HasNamedPtfxAssetLoaded(FX_ASSET) and GetGameTimer() < timeout do
            Wait(0)
        end

        UseParticleFxAsset(FX_ASSET)
        StartParticleFxNonLoopedAtCoord(name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, scale, false, false, false)
    end)
end

local function leafHashes(door)
    local hashes = { door.object.doorHash }

    if door.secondaryObject then
        hashes[2] = door.secondaryObject.doorHash
    end

    return hashes
end

local function joltDoor(door, amount)
    if amount <= 0.0 or door.broken or not door.locked or not m.DoorsEnabled then
        return
    end

    local hashes = leafHashes(door)

    m:Thread(function()
        for i = 1, #hashes do
            DoorSystemSetOpenRatio(hashes[i], amount, false, true)
        end

        Wait(90)

        for i = 1, #hashes do
            if not door.broken then
                DoorSystemSetOpenRatio(hashes[i], 0.0, false, true)
            end
        end
    end)
end

local function hitPoint(kind, id, fallback)
    if kind == 'door' then
        local _, door = resolveDoor(id)
        local centre = door and (m.GetDoorCentre(door) or door.brokenCentre)

        if centre then
            return centre
        end
    end

    return fallback
end

local function playHitFx(kind, id, point, strength)
    local hit = HITS[strength] or HITS[1]

    if strength == 3 then
        playSoundAt('door-break.mp3', hit.volume, point)
        playParticles('ent_dst_wood_planks', point, 1.2)
    else
        playSoundAt('ram-hit.mp3', hit.volume, point)
    end

    playParticles('ent_brk_wood_splinter', point, hit.splinters)

    if #(CPlayer().Coords - point) < 8.0 then
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', hit.shake)
    end

    if kind == 'door' and hit.jolt > 0.0 then
        local _, door = resolveDoor(id)

        if door then
            joltDoor(door, hit.jolt)
        end
    end
end

m:OnNet('breachHit', function(kind, id, coords, strength)
    playHitFx(kind, id, hitPoint(kind, id, coords), strength)
end)

local fallenDoors = {}

local function leafMatrix(leaf, model, angle)
    local pos, fwd, right, up = vec(leaf.pos), vec(leaf.fwd), vec(leaf.right), vec(leaf.up)
    local minDim, maxDim = GetModelDimensions(model)
    local side = leaf.side or 1

    local theta = -side * angle
    local c, s = math.cos(theta), math.sin(theta)
    local newFwd = fwd * c + up * s
    local newUp = up * c - fwd * s

    local edgeY = side > 0 and maxDim.y or minDim.y
    local pivot = pos + fwd * edgeY + up * minDim.z
    local newPos = pivot - newFwd * edgeY - newUp * minDim.z

    return newFwd, right, newUp, newPos
end

local function rotateZ(v, angle)
    local c, s = math.cos(angle), math.sin(angle)
    return vector3(v.x * c - v.y * s, v.x * s + v.y * c, v.z)
end

local function leafSplays(leaves, models)
    if not (leaves[1] and leaves[2] and leaves[1].pos and leaves[2].pos) then
        return {}
    end

    local centres = {}

    for i = 1, 2 do
        local f, r, u, p = leafMatrix(leaves[i], models[i], math.pi * 0.5)
        local minDim, maxDim = GetModelDimensions(models[i])
        local centre = (minDim + maxDim) * 0.5

        centres[i] = p + r * centre.x + f * centre.y + u * centre.z
    end

    local middle = (centres[1] + centres[2]) * 0.5
    local splays = {}

    for i = 1, 2 do
        local outward = flat(centres[i] - middle)
        local top = vec(leaves[i].fwd) * (leaves[i].side or 1)
        local side = vector3(-top.y, top.x, 0.0)
        local sign = (side.x * outward.x + side.y * outward.y) >= 0.0 and 1.0 or -1.0

        splays[i] = { yaw = SPLAY_YAW * sign, slide = outward * SPLAY_SLIDE, centre = centres[i], delay = (i - 1) * SECOND_LEAF_DELAY }
    end

    return splays
end

local function leafPose(leaf, model, angle, splay)
    local f, r, u, p = leafMatrix(leaf, model, angle)

    if splay then
        local down = angle / (math.pi * 0.5)
        local yaw = splay.yaw * down

        f, r, u = rotateZ(f, yaw), rotateZ(r, yaw), rotateZ(u, yaw)
        p = splay.centre + rotateZ(p - splay.centre, yaw) + splay.slide * down
    end

    return f, r, u, p
end

local function setLeafAngle(entity, leaf, model, angle, splay)
    local f, r, u, p = leafPose(leaf, model, angle, splay)

    SetEntityCoordsNoOffset(entity, p.x, p.y, p.z, false, false, false)
    SetEntityMatrix(entity, f.x, f.y, f.z, r.x, r.y, r.z, u.x, u.y, u.z, p.x, p.y, p.z)
end

local function fallAngle(t)
    local down = math.pi * 0.5

    if t < FALL_MS then
        local k = t / FALL_MS
        return down * k * k
    end

    local k = math.min((t - FALL_MS) / SETTLE_MS, 1.0)
    return down - math.rad(5.0) * math.sin(math.pi * k)
end

local function loadModel(model)
    if not IsModelValid(model) then
        return false
    end

    RequestModel(model)

    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasModelLoaded(model)
end

local function brokenCentreOf(door)
    local leaves = door.broken and door.broken.leaves or {}
    local objects = { door.object, door.secondaryObject }
    local sum, count = vector3(0.0, 0.0, 0.0), 0

    for i = 1, #objects do
        local leaf = leaves[i]
        local model = objects[i][1]

        if leaf and IsModelValid(model) then
            local minDim, maxDim = GetModelDimensions(model)
            local centre = (minDim + maxDim) * 0.5
            sum = sum + vec(leaf.pos) + vec(leaf.right) * centre.x + vec(leaf.fwd) * centre.y + vec(leaf.up) * centre.z
            count = count + 1
        end
    end

    if count == 0 then
        return door.actionCoords + vector3(0.0, 0.0, 1.0)
    end

    return sum / count
end

local function refreshDoorPrompt(door)
    if not door.prompt then
        return
    end

    if door.broken and not door.keypadPosition then
        door.prompt.entity = nil
        door.prompt.coords = door.brokenCentre
    end

    door.prompt:SetText(m.DoorPromptText(door))
end

local PORTAL_SHUT_WITH_DOOR <const> = 64
local PORTAL_ENTITY_MATCH <const> = 0.35
local INTERIOR_PROBE <const> = 0.8
local ROOM_EXTENT_MARGIN <const> = 0.3
local ROOM_PROBE_LIFT <const> = 0.4
local INTERIORS_CHECK_DISTANCE <const> = 80.0
local PLAYER_INTERIOR_DISTANCE <const> = 40.0
local INTERIORS_CHECK_EVERY <const> = 2000
local LIMBO_ROOM <const> = 0

local openedPortals = {}

local function rotateByQuat(qx, qy, qz, qw, v)
    local tx, ty, tz = 2.0 * (qy * v.z - qz * v.y), 2.0 * (qz * v.x - qx * v.z), 2.0 * (qx * v.y - qy * v.x)

    return vector3(v.x + qw * tx + (qy * tz - qz * ty), v.y + qw * ty + (qz * tx - qx * tz), v.z + qw * tz + (qx * ty - qy * tx))
end

local function interiorToWorld(interior, v)
    local qx, qy, qz, qw = GetInteriorRotation(interior)
    return vector3(GetInteriorPosition(interior)) + rotateByQuat(qx, qy, qz, qw, v)
end

local function worldToInterior(interior, v)
    local qx, qy, qz, qw = GetInteriorRotation(interior)
    return rotateByQuat(-qx, -qy, -qz, qw, v - vector3(GetInteriorPosition(interior)))
end

local function findLeafPortal(interior, model, pos)
    local wanted = model & 0xFFFFFFFF

    for portal = 0, GetInteriorPortalCount(interior) - 1 do
        for entityIdx = 0, GetInteriorPortalEntityCount(interior, portal) - 1 do
            if (GetInteriorPortalEntityArchetype(interior, portal, entityIdx) & 0xFFFFFFFF) == wanted then
                local entityPos = interiorToWorld(interior, vector3(GetInteriorPortalEntityPosition(interior, portal, entityIdx)))

                if #(entityPos - pos) < PORTAL_ENTITY_MATCH then
                    return portal
                end
            end
        end
    end

    return nil
end

local function portalKey(interior, portal)
    return ('%d:%d'):format(interior, portal)
end

local function openPortal(fallen, interior, portal)
    local key = portalKey(interior, portal)
    local opened = openedPortals[key]

    if not fallen.portals[key] then
        fallen.portals[key] = true

        if opened then
            opened.refs = opened.refs + 1
        else
            opened = { interior = interior, portal = portal, flag = GetInteriorPortalFlag(interior, portal), refs = 1 }
            openedPortals[key] = opened
        end
    end

    if opened.flag & PORTAL_SHUT_WITH_DOOR == 0 then
        return
    end

    local flag = GetInteriorPortalFlag(interior, portal)

    if flag & PORTAL_SHUT_WITH_DOOR ~= 0 then
        SetInteriorPortalFlag(interior, portal, flag & ~PORTAL_SHUT_WITH_DOOR)
        RefreshInterior(interior)
    end
end

local function closePortals(fallen)
    for key in pairs(fallen.portals) do
        local opened = openedPortals[key]

        if opened then
            opened.refs = opened.refs - 1

            if opened.refs <= 0 then
                openedPortals[key] = nil

                if opened.flag & PORTAL_SHUT_WITH_DOOR ~= 0 and IsValidInterior(opened.interior) then
                    SetInteriorPortalFlag(opened.interior, opened.portal, opened.flag)
                    RefreshInterior(opened.interior)
                end
            end
        end
    end

    fallen.portals = {}
end

local function roomAt(interior, point, rooms)
    local localPoint = worldToInterior(interior, point)
    local best, bestVolume = nil, math.huge

    local function consider(roomIdx)
        local ax, ay, az, bx, by, bz = GetInteriorRoomExtents(interior, roomIdx)
        local minX, maxX = math.min(ax, bx), math.max(ax, bx)
        local minY, maxY = math.min(ay, by), math.max(ay, by)
        local minZ, maxZ = math.min(az, bz), math.max(az, bz)
        local margin = ROOM_EXTENT_MARGIN

        if localPoint.x >= minX - margin and localPoint.x <= maxX + margin and localPoint.y >= minY - margin and localPoint.y <= maxY + margin
            and localPoint.z >= minZ - margin and localPoint.z <= maxZ + margin then
            local volume = (maxX - minX) * (maxY - minY) * (maxZ - minZ)

            if volume < bestVolume then
                best, bestVolume = roomIdx, volume
            end
        end
    end

    if rooms then
        for i = 1, #rooms do
            if rooms[i] ~= LIMBO_ROOM then
                consider(rooms[i])
            end
        end

        if not best then
            for i = 1, #rooms do
                if rooms[i] == LIMBO_ROOM then
                    return LIMBO_ROOM
                end
            end
        end

        return best
    end

    for roomIdx = 1, GetInteriorRoomCount(interior) - 1 do
        consider(roomIdx)
    end

    return best
end

local function targetRoom(interior, roomIdx)
    if roomIdx == LIMBO_ROOM then
        return 0, 0
    end

    return interior, GetHashKey(GetInteriorRoomName(interior, roomIdx))
end

local function placeInRoom(entity, interior, roomKey)
    if GetInteriorFromEntity(entity) == interior and (interior == 0 or GetRoomKeyFromEntity(entity) == roomKey) then
        return
    end

    if interior == 0 then
        ClearRoomForEntity(entity)
    else
        ForceRoomForEntity(entity, interior, roomKey)
    end
end

local function candidateInteriors(door, fallen)
    local list, seen = {}, {}

    local function add(interior)
        if interior and interior ~= 0 and not seen[interior] then
            seen[interior] = true
            list[#list + 1] = interior
        end
    end

    add(fallen.knownInterior)

    if #(CPlayer().Coords - door.brokenCentre) < PLAYER_INTERIOR_DISTANCE then
        add(GetInteriorFromEntity(CPlayer().Ped))
    end

    for _, entry in pairs(fallen.leaves) do
        local fwd = entry.leaf and vec(entry.leaf.fwd) or vector3(0.0, 0.0, 0.0)

        for _, offset in ipairs({ 0.0, -INTERIOR_PROBE, INTERIOR_PROBE }) do
            local probe = entry.hide + fwd * offset
            add(GetInteriorAtCoords(probe.x, probe.y, probe.z))
        end
    end

    return list
end

local function settleInteriors(door, fallen)
    local interiors = candidateInteriors(door, fallen)
    local allReady = true

    for i = 1, #interiors do
        allReady = allReady and IsInteriorReady(interiors[i])
    end

    for _, entry in pairs(fallen.leaves) do
        if not entry.settled then
            local pos = entry.leaf and vec(entry.leaf.pos) or entry.hide

            for i = 1, #interiors do
                local interior = interiors[i]

                if IsInteriorReady(interior) then
                    local portal = findLeafPortal(interior, entry.model, pos)

                    if portal then
                        entry.portal = { interior = interior, portal = portal }

                        if entry.restCentre then
                            local roomIdx = roomAt(interior, entry.restCentre, {
                                GetInteriorPortalRoomFrom(interior, portal),
                                GetInteriorPortalRoomTo(interior, portal)
                            })

                            if roomIdx then
                                entry.interior, entry.roomKey = targetRoom(interior, roomIdx)
                            end
                        end

                        entry.settled = true
                        break
                    end
                end
            end

            if not entry.settled and allReady and entry.restCentre then
                if entry.standingInterior and entry.standingInterior ~= 0 then
                    entry.interior, entry.roomKey = entry.standingInterior, entry.standingRoom
                    entry.settled = true
                elseif interiors[1] and IsInteriorReady(interiors[1]) then
                    local roomIdx = roomAt(interiors[1], entry.restCentre)

                    if roomIdx then
                        entry.interior, entry.roomKey = targetRoom(interiors[1], roomIdx)
                        entry.settled = true
                    end
                end
            end

            if not entry.settled and #interiors == 0 then
                entry.settled = true
            end
        end
    end

    for _, entry in pairs(fallen.leaves) do
        if entry.portal and IsInteriorReady(entry.portal.interior) then
            openPortal(fallen, entry.portal.interior, entry.portal.portal)
        end

        if entry.entity and entry.interior and DoesEntityExist(entry.entity) then
            placeInRoom(entry.entity, entry.interior, entry.roomKey)
        end
    end
end

function m.ApplyDoorBreak(door, animate)
    if fallenDoors[door] then
        return
    end

    local fallen = { alive = true, leaves = {}, portals = {} }
    fallenDoors[door] = fallen

    door.brokenCentre = brokenCentreOf(door)
    door.iconAnchored = false
    door.autoLockPending = nil
    refreshDoorPrompt(door)

    local leaves = door.broken and door.broken.leaves or {}
    local objects = { door.object, door.secondaryObject }

    m:Thread(function()
        local models = {}

        for i = 1, #objects do
            if loadModel(objects[i][1]) then
                models[i] = objects[i][1]
            end
        end

        local splays = (models[1] and models[2]) and leafSplays(leaves, models) or {}

        for i = 1, #objects do
            local object = objects[i]
            local model, coords = object[1], object[2]
            local leaf = leaves[i]

            local entry = { model = model, hide = coords, leaf = leaf and leaf.pos and leaf or nil }

            local standing = m.GetDoorObject(object)

            if standing then
                entry.standingInterior = GetInteriorFromEntity(standing)
                entry.standingRoom = GetRoomKeyFromEntity(standing)

                if entry.standingInterior ~= 0 then
                    fallen.knownInterior = entry.standingInterior
                end
            end

            if entry.leaf and loadModel(model) and fallen.alive then
                local entity = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, true)

                m.FallenLeaves[entity] = true
                FreezeEntityPosition(entity, true)
                setLeafAngle(entity, leaf, model, animate and 0.0 or math.pi * 0.5, splays[i])

                local f, r, u, p = leafPose(leaf, model, math.pi * 0.5, splays[i])
                local minDim, maxDim = GetModelDimensions(model)
                local centre = (minDim + maxDim) * 0.5
                entry.restCentre = p + r * centre.x + f * centre.y + u * centre.z + vector3(0.0, 0.0, ROOM_PROBE_LIFT)

                SetModelAsNoLongerNeeded(model)
                entry.entity = entity
            end

            if not fallen.alive then
                if entry.entity then
                    m.FallenLeaves[entry.entity] = nil
                    DeleteEntity(entry.entity)
                end

                return
            end

            CreateModelHideExcludingScriptObjects(coords.x, coords.y, coords.z, LEAF_HIDE_RADIUS, model, true)
            fallen.leaves[i] = entry
        end

        settleInteriors(door, fallen)

        m:Thread(function()
            while fallen.alive do
                Wait(INTERIORS_CHECK_EVERY)

                if fallen.alive and #(CPlayer().Coords - door.brokenCentre) < INTERIORS_CHECK_DISTANCE then
                    settleInteriors(door, fallen)
                end
            end
        end)

        if not animate then
            return
        end

        local startedAt = GetGameTimer()
        local duration = FALL_MS + SETTLE_MS
        local lastDelay = splays[2] and splays[2].delay or 0
        local landed = false

        while fallen.alive do
            local t = GetGameTimer() - startedAt

            for i = 1, #fallen.leaves do
                local entry = fallen.leaves[i]
                local splay = splays[i]
                local leafT = math.max(0, t - (splay and splay.delay or 0))

                if entry.entity and DoesEntityExist(entry.entity) then
                    setLeafAngle(entry.entity, leaves[i], entry.model, fallAngle(math.min(leafT, duration)), splay)
                end
            end

            if not landed and t >= FALL_MS then
                landed = true

                local floor = door.brokenCentre - vector3(0.0, 0.0, 0.9)
                playSoundAt('door-break.mp3', 0.6, floor)
                playParticles('ent_dst_wood_planks', floor, 0.8)
            end

            if t >= duration + lastDelay then
                break
            end

            Wait(0)
        end
    end)
end

function m.ClearDoorBreak(door)
    local fallen = fallenDoors[door]

    door.broken = nil

    if not fallen then
        return
    end

    fallenDoors[door] = nil
    fallen.alive = false

    for _, entry in pairs(fallen.leaves) do
        if entry.entity then
            m.FallenLeaves[entry.entity] = nil

            if DoesEntityExist(entry.entity) then
                DeleteEntity(entry.entity)
            end
        end

        RemoveModelHide(entry.hide.x, entry.hide.y, entry.hide.z, LEAF_HIDE_RADIUS, entry.model, false)
    end

    closePortals(fallen)

    door.brokenCentre = nil
    door.iconAnchored = false
    refreshDoorPrompt(door)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    for door in pairs(fallenDoors) do
        m.ClearDoorBreak(door)
    end
end)

local PROMPT_DROP <const> = vector3(0.0, 0.0, -0.4)

local function collectTargets(coords, reach)
    local found = {}
    local manager = worldEditorMod.GetNodeManager('doors-groups')

    if m.DoorsEnabled and manager then
        for groupId, doorsGroup in pairs(manager:GetAllNodes()) do
            if #(coords - doorsGroup.coords) < (doorsGroup.reach or 0.0) + reach then
                for doorIdx = 1, #doorsGroup.doors do
                    local door = doorsGroup.doors[doorIdx]

                    if door.locked and not door.broken and not door.unbreakable and door.actionCoords then
                        local centre = m.GetDoorCentre(door)

                        if centre and #(centre - coords) <= reach then
                            local id = ('%s:%u'):format(groupId, doorIdx)
                            found['door:' .. id] = {
                                coords = centre + PROMPT_DROP,
                                distance = CFG.Breach.Distance,
                                data = { kind = 'door', id = id }
                            }
                        end
                    end
                end
            end
        end
    end

    for kind, provider in pairs(targetProviders) do
        local targets = provider(coords, reach) or {}

        for i = 1, #targets do
            local target = targets[i]
            found[('%s:%s'):format(kind, tostring(target.id))] = {
                coords = target.coords,
                distance = CFG.Breach.Distance,
                data = { kind = kind, id = target.id, coords = target.coords }
            }
        end
    end

    return found
end

local running = nil
local round = 0

function m.IsBreaching()
    return running ~= nil
end

local function emitServerAwait(event, ...)
    local p = promise.new()

    m:EmitServerCb(event, function(...)
        p:resolve(table.pack(...))
    end, ...)

    return table.unpack(Citizen.Await(p))
end

local function setInterface(data)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'doorBreach', data = data })
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action ~= 'door_breach_result' then
            return
        end

        local run = running
        if run and run.result then
            local result = run.result
            run.result = nil
            result:resolve(data.won == true)
        end

        cb('ok')
    end)
end)

local function lockOf(door)
    local entity = m.GetDoorObject(door.object)
    if not entity then
        return nil, 0.0
    end

    local minDim, maxDim = GetModelDimensions(door.object[1])
    local halfThickness = (maxDim.y - minDim.y) * 0.5

    if door.secondaryObject or door.type ~= m.DoorTypes.DOOR then
        return m.GetDoorCentre(door), halfThickness
    end

    local edgeX = math.abs(maxDim.x) >= math.abs(minDim.x) and maxDim.x - LOCK_INSET or minDim.x + LOCK_INSET

    return GetOffsetFromEntityInWorldCoords(entity, edgeX, (minDim.y + maxDim.y) * 0.5, (minDim.z + maxDim.z) * 0.5), halfThickness
end

local function measureTarget(kind, id, fallback)
    local playerCoords = CPlayer().Coords

    if kind == 'door' then
        local _, door = resolveDoor(id)
        local entity = door and m.GetDoorObject(door.object)
        local lock, halfThickness = nil, 0.0

        if door then
            lock, halfThickness = lockOf(door)
        end

        if not lock or not entity then
            return nil
        end

        local normal = flat(GetEntityForwardVector(entity))
        local toPlayer = playerCoords - lock
        local away = (toPlayer.x * normal.x + toPlayer.y * normal.y >= 0.0) and normal or -normal

        return lock + away * halfThickness, away
    end

    return fallback, flat(playerCoords - fallback)
end

local function takePlace(run)
    local ped = CPlayer().Ped
    local right = run.away
    local forward = vector3(-right.y, right.x, 0.0)
    local offset = RAM.impactOffset
    local heading = GetHeadingFromVector_2d(forward.x, forward.y)
    local z = GetEntityCoords(ped).z
    local spot = run.lock - right * offset.x - forward * offset.y

    TaskGoStraightToCoord(ped, spot.x, spot.y, z, 1.0, APPROACH_TIMEOUT, heading, 0.05)

    local timeout = GetGameTimer() + APPROACH_TIMEOUT
    while GetGameTimer() < timeout and not run.aborted do
        local coords = GetEntityCoords(ped)
        if #(vector2(coords.x, coords.y) - vector2(spot.x, spot.y)) < 0.1 then
            break
        end

        Wait(0)
    end

    ClearPedTasks(ped)

    if run.aborted then
        return false
    end

    z = GetEntityCoords(ped).z
    SetEntityCoordsNoOffset(ped, spot.x, spot.y, z, false, false, false)
    SetEntityHeading(ped, heading)

    run.spot = vector3(spot.x, spot.y, z)
    run.point = vector3(run.lock.x, run.lock.y, z + offset.z)

    return true
end

local function playClip(ped, clip, flags, blendIn)
    TaskPlayAnim(ped, RAM.dict, clip, blendIn or BLEND, -BLEND, -1, flags, 0.0, false, false, false)
end

local function playThrough(run, clip, onImpact, blendIn)
    local ped = CPlayer().Ped
    playClip(ped, clip, rageE.AF.HOLD_LAST_FRAME, blendIn)

    local startedAt = GetGameTimer()
    local duration = math.max(GetAnimDuration(RAM.dict, clip) * 1000.0, 1.0)
    local impactAt = RAM.impactTime * 1000.0
    local impacted = onImpact == nil

    while run.aborted ~= 'lost' do
        local elapsed = GetGameTimer() - startedAt
        local phase = elapsed / duration

        if not impacted and elapsed >= impactAt then
            impacted = true
            onImpact()
        end

        if phase >= CLIP_END then
            break
        end

        Wait(0)
    end
end

local function playSwing(run)
    if run.aborted ~= 'lost' then
        playClip(CPlayer().Ped, RAM.clips.swing, rageE.AF.LOOPING, PUNCH_BLEND)
    end
end

local function runFrames(run)
    m:Thread(function()
        while running == run do
            local ped = CPlayer().Ped

            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)

            for i = 1, #LOOK_CONTROLS do
                EnableControlAction(0, LOOK_CONTROLS[i], true)
            end

            pauseMenu.CaptureMenuKeys()

            if run.result then
                for dir, controls in pairs(DIRECTION_CONTROLS) do
                    for i = 1, #controls do
                        if IsDisabledControlJustPressed(0, controls[i]) then
                            ui.vueUi:SendMessage({ action = 'door_breach_input', key = dir })
                            break
                        end
                    end
                end

                for i = 1, #HIT_CONTROLS do
                    if IsDisabledControlJustPressed(0, HIT_CONTROLS[i]) then
                        ui.vueUi:SendMessage({ action = 'door_breach_input', key = 'hit' })
                        break
                    end
                end
            end

            if not run.aborted and IsDisabledControlJustReleased(0, INPUT_CANCEL) then
                run.aborted = 'cancel'
            end

            local player = CPlayer()
            if run.aborted ~= 'lost' and (player.Dead or IsPedRagdoll(ped) or (run.spot and #(GetEntityCoords(ped) - run.spot) > MAX_DRIFT)) then
                run.aborted = 'lost'
            end

            if run.aborted and run.result then
                run.result:resolve(nil)
                run.result = nil
            end

            if run.aborted == 'lost' then
                return
            end

            Wait(0)
        end
    end)
end

local function stageHints(mode)
    local hints = { { i18n('cancel'), INPUT_CANCEL } }

    if mode == 'arrows' then
        hints[2] = { i18n('doors_breach_hint_arrows'), { keys = { { key = 'ArrowUp', pad = 'dpad_up' }, { key = 'ArrowRight', pad = 'dpad_right' }, { key = 'ArrowDown', pad = 'dpad_down' }, { key = 'ArrowLeft', pad = 'dpad_left' } }, sep = '/' } }
    else
        hints[2] = { i18n('doors_breach_hint_hit'), { mouse = 'left', pad = 'rt' } }
    end

    return hints
end

local function playStage(run, stage, hints)
    local stages = CFG.Breach.Stages
    local mode = stages[stage]
    local result = promise.new()

    round = round + 1
    run.result = result

    hints:Set(stageHints(mode)):Show()
    setInterface({
        visible = true,
        round = round,
        mode = mode,
        stage = stage,
        stages = #stages,
        arrows = CFG.Breach.Arrows,
        circle = CFG.Breach.Circle
    })

    return Citizen.Await(result)
end

local function measureFall(run)
    if run.kind ~= 'door' then
        return nil
    end

    local _, door = resolveDoor(run.id)
    if not door then
        return nil
    end

    local leaves = {}
    local objects = { door.object, door.secondaryObject }
    local fallTowards = -run.away

    for i = 1, #objects do
        local entity = m.GetDoorObject(objects[i])
        if not entity then
            return nil
        end

        local fwd, right, up, pos = GetEntityMatrix(entity)
        local side = fwd.x * fallTowards.x + fwd.y * fallTowards.y >= 0.0 and 1 or -1

        leaves[i] = { pos = pack(pos), fwd = pack(fwd), right = pack(right), up = pack(up), side = side }
    end

    return { leaves = leaves }
end

local function punch(run, strength, onImpact)
    playThrough(run, RAM.clips.punch, function()
        playHitFx(run.kind, run.id, run.point, strength)

        if onImpact then
            onImpact()
        end
    end, PUNCH_BLEND)
end

local function breach(target, session)
    if running then
        return false
    end

    local lock, away = measureTarget(target.kind, target.id, target.coords)
    if not lock then
        GAME.Notification(i18n('doors_breach_too_far'))
        return false
    end

    local err = emitServerAwait('breach:begin', target.kind, target.id)
    if err then
        GAME.Notification(i18n(err))
        return false
    end

    local run = { kind = target.kind, id = target.id, lock = lock, away = away }
    running = run

    local hints = ui.Hints.New()
    local broken = false

    session.context.onCancel = function()
        run.aborted = 'lost'
    end

    if takePlace(run) then
        local freeAnimDict = GAME.RequestAnimDict(RAM.dict)

        StopAnimTask(CPlayer().Ped, RAM.dict, RAM.clips.carry, BLEND)

        ui.vueUi:Focus(false, true)
        runFrames(run)

        playThrough(run, RAM.clips.readyIn)
        playSwing(run)

        local stage = 1

        while stage and stage <= #CFG.Breach.Stages and not run.aborted do
            local won = playStage(run, stage, hints)

            setInterface({ visible = false })

            if won == nil or run.aborted then
                break
            end

            local nextStage = nil
            punch(run, won and 2 or 1, function()
                m:EmitServerCb('breach:stage', function(answer)
                    nextStage = answer or false
                end, won)
            end)
            playSwing(run)

            while nextStage == nil and not run.aborted do
                Wait(0)
            end

            if not won then
                GAME.Notification(i18n('doors_breach_weak_hit'))
            end

            stage = nextStage or nil
        end

        if stage and stage > #CFG.Breach.Stages and not run.aborted then
            hints:Set({ { i18n('cancel'), INPUT_CANCEL } }):Show()

            punch(run, 2)

            local finished = nil
            if not run.aborted then
                punch(run, 3, function()
                    m:EmitServerCb('breach:finish', function(ok)
                        finished = ok == true
                    end, measureFall(run))
                end)
            end

            local timeout = GetGameTimer() + FINISH_TIMEOUT
            while finished == nil and GetGameTimer() < timeout and run.aborted ~= 'lost' do
                Wait(0)
            end

            broken = finished == true
        end

        setInterface({ visible = false })
        ui.vueUi:Unfocus()
        hints:Destroy()

        if not broken then
            m:EmitServer('breach:cancel')
        end

        if run.aborted ~= 'lost' then
            playThrough(run, RAM.clips.readyOut, nil, PUNCH_BLEND)

            StopAnimTask(CPlayer().Ped, RAM.dict, RAM.clips.readyOut, BLEND)
        else
            ClearPedTasks(CPlayer().Ped)
        end

        freeAnimDict()
    else
        m:EmitServer('breach:cancel')
        hints:Destroy()
    end

    running = nil

    if run.aborted == 'lost' then
        local inventory = Modules.Get('inventory')
        if inventory then
            inventory.CancelHandling()
        end

        return false
    end

    if broken and target.kind ~= 'door' then
        GAME.Notification(i18n('ram_success'))
    end

    return false
end

m:OnStart(function()
    local inventory = Modules.Get('inventory')
    if not inventory then
        return
    end

    inventory.RegisterHandContext('ram', function()
        return {
            label = i18n('doors_breach'),
            targets = collectTargets,
            distance = CFG.Breach.Distance,
            hold = { dict = RAM.dict, clip = RAM.clips.carry },
            blockControls = CARRY_BLOCKED_CONTROLS,
            keepsEscape = true,
            onInteract = breach
        }
    end)
end)
