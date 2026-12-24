--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')
local CFG = m:CFG()

local Context = m.Context
local Registry = m.core.registry
local Resolve = m.core.resolve
local Validate = m.core.validate
Validate.Own()

local ui = Modules.Get('ui')

local frame = nil

local GetGameTimer, GetNuiCursorPosition = GetGameTimer, GetNuiCursorPosition
local GetEntityBoneIndexByName, GetWorldPositionOfEntityBone = GetEntityBoneIndexByName, GetWorldPositionOfEntityBone
local DisableControlAction, EnableControlAction = DisableControlAction, EnableControlAction
local player = CPlayer()

local REFRESH_MS <const> = 100

local RAY_FLAG <const> = (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4) | (1 << 8)
local RAY_REACH <const> = 45.0

local SEE_THROUGH_MATERIALS <const> = {
    [rageE.MaterialHashes.Default] = true,
    [rageE.MaterialHashes.Leaves] = true,
    [rageE.MaterialHashes.GlassBulletproof] = true
}

local LOCKED_CONTROLS <const> = { 1, 2, 3, 4, 5, 6, 24, 257, 26 }

local MELEE_CONTROLS <const> = {
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_MELEE_ATTACK1,
    rageE.Controls.INPUT_MELEE_ATTACK2
}

local function disableMelee()
    for i = 1, #MELEE_CONTROLS do
        DisableControlAction(0, MELEE_CONTROLS[i], true)
    end
end

local function isMeleeHeld()
    for i = 1, #MELEE_CONTROLS do
        if IsDisabledControlPressed(0, MELEE_CONTROLS[i]) then
            return true
        end
    end

    return false
end

local BUSHES <const> = rageE.MaterialHashes.Bushes
local SEE_THROUGH_RANGE <const> = 3.0
local PED <const>, VEHICLE <const>, OBJECT <const> = 1, 2, 3

local PED_PRIORITY_REACH <const> = 1.5
local PED_PRIORITY_NEAR <const> = 2.0
local PED_PRIORITY_RADIUS <const> = 0.3
local PED_PRIORITY_BONES <const> = {
    rageE.PedBoneTag.SKEL_Head,
    rageE.PedBoneTag.SKEL_Spine2,
    rageE.PedBoneTag.SKEL_Pelvis,
    rageE.PedBoneTag.SKEL_L_Calf,
    rageE.PedBoneTag.SKEL_R_Calf
}

local pedPriorities = {}

local targetActive = false
local hasFocus = false
local isMenuOpen = false
local hovering = false

local hitCoords = nil
local currentEntries = {}
local currentTitle = nil
local currentEntity = 0
local currentBone = nil

local ignoredEntities = {}
local ignoreThisFrame = false
local cursorTakenFrame = -1

local function probe(origin, destination, flag)
    local handle = StartShapeTestLosProbe(origin.x, origin.y, origin.z, destination.x, destination.y, destination.z, flag, 0, 4)
    local status, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(handle)

    while status == 1 do
        Wait(0)
        status, hit, endCoords, _, materialHash, entityHit = GetShapeTestResultIncludingMaterial(handle)
    end

    return hit, endCoords, materialHash, entityHit
end

local function pedBehindObject(origin, direction, hitCoords)
    local length = #direction
    local dx, dy, dz = direction.x / length, direction.y / length, direction.z / length
    local radius2 = PED_PRIORITY_RADIUS * PED_PRIORITY_RADIUS
    local closestPed, closestPoint, closestAlong = nil, nil, #(hitCoords - origin) + PED_PRIORITY_REACH

    for i = 1, #pedPriorities do
        local peds = pedPriorities[i]()

        for j = 1, #peds do
            local ped = peds[j]

            if DoesEntityExist(ped) and #(GetEntityCoords(ped) - hitCoords) <= PED_PRIORITY_NEAR then
                for k = 1, #PED_PRIORITY_BONES do
                    local point = GetPedBoneCoords(ped, PED_PRIORITY_BONES[k], 0.0, 0.0, 0.0)
                    local px, py, pz = point.x - origin.x, point.y - origin.y, point.z - origin.z
                    local along = px * dx + py * dy + pz * dz

                    if along > 0.0 and along <= closestAlong then
                        local cx, cy, cz = dx * along - px, dy * along - py, dz * along - pz

                        if cx * cx + cy * cy + cz * cz <= radius2 then
                            closestPed, closestPoint, closestAlong = ped, point, along
                        end
                    end
                end
            end
        end
    end

    return closestPed, closestPoint
end

local function probeBehind(origin, destination, flag, hit, endCoords, materialHash, entityHit)
    local hitBehind, coordsBehind, materialBehind, entityBehind = probe(origin, destination, flag)

    if hitBehind then
        return hitBehind, coordsBehind, materialBehind, entityBehind
    end

    return hit, endCoords, materialHash, entityHit
end

local function raycastCamera(screenX, screenY)
    local playerCoords = GetEntityCoords(player.Ped)
    local screenW, screenH = GetActiveScreenResolution()

    if not screenW or not screenH or screenW <= 0 or screenH <= 0 then
        return playerCoords, math.huge, 0, 0
    end

    if not screenX then
        local cursorX, cursorY = GetNuiCursorPosition()
        screenX, screenY = cursorX / screenW, cursorY / screenH
    end

    local origin, normal = GetWorldCoordFromScreenCoord(screenX, screenY)

    if not origin or not normal then
        return playerCoords, math.huge, 0, 0
    end

    local destination = origin + normal * RAY_REACH
    local flag = RAY_FLAG
    local hit, endCoords, materialHash, entityHit = probe(origin, destination, flag)

    if hit and ignoredEntities[entityHit] then
        return endCoords, #(playerCoords - endCoords), 0, 0
    end

    local distance = #(playerCoords - endCoords)

    if flag & 1 > 0 and SEE_THROUGH_MATERIALS[materialHash & 0xFFFFFFFF] and distance < SEE_THROUGH_RANGE then
        flag = flag & ~1
        hit, endCoords, materialHash, entityHit = probeBehind(origin, destination, flag, hit, endCoords, materialHash, entityHit)
        distance = #(playerCoords - endCoords)
    end

    if flag & 256 > 0 and materialHash == BUSHES and distance < SEE_THROUGH_RANGE then
        flag = flag & ~256
        hit, endCoords, materialHash, entityHit = probeBehind(origin, destination, flag, hit, endCoords, materialHash, entityHit)
        distance = #(playerCoords - endCoords)
    end

    if hit then
        local entityType = GetEntityType(entityHit)

        if entityType == OBJECT and #pedPriorities > 0 then
            local ped, point = pedBehindObject(origin, normal, endCoords)

            if ped then
                return point, #(playerCoords - point), ped, PED
            end
        end

        if entityType ~= 0 then
            return endCoords, distance, entityHit, entityType
        end
    end

    return endCoords, distance, 0, 0
end

local found, aimed = {}, {}

local boneNames, boneIndexes = {}, {}
local foundEntity, foundModel, foundVersion = nil, nil, -1

local function wipe(list)
    for i = #list, 1, -1 do
        list[i] = nil
    end
end

local function bySeq(a, b)
    return a.seq < b.seq
end

local function collect(entity, entityType, model)
    local version = Registry.version

    if entity == foundEntity and model == foundModel and version == foundVersion then
        return
    end

    foundEntity, foundModel, foundVersion = entity, model, version
    Registry.Collect(entity, entityType, model, entityType == PED and IsPedAPlayer(entity), found)

    wipe(boneNames)

    for name in pairs(boneIndexes) do
        boneIndexes[name] = nil
    end

    for i = 1, #found do
        local bones = found[i].bones

        if bones then
            for name in pairs(bones) do
                if not boneIndexes[name] then
                    local index = GetEntityBoneIndexByName(entity, name)

                    boneIndexes[name] = index

                    if index ~= -1 then
                        boneNames[#boneNames + 1] = name
                    end
                end
            end
        end
    end
end

local function closestBone(entity, coords)
    local closestName, closestDistance = nil, math.huge

    for i = 1, #boneNames do
        local name = boneNames[i]
        local distance = #(coords - GetWorldPositionOfEntityBone(entity, boneIndexes[name]))

        if distance < closestDistance then
            closestName, closestDistance = name, distance
        end
    end

    return closestName
end

local function gather(entity, entityType, coords)
    wipe(aimed)

    local bone, aimEntity = nil, 0

    if entity ~= 0 then
        collect(entity, entityType, GetEntityModel(entity))
        bone = closestBone(entity, coords)

        for i = 1, #found do
            if found[i].mode ~= 'prompt' then
                aimed[#aimed + 1] = found[i]
                aimEntity = entity
            end
        end
    end

    local zones = Registry.Zones()
    local zoneCount = 0

    if #zones > 0 then
        local x, y, z = coords.x, coords.y, coords.z

        for i = 1, #zones do
            local zone = zones[i]

            if zone.mode ~= 'prompt' and not zone.paused then
                local shape = zone.shape

                if shape.test(shape, x, y, z) then
                    aimed[#aimed + 1] = zone
                    zoneCount = zoneCount + 1
                end
            end
        end
    end

    if zoneCount > 0 and aimEntity ~= 0 then
        table.sort(aimed, bySeq)
    end

    return aimed, bone, aimEntity
end

local function makeContext(entity, coords, distance, bone)
    return Context.New({
        entity = entity,
        coords = coords,
        distance = distance,
        bone = bone,
        isSelf = entity ~= 0 and entity == player.Ped
    })
end

local function sameTargets(a, b)
    if #a ~= #b then
        return false
    end

    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end

    return true
end

local function sameEntries(a, b)
    if #a ~= #b then
        return false
    end

    for i = 1, #a do
        local x, y = a[i], b[i]

        if x.level ~= y.level or x.label ~= y.label or x.icon ~= y.icon or x.locked ~= y.locked or x.reason ~= y.reason then
            return false
        end
    end

    return true
end

local function dimEntity(entity, on)
    if entity ~= 0 then
        if on then
            SetEntityAlpha(entity, 204, false)
        else
            ResetEntityAlpha(entity)
        end
    end

    SetMouseCursorStyle(on and 5 or 1)
end

local function sendEntries(entries, title)
    local data = {}

    for i = 1, #entries do
        local entry = entries[i]

        data[i] = {
            icon = entry.icon,
            label = entry.label,
            level = entry.level,
            disabled = entry.locked or nil,
            reason = entry.reason
        }
    end

    if title and data[1] then
        data[1].title = title
    end

    frame:SendMessage({ response = 'validTarget', data = data })
end

local function mousePosition()
    local x, y = GetNuiCursorPosition()

    return { x = x, y = y }
end

local function openMenu(coords)
    if not targetActive or hasFocus then
        return
    end

    hitCoords = coords

    frame:SendMessage({ response = 'clickTarget', mousePosition = mousePosition() })

    if #currentEntries > 1 then
        frame:Focus(true, true, 'target')
        hasFocus, isMenuOpen = true, true
    end
end

local function leave()
    hovering, hasFocus, isMenuOpen = false, false, false
    currentEntries, currentEntity, currentBone = {}, 0, nil

    frame:Unfocus('target')
    frame:SendMessage({ response = 'leftTarget' })
end

local function hover(entity, entityType, coords, distance)
    local targets, bone, aimEntity = gather(entity, entityType, coords)

    if #targets == 0 then
        return
    end

    local entries, title = Resolve.Run(targets, makeContext(entity, coords, distance, bone))

    if #entries == 0 then
        return
    end

    local aimedTargets = table.clone(targets)
    local shown = entries
    local version = Registry.version
    local nextRefresh = GetGameTimer() + REFRESH_MS

    hovering = true
    currentEntries, currentTitle, currentEntity, currentBone = entries, title, aimEntity, bone
    sendEntries(entries, title)
    dimEntity(aimEntity, true)

    while targetActive and hovering do
        if not isMenuOpen then
            local coords2, distance2, entity2, type2 = raycastCamera()
            local targets2, bone2, aimEntity2 = gather(entity2, type2, coords2)

            if m.IsPaused() or aimEntity2 ~= aimEntity or bone2 ~= bone or not sameTargets(targets2, aimedTargets) then
                break
            end

            local now = GetGameTimer()

            if now >= nextRefresh or Registry.version ~= version then
                nextRefresh, version = now + REFRESH_MS, Registry.version

                local entries2, title2 = Resolve.Run(targets2, makeContext(entity2, coords2, distance2, bone2))

                if #entries2 == 0 then
                    break
                end

                if not sameEntries(entries2, shown) then
                    shown, currentEntries, currentTitle = entries2, entries2, title2
                    sendEntries(entries2, title2)
                end
            end

            if not hasFocus and IsDisabledControlPressed(0, CFG.MenuControlKey) then
                openMenu(coords2)
                dimEntity(aimEntity, false)
            end
        end

        Wait(0)
    end

    leave()
    dimEntity(aimEntity, false)
end

local function disable(force)
    if not targetActive then
        return
    end

    if hasFocus and not force then
        return
    end

    Wait(100)
    targetActive, hovering, hasFocus, isMenuOpen = false, false, false, false

    frame:Unfocus('target')
    frame:SendMessage({ response = 'closeTarget' })
end

local function enable(withMenu)
    if m.IsPaused() or hovering or targetActive then
        return
    end

    targetActive = true

    SetCursorLocation(0.5, 0.5)

    frame:SendMessage({ response = 'openTarget' })

    if withMenu then
        sendEntries(currentEntries, currentTitle)
        frame:SendMessage({ response = 'clickTarget', mousePosition = mousePosition() })
        frame:Focus(true, true, 'target')
        hasFocus, isMenuOpen = true, true
    end

    m:ThreadNow(function()
        local sentX, sentY = nil, nil
        local cursorMessage = { response = 'cursorPosition', x = 0, y = 0 }

        repeat
            SetPauseMenuActive(false)
            EnableControlAction(0, 30, true)
            EnableControlAction(0, 31, true)

            if not hasFocus then
                EnableControlAction(0, 1, true)
                EnableControlAction(0, 2, true)
            end

            if isMenuOpen then
                sentX = nil
            elseif cursorTakenFrame >= GetFrameCount() - 1 then
                sentX = nil
            else
                SetMouseCursorActiveThisFrame()

                local cursorX, cursorY = GetNuiCursorPosition()

                if cursorX ~= sentX or cursorY ~= sentY then
                    sentX, sentY = cursorX, cursorY

                    cursorMessage.x, cursorMessage.y = cursorX + 5, cursorY + 20
                    frame:SendMessage(cursorMessage)
                end
            end

            for i = 1, #LOCKED_CONTROLS do
                DisableControlAction(0, LOCKED_CONTROLS[i], true)
            end

            disableMelee()

            if isMenuOpen and not IsUsingKeyboard(0) then
                GAME.KeepPadForMovingOnly()
            end

            Wait(0)
        until not targetActive

        repeat
            disableMelee()
            Wait(0)
        until not isMeleeHeld()
    end)

    while targetActive do
        if not isMenuOpen then
            local coords, distance, entity, entityType = raycastCamera()

            if not ignoreThisFrame and distance <= CFG.AimDistance and (entityType > 0 or #Registry.Zones() > 0) then
                hover(entity, entityType, coords, distance)
            end
        end

        ignoreThisFrame = false
        Wait(100)
    end

    disable(false)
end

local function closestToPlayer(entity)
    local playerCoords = player.Coords
    local entityCoords = GetEntityCoords(entity)
    local entityType = GetEntityType(entity)
    local flag = entityType == PED and 4 or entityType == VEHICLE and 2 or 1 | 16

    local handle = StartShapeTestLosProbe(playerCoords.x, playerCoords.y, playerCoords.z, entityCoords.x, entityCoords.y, entityCoords.z, flag, player.Ped, 7)
    local status, hit, endCoords, _, entityHit = GetShapeTestResult(handle)

    while status == 1 do
        Wait(0)
        status, hit, endCoords, _, entityHit = GetShapeTestResult(handle)
    end

    local distance = #(playerCoords - entityCoords)

    if hit and entityHit == entity then
        local probed = #(playerCoords - endCoords)

        if probed < distance then
            return endCoords, probed
        end
    end

    return entityCoords, distance
end

local function selectEntry(id)
    local entry, entity, bone, coords = currentEntries[id], currentEntity, currentBone, hitCoords

    Wait(100)
    targetActive, hovering, hasFocus, isMenuOpen = false, false, false, false
    frame:Unfocus('target')

    if not entry or entry.locked then
        return
    end

    local distance = coords and #(player.Coords - coords) or 0.0

    if entity ~= 0 and DoesEntityExist(entity) then
        local _, closest = closestToPlayer(entity)
        distance = closest
    end

    if distance > entry.distance then
        GAME.Notification(i18n('too_far'))
        return
    end

    entry.option:Select(makeContext(entity, coords, distance, bone))
end

m:OnStart(function()
    while not ui.IsReady() or not ui.vueUi do
        Wait(0)
    end

    frame = ui.vueUi

    frame:on('message', function(message, cb)
        if message.action == 'leftTarget' then
            cb('ok')
            disable(true)
        elseif message.action == 'selectTarget' then
            cb('ok')
            selectEntry(tonumber(message.id) or message.id)
        end
    end)
end)

GAME.GetControl('focus_cursor'):on('pressed', function()
    enable(false)
end):on('released', function()
    disable(false)
end)

function m.IsActive()
    return targetActive
end

function m.Close()
    disable(true)
end

function m.Ignore(entity)
    ignoredEntities[entity] = true

    GAME.TrackEntityDeletion(entity, function()
        ignoredEntities[entity] = nil
    end)
end

function m.PreferPeds(provider)
    Validate.Type(provider, 'function', 'PreferPeds: provider')
    pedPriorities[#pedPriorities + 1] = provider
end

function m.IgnoreThisFrame()
    ignoreThisFrame = true
    cursorTakenFrame = GetFrameCount()
end

function m.OpenMenu(entries, title, entity, coords)
    currentEntries, currentTitle, currentEntity, currentBone, hitCoords = entries, title, entity, nil, coords

    m:ThreadNow(function()
        enable(true)
    end)
end

m.core.eye = { Raycast = raycastCamera, Gather = gather, MakeContext = makeContext }
