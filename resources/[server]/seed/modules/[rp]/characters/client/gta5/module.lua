--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")

local environment = Modules.Get("environment")

local ui = Modules.Get("ui")

m.CharactersInit = false
m.Characters = {}
m.PedSlots = {}
m.characterSelectorActive = false
m.RestorableCharacters = {}

function m.IsPlayableCharacter(character)
    return character ~= nil and character.wipe_at == nil and character.wipeAt == nil
end

function m.GetPlayableCharacter(slotId)
    local character = m.Characters[slotId]
    return m.IsPlayableCharacter(character) and character or nil
end

function m.SetInterfaceVisible(interfaceId, visible)
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = interfaceId, data = { visible = visible } })
end

function m.RegisterUiReceivers(receivers)
    ui:On("ready", function()
        ui.vueUi:on("message", function(data, cb)
            local receiver = receivers[data.action]
            if receiver then
                receiver(data, cb)
            end
        end)
    end)
end

local PAN_TIME_CONSTANTS <const> = 4
local SKIN_CAM_SIDE_OFFSET <const> = 0.16

local skinCam = nil
local skinCamHints = nil

if MATCH_PROJECT('rp:ninja') then
    m.CharacterEditorCoords = vec4(-761.083, -1787.064, 551.559, 182.434)
elseif MAP == 'london' then
    m.CharacterEditorCoords = vec4(853.234, 773.936, 5.439, 198.156)
else
    m.CharacterEditorCoords = vec4(137.716, 468.011, 280.463, 334.338)
end

function m.PlacePlayerAtEditor()
    local ped = PlayerPedId()

    GAME.Teleport(ped, m.CharacterEditorCoords.xyz)
    SetEntityHeading(ped, m.CharacterEditorCoords.w)
    ClearPedTasksImmediately(ped)
end

function m.CreateSkinCam(zoom, offset)
    if skinCam then
        m.DeleteSkinCam()
    end

    skinCam, skinCamHints = GAME.CreateRotatingEntityCamera(CPlayer().Ped, {
        zOffset = offset,
        distFromEntity = zoom,
        maxDist = zoom,
        headingOffset = math.deg(math.atan(SKIN_CAM_SIDE_OFFSET)),
        sideOffset = SKIN_CAM_SIDE_OFFSET,
        followPlayer = true,
        autoRender = false,
        avoidObstacles = true
    })

    SetCamActive(skinCam, true)
    RenderScriptCams(true, false, 0, true, true)
end

function m.UpdateSkinCam(zoom, offset, panMs, facing, sideOffset)
    local side <const> = facing and 0.0 or sideOffset or SKIN_CAM_SIDE_OFFSET

    GAME.SetRotatingEntityCameraTarget(nil, offset, zoom, math.deg(math.atan(side)), panMs and panMs / 1000.0 / PAN_TIME_CONSTANTS or nil, nil, side)
end

function m.HideSkinCamHints()
    skinCamHints:Visible(false)
end

function m.DeleteSkinCam(smooth)
    local cam <const> = skinCam
    skinCam, skinCamHints = nil, nil

    if smooth then
        GAME.DestroyCamSmooth(cam)
        return
    end

    RenderScriptCams(false, false, 0, true, true)
    GAME.DestroyCam(cam)
end

local stopPlayerIdleShopAnim = nil
function m.StartIdle()
    if stopPlayerIdleShopAnim then
        stopPlayerIdleShopAnim()
        stopPlayerIdleShopAnim = nil
    end
end

function m.StartEditorIdle()
    if stopPlayerIdleShopAnim then
        stopPlayerIdleShopAnim()
    end
    stopPlayerIdleShopAnim = GAME.ForcePlayerPedIdleShopAnim()
end

local SELECTION_TRANSITION_MS = 750
local SELECTION_MOVE_SPEED = 9.0
local SELECTION_REDIRECT_BLEND = 0.3
local SELECTION_ARC_SAMPLES = 40
local SELECTION_OVERVIEW_PITCH = -12.0
local SELECTION_SETTLE_FROM = 0.85

local CREATION_MODEL = `mp_m_freemode_01`

local selectionCam = nil
local selectionPosIndex = nil
local selectionPeds = {}
local selectionTransitionEnd = 0
local pendingSelectionMove = nil
local selectionMove = nil

local function waitFor(isDone, maxTries)
    local tries = 0

    while not isDone() and tries < maxTries do
        Wait(10)
        tries = tries + 1
    end
end

function m.SetupSelectionScene()
    local scene = m:CFG().SelectionScene

    for _, ipl in ipairs(scene.instanceIpls) do
        RequestIpl(ipl)
        waitFor(function()
            return IsIplActive(ipl)
        end, 100)
    end

    local centre, radius = vec3(0.0, 0.0, 0.0), 0.0
    for _, pos in ipairs(scene.positions) do
        centre = centre + pos.ped.xyz / #scene.positions
    end

    for _, pos in ipairs(scene.positions) do
        radius = math.max(radius, #(pos.ped.xyz - centre))
    end

    NewLoadSceneStartSphere(centre.x, centre.y, centre.z, radius + 20.0, 0)
    waitFor(IsNewLoadSceneLoaded, 300)
end

local function attachSelectionProp(ped, prop)
    local object = GAME.SpawnObject(prop.model, GetEntityCoords(ped), false, false, true, true)
    AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, prop.bone), prop.offset.x, prop.offset.y, prop.offset.z, prop.rotation.x, prop.rotation.y, prop.rotation.z, false, false, false, false, rageE.EulerRotOrder.XZY, true)

    return object
end

local function deleteSelectionPed(entry)
    if entry.prop then
        GAME.DeleteEntity(entry.prop)
    end

    GAME.DeleteEntity(entry.ped)
end

function m.SpawnSelectionPed(slotId, posIndex, character, pedModel)
    local pos = m:CFG().SelectionScene.positions[posIndex]
    if not pos then
        return
    end

    if selectionPeds[slotId] then
        deleteSelectionPed(selectionPeds[slotId])
    end

    local skin = character and character.skin
    local ped = GAME.SpawnPed(skin and skin.model or pedModel or CREATION_MODEL, pos.ped.xyz, pos.ped.w, false, true)

    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)

    if skin then
        GTA5.ApplyPedSkin(ped, skin)
    else
        SetPedDefaultComponentVariation(ped)
    end

    local isHuman <const> = IsPedHuman(ped)

    if isHuman and pos.clipset then
        local freeAnimDict = SEED.RequestAnimDict(pos.clipset.dict)
        TaskPlayAnim(ped, pos.clipset.dict, pos.clipset.anim, 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE, 0.0, false, false, false)
        freeAnimDict()
    end

    selectionPeds[slotId] = { ped = ped, prop = isHuman and pos.prop and attachSelectionProp(ped, pos.prop) or nil }
end

function m.GetSelectionPed(slotId)
    return selectionPeds[slotId] and selectionPeds[slotId].ped
end

function m.SetSelectionPedVisible(slotId, visible)
    local entry = selectionPeds[slotId]
    if not entry then
        return
    end

    SetEntityVisible(entry.ped, visible, false)

    if entry.prop then
        SetEntityVisible(entry.prop, visible, false)
    end
end

function m.DeleteSelectionPeds()
    for _, entry in pairs(selectionPeds) do
        deleteSelectionPed(entry)
    end

    table.wipe(selectionPeds)
end

function m.HideSelectionPlayer()
    local ped = PlayerPedId()

    GAME.Teleport(ped, m:CFG().SelectionScene.positions[1].ped.xyz)
    GAME.FreezePlayer(true, true)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
end

function m.ShowSelectionPlayer()
    local ped = PlayerPedId()

    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
end

function m.Smoothstep(t)
    return t * t * (3.0 - 2.0 * t)
end

local smoothstep = m.Smoothstep

local function wrapAngle(angle)
    return (angle + 180.0) % 360.0 - 180.0
end

local function selectionEase(t)
    return (1.0 - 2.0 ^ (-10.0 * t ^ 1.3)) / (1.0 - 2.0 ^ -10.0)
end

local function getSelectionCurve(scene, a, b)
    return scene.camCurves[("%d-%d"):format(math.min(a, b), math.max(a, b))]
end

local function placeSelectionCam(cam, pos)
    SetCamCoord(cam, pos.cam.x, pos.cam.y, pos.cam.z)
    SetCamRot(cam, pos.camRot.x, pos.camRot.y, pos.camRot.z, rageE.EulerRotOrder.YXZ)
end

local function destroySelectionCam(cam)
    if DoesCamExist(cam) then
        DestroyCam(cam, false)
    end
end

local function buildSelectionSegment(fromPos, toPos, curve, reversed)
    local samples, lengths = { fromPos.cam }, { 0.0 }
    for s = 1, SELECTION_ARC_SAMPLES do
        local t = s / SELECTION_ARC_SAMPLES
        local p = fromPos.cam * ((1.0 - t) ^ 2) + curve.control * (2.0 * (1.0 - t) * t) + toPos.cam * (t * t)
        lengths[s + 1] = lengths[s] + #(p - samples[s])
        samples[s + 1] = p
    end

    local length = math.max(lengths[#samples], 0.001)
    local yawGap = wrapAngle(toPos.camRot.z - fromPos.camRot.z)

    local lowPos, highPos = reversed and toPos or fromPos, reversed and fromPos or toPos
    local pathYaws, lowYaw, highYaw
    if curve.turnUntil then
        pathYaws = {}
        for k = 1, #samples - 1 do
            local dir = (samples[k + 1] - samples[k]) * (reversed and -1.0 or 1.0)
            local yaw = math.deg(math.atan(-dir.x, dir.y))
            pathYaws[k] = k == 1 and yaw or pathYaws[k - 1] + wrapAngle(yaw - pathYaws[k - 1])
        end

        local lowRef, highRef = pathYaws[reversed and #pathYaws or 1], pathYaws[reversed and 1 or #pathYaws]
        lowYaw = lowRef + wrapAngle(lowPos.camRot.z - lowRef)
        highYaw = highRef + wrapAngle(highPos.camRot.z - highRef)
    end

    local function place(e)
        local at = e * length

        local i = 1
        while i < #samples - 1 and lengths[i + 1] < at do
            i = i + 1
        end

        local along = (at - lengths[i]) / math.max(lengths[i + 1] - lengths[i], 0.0001)
        local coords = samples[i] + (samples[i + 1] - samples[i]) * along

        local overview = math.sin(math.pi * e)
        local pitch, yaw

        if pathYaws then
            local f = reversed and 1.0 - e or e
            local low = 1.0 - smoothstep(math.min(f / curve.turnUntil, 1.0))
            local high = smoothstep(math.max((f - SELECTION_SETTLE_FROM) / (1.0 - SELECTION_SETTLE_FROM), 0.0))
            local pathYaw = pathYaws[i] + (pathYaws[math.min(i + 1, #pathYaws)] - pathYaws[i]) * along

            yaw = pathYaw + (lowYaw - pathYaw) * low + (highYaw - pathYaw) * high
            pitch = lowPos.camRot.x * low + highPos.camRot.x * high
        else
            yaw = fromPos.camRot.z + yawGap * e
            pitch = fromPos.camRot.x + (toPos.camRot.x - fromPos.camRot.x) * e
        end

        return coords, pitch * (1.0 - overview) + SELECTION_OVERVIEW_PITCH * overview, yaw
    end

    return { length = length, samples = samples, lengths = lengths, toPos = toPos, place = place }
end

local function getMoveProgress(move)
    return selectionEase(math.min((GetGameTimer() - move.start) / move.duration, 1.0))
end

local function playSelectionMove(cam, segment, fromIndex, toIndex)
    local move = { segment = segment, fromIndex = fromIndex, toIndex = toIndex, start = GetGameTimer() }
    move.duration = segment.length / SELECTION_MOVE_SPEED * 1000.0

    local function apply(e)
        local coords, pitch, yaw = segment.place(e)
        SetCamCoord(cam, coords.x, coords.y, coords.z)
        SetCamRot(cam, pitch, 0.0, yaw, rageE.EulerRotOrder.YXZ)
    end

    apply(0.0)
    selectionMove = move

    CreateThread(function()
        while DoesCamExist(cam) and selectionMove == move and GetGameTimer() - move.start < move.duration do
            Wait(0)
            apply(getMoveProgress(move))
        end

        if selectionMove ~= move then
            return
        end

        selectionMove = nil

        if DoesCamExist(cam) then
            placeSelectionCam(cam, segment.toPos)
        end
    end)

    return move.duration
end

local function buildSelectionRedirect(scene, posIndex)
    local move = selectionMove
    local coords, pitch, yaw = move.segment.place(getMoveProgress(move))
    local target = scene.positions[posIndex]

    local best, bestAt, bestDistance, bestFrom
    for _, other in ipairs({ move.fromIndex, move.toIndex }) do
        local curve = other ~= posIndex and getSelectionCurve(scene, other, posIndex)
        if curve then
            local segment = buildSelectionSegment(scene.positions[other], target, curve, other > posIndex)
            for s = 1, #segment.samples do
                local distance = #(segment.samples[s] - coords)
                if not bestDistance or distance < bestDistance then
                    best, bestAt, bestDistance, bestFrom = segment, segment.lengths[s] / segment.length, distance, other
                end
            end
        end
    end

    if not best then
        return
    end

    local joinCoords, joinPitch, joinYaw = best.place(bestAt)
    local offset, pitchGap, yawGap = coords - joinCoords, pitch - joinPitch, wrapAngle(yaw - joinYaw)

    local function place(e)
        local c, p, y = best.place(bestAt + (1.0 - bestAt) * e)
        local keep = 1.0 - smoothstep(math.min(e / SELECTION_REDIRECT_BLEND, 1.0))

        return c + offset * keep, p + pitchGap * keep, y + yawGap * keep
    end

    return { length = math.max(best.length * (1.0 - bestAt), 0.001), toPos = target, place = place, fromIndex = bestFrom }
end

function m.MoveSelectionTo(posIndex, animate)
    local scene = m:CFG().SelectionScene
    local pos = scene.positions[posIndex]
    if not pos then
        return
    end

    local redirect = animate and selectionMove and posIndex ~= selectionPosIndex and buildSelectionRedirect(scene, posIndex)
    if redirect then
        SetCamFov(selectionCam, pos.fov)
        selectionTransitionEnd = GetGameTimer() + playSelectionMove(selectionCam, redirect, redirect.fromIndex, posIndex)
        selectionPosIndex = posIndex
        return
    end

    if animate and GetGameTimer() < selectionTransitionEnd then
        pendingSelectionMove = posIndex
        return
    end

    if animate and posIndex == selectionPosIndex then
        return
    end

    local previousCam = selectionCam
    local previousIndex = selectionPosIndex
    local hadCam = previousCam ~= nil and DoesCamExist(previousCam)
    local transitioning = animate and hadCam
    local curve = transitioning and previousIndex and getSelectionCurve(scene, previousIndex, posIndex)
    local transitionMs = SELECTION_TRANSITION_MS

    selectionPosIndex = posIndex

    local newCam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)

    placeSelectionCam(newCam, pos)
    SetCamFov(newCam, pos.fov)

    if curve then
        transitionMs = playSelectionMove(newCam, buildSelectionSegment(scene.positions[previousIndex], pos, curve, previousIndex > posIndex), previousIndex, posIndex)
    end

    if transitioning and not curve then
        SetCamActiveWithInterp(newCam, previousCam, SELECTION_TRANSITION_MS, 1, 1)
    else
        SetCamActive(newCam, true)
    end
    RenderScriptCams(true, false, 0, true, true)

    if hadCam then
        SEED.SetTimeout(transitionMs + 50, function()
            destroySelectionCam(previousCam)
        end)
    end

    selectionCam = newCam

    if not transitioning then
        return
    end

    selectionTransitionEnd = GetGameTimer() + transitionMs
    SEED.SetTimeout(transitionMs, function()
        local pending = pendingSelectionMove
        pendingSelectionMove = nil

        if pending and selectionCam == newCam then
            m.MoveSelectionTo(pending, true)
        end
    end)
end

function m.IsSelectionPositionVisible(posIndex)
    return posIndex == selectionPosIndex or (selectionMove ~= nil and selectionMove.fromIndex == posIndex)
end

function m.ClearSelectionScene()
    m.DeleteSelectionPeds()
    m.ShowSelectionPlayer()
    selectionPosIndex = nil
    selectionTransitionEnd = 0
    pendingSelectionMove = nil
    selectionMove = nil

    if selectionCam then
        destroySelectionCam(selectionCam)
        selectionCam = nil
        RenderScriptCams(false, false, 0, true, true)
    end

    for _, ipl in ipairs(m:CFG().SelectionScene.instanceIpls) do
        RemoveIpl(ipl)
    end

    NewLoadSceneStop()
end

local function forceSelectionDay()
    m:ThreadNow(function()
        while m.characterSelectorActive do
            SetWeatherTypeOvertimePersist("EXTRASUNNY", 0.0)
            environment.OverrideClockTimeNextFrame()
            NetworkOverrideClockTime(12, 0, 0)

            Wait(0)
        end

        environment.SyncWeather()
    end)
end

function m.ShowCharacterSelector(enteredCb, exitingCb)
    if not m.CharactersInit then
        m:EmitServer("getCharacters")

        while not m.CharactersInit do
            Wait(100)
        end
    end

    m.characterSelectorExitingCb = exitingCb

    m.PlacePlayerAtEditor()

    if MATCH_PROJECT('rp:ninja') then
        GAME.FreezePlayer(true, true)
        enteredCb()

        m.characterSelectorActive = true
        m.OpenMainMenu()

        return
    end

    SEED.DoScreenFadeOut(0)

    m.characterSelectorActive = true
    forceSelectionDay()
    m.OpenSelection()

    m:ThreadNow(function()
        m.SetupSelectionScene()
        m.HideSelectionPlayer()
        m.SpawnSelectionPeds()
        m.MoveSelectionTo(1, false)

        Wait(150)

        m.PregenerateHeadshots()
        m.PreviewInitial()

        m.RevealSelection()
        Wait(100)
        SEED.DoScreenFadeIn(400)
        enteredCb()
    end)
end
