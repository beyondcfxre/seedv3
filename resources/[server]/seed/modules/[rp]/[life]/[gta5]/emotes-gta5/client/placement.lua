--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')

local rageMenu = Modules.Get('rage-menu')

local pauseMenu = Modules.Get('pausemenu')

local ANCHORS_KVP_KEY <const> = 'emote_anchors'
local MAX_ANCHORS <const> = 40
local ANCHOR_MERGE_DISTANCE <const> = 0.25
local ANCHOR_DRAW_DISTANCE <const> = 25.0
local SNAP_SCREEN_RADIUS <const> = 0.05
local SNAP_RELEASE_RADIUS <const> = 0.09
local ANCHOR_SPHERE_SIZE <const> = 0.12
local ANCHOR_SNAPPED_SIZE <const> = 0.14
local ANCHOR_SPHERE_ALPHA <const> = 200
local ANCHOR_LIGHT_RANGE <const> = 1.0
local ANCHOR_LIGHT_INTENSITY <const> = 0.5
local MAX_GIZMO_DISTANCE <const> = 1.0

local PROMPT_TEXT <const> = i18n("emotes_place_prompt")
local PROMPT_DISTANCE <const> = 2.0
local PROMPT_HINT_DISTANCE <const> = 3.5
local PROMPT_HEIGHT <const> = 0.5
local WORLD_SCAN_RANGE <const> = 8.0
local WORLD_SCAN_DELAY <const> = 500
local ALREADY_PLACED_DISTANCE <const> = 0.6

local PLACE_RANGE <const> = 15.0
local RAY_DISTANCE <const> = 30.0
local RAY_FLAGS <const> = 1 | 16
local MAP_FLAG <const> = 1
local RAY_OPTIONS <const> = 4
local PED_ORIGIN_HEIGHT <const> = 1.0
local MIN_GROUND_NORMAL_Z <const> = 0.7
local HEADROOM <const> = 1.6
local VERDICT_EPSILON <const> = 0.01
local VERDICT_PLAYER_EPSILON <const> = 0.5

local PREVIEW_FOLLOW_RATE <const> = 25.0
local PREVIEW_JUMP_DISTANCE <const> = 3.0
local PREVIEW_MISS_GRACE <const> = 200

local ROTATION_STEP <const> = 10.0
local ROTATION_STEP_PRECISE <const> = 1.0
local HEIGHT_STEP <const> = 0.05
local HEIGHT_STEP_PRECISE <const> = 0.01
local MIN_HEIGHT <const> = -0.5
local MAX_HEIGHT <const> = 1.5

local PREVIEW_BLEND <const> = 8.0
local PREVIEW_ALPHA <const> = 200
local PREVIEW_POSE_DELAY <const> = 250
local CROSSHAIR_SIZE <const> = 0.014

local AIM_SPHERE_SIZE <const> = 0.12
local AIM_SPHERE_ALPHA <const> = 170
local AIM_LIGHT_RANGE <const> = 1.4
local AIM_LIGHT_INTENSITY <const> = 0.8

local GIZMO_PROXY_MODEL <const> = `prop_beachball_02`
local GIZMO_BLOCKED_CONTROLS <const> = {
    rageE.Controls.INPUT_SPRINT, rageE.Controls.INPUT_JUMP, rageE.Controls.INPUT_ENTER, rageE.Controls.INPUT_COVER,
    rageE.Controls.INPUT_MOVE_LR, rageE.Controls.INPUT_MOVE_UD, rageE.Controls.INPUT_MOVE_UP_ONLY, rageE.Controls.INPUT_MOVE_DOWN_ONLY,
    rageE.Controls.INPUT_MOVE_LEFT_ONLY, rageE.Controls.INPUT_MOVE_RIGHT_ONLY, rageE.Controls.INPUT_DUCK,
    rageE.Controls.INPUT_WEAPON_WHEEL_NEXT, rageE.Controls.INPUT_WEAPON_WHEEL_PREV,
    rageE.Controls.INPUT_SELECT_NEXT_WEAPON, rageE.Controls.INPUT_SELECT_PREV_WEAPON
}
local FROZEN_GRACE_DELAY <const> = 1500
local FROZEN_POLL_DELAY <const> = 250

local MARKER_SPHERE <const> = 28
local COLOR_OK <const> = { 60, 255, 90 }
local COLOR_KO <const> = { 255, 50, 50 }
local COLOR_ANCHOR <const> = { 255, 255, 255 }

local DELETE_LABEL <const> = i18n("emotes_anchor_delete")
local DELETE_HINT_INDEX <const> = 3

local SCENARIO_DICTS <const> = { Scenario = true, MaleScenario = true, ScenarioObject = true, Expression = true }

local active = false
local placed = nil

function m.EndPlacedEmote()
    if not placed then
        return
    end

    local ped = CPlayer().Ped
    local coords = placed.coords

    placed = nil

    if DoesEntityExist(ped) and not IsEntityDead(ped) then
        SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)
    end

    FreezeEntityPosition(ped, false)
end

local anchors, anchorsOwner

local function getAnchors()
    local owner = CPlayer.GetCharacterIdentifier()

    if not anchors or anchorsOwner ~= owner then
        anchors, anchorsOwner = m.GetCharacterKvpTable(ANCHORS_KVP_KEY), owner
    end

    return anchors
end

local function writeAnchors()
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(ANCHORS_KVP_KEY)
    if kvpKey then
        SetResourceKvp(kvpKey, json.encode(anchors))
    end
end

local function deleteAnchor(anchor)
    local list = getAnchors()

    for i = 1, #list do
        if list[i] == anchor then
            table.remove(list, i)
            break
        end
    end

    writeAnchors()
end

local function anchorFeet(anchor)
    return vec3(anchor.bx or anchor.x, anchor.by or anchor.y, anchor.z - PED_ORIGIN_HEIGHT)
end

local function saveAnchor(pos, heading, emoteId, body)
    local list = getAnchors()
    local anchor = { x = pos.x, y = pos.y, z = pos.z, h = heading, emote = emoteId, bx = body.x, by = body.y }
    local replaced = false

    for i = 1, #list do
        if #(anchorFeet(list[i]) - anchorFeet(anchor)) < ANCHOR_MERGE_DISTANCE then
            list[i] = anchor
            replaced = true
            break
        end
    end

    if not replaced then
        list[#list + 1] = anchor

        if #list > MAX_ANCHORS then
            table.remove(list, 1)
        end
    end

    writeAnchors()
end

local function probe(from, to, flags, ignore)
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags, ignore, RAY_OPTIONS)
    local _, hit, coords, normal = GetShapeTestResult(handle)

    return hit == true or hit == 1, coords, normal
end

local function aimAtGround(ped)
    local origin, direction = GetWorldCoordFromScreenCoord(0.5, 0.5)
    local hit, coords, normal = probe(origin, origin + direction * RAY_DISTANCE, RAY_FLAGS, ped)

    if not hit then
        return nil, nil
    end

    return coords, normal
end

local function isSpotValid(ped, playerCoords, pos, ground, normal)
    if #(pos - playerCoords) > PLACE_RANGE then
        return false
    end

    if not ground then
        return true
    end

    if normal.z < MIN_GROUND_NORMAL_Z or probe(ground + vec3(0.0, 0.0, 0.15), ground + vec3(0.0, 0.0, HEADROOM), RAY_FLAGS, ped) then
        return false
    end

    local inWater, waterZ = GetWaterHeight(ground.x, ground.y, ground.z)

    return not (inWater and waterZ > ground.z - 0.1)
end

local function blockControls(allowMovement, allowLook)
    DisableAllControlActions(0)
    DisableAllControlActions(2)
    GAME.DisableAllAddonControlActions()

    CPlayer.SetResetFlag(E.PlayerResetFlags.BlockPostureChanges, true)

    if pauseMenu then
        pauseMenu.CaptureEscape()
    end

    EnableControlAction(0, 249 , true)

    if allowLook then
        EnableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
        EnableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
    end

    if allowMovement then
        EnableControlAction(0, rageE.Controls.INPUT_MOVE_LR, true)
        EnableControlAction(0, rageE.Controls.INPUT_MOVE_UD, true)
        EnableControlAction(0, rageE.Controls.INPUT_SPRINT, true)
    end
end

local function blockGizmoControls(allowLook)
    GAME.DisableAllAddonControlActions()
    CPlayer.SetResetFlag(E.PlayerResetFlags.BlockPostureChanges, true)

    if pauseMenu then
        pauseMenu.CaptureEscape()
    end

    for i = 1, #GIZMO_BLOCKED_CONTROLS do
        DisableControlAction(0, GIZMO_BLOCKED_CONTROLS[i], true)
    end

    if not allowLook then
        DisableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
        DisableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
    end
end

local function isJustPressed(control)
    return IsControlJustPressed(0, control) or IsDisabledControlJustPressed(0, control)
end

local function isPressed(control)
    return IsControlPressed(0, control) or IsDisabledControlPressed(0, control)
end

local function spawnPreview(ped, emote)
    local clone = GAME.ClonePed(ped, false, false, true)
    if not clone or clone == 0 then
        return nil
    end

    SetEntityCollision(clone, false, false)
    FreezeEntityPosition(clone, true)
    SetEntityInvincible(clone, true)
    SetBlockingOfNonTemporaryEvents(clone, true)
    SetEntityAlpha(clone, PREVIEW_ALPHA, false)
    SetEntityVisible(clone, false, false)
    RemoveAllPedWeapons(clone, true)

    local dict, anim = emote[1], emote[2]
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(clone, dict, anim, PREVIEW_BLEND, PREVIEW_BLEND, -1, m.GetEmoteAnimFlags(emote.options) | rageE.AF.LOOPING, 0.0, false, false, false)
    freeAnimDict()

    return clone
end

local function originFor(ground, bodyOffset, heading)
    local turn = math.rad(heading)
    local cos, sin = math.cos(turn), math.sin(turn)

    return vec3(
        ground.x - (bodyOffset.x * cos - bodyOffset.y * sin),
        ground.y - (bodyOffset.x * sin + bodyOffset.y * cos),
        ground.z + PED_ORIGIN_HEIGHT
    )
end

local function drawAimSphere(ground, valid)
    local color = valid and COLOR_OK or COLOR_KO

    DrawMarker(MARKER_SPHERE, ground.x, ground.y, ground.z + AIM_SPHERE_SIZE / 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, AIM_SPHERE_SIZE, AIM_SPHERE_SIZE, AIM_SPHERE_SIZE, color[1], color[2], color[3], AIM_SPHERE_ALPHA, false, false, 2, false, nil, nil, false)
    DrawLightWithRange(ground.x, ground.y, ground.z + AIM_SPHERE_SIZE, color[1], color[2], color[3], AIM_LIGHT_RANGE, AIM_LIGHT_INTENSITY)
end

local function drawCrosshair()
    DrawSprite('prompt_ui', 'circleborder', 0.5, 0.5, CROSSHAIR_SIZE / GetAspectRatio(false), CROSSHAIR_SIZE, 0.0, 255, 255, 255, 230)
end

local function anchorSpot(anchor)
    return anchorFeet(anchor) + vec3(0.0, 0.0, PROMPT_HEIGHT)
end

local function drawAnchor(anchor, size, color)
    local spot = anchorSpot(anchor)

    DrawMarker(MARKER_SPHERE, spot.x, spot.y, spot.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, size, size, size, color[1], color[2], color[3], ANCHOR_SPHERE_ALPHA, false, false, 2, false, nil, nil, false)
    DrawLightWithRange(spot.x, spot.y, spot.z, color[1], color[2], color[3], ANCHOR_LIGHT_RANGE, ANCHOR_LIGHT_INTENSITY)
end

local function drawAnchors(playerCoords, list, current)
    local aspect = GetAspectRatio(false)
    local snapped, snappedDistance = nil, SNAP_SCREEN_RADIUS

    for i = 1, #list do
        local anchor = list[i]
        local spot = anchorSpot(anchor)

        if #(spot - playerCoords) <= ANCHOR_DRAW_DISTANCE then
            local onScreen, screenX, screenY = GetScreenCoordFromWorldCoord(spot.x, spot.y, spot.z)

            if onScreen then
                local dx, dy = (screenX - 0.5) * aspect, screenY - 0.5
                local distance = math.sqrt(dx * dx + dy * dy)

                if anchor == current and distance < SNAP_RELEASE_RADIUS then
                    distance = 0.0
                end

                if distance < snappedDistance then
                    snapped, snappedDistance = anchor, distance
                end
            end

            drawAnchor(anchor, ANCHOR_SPHERE_SIZE, COLOR_ANCHOR)
        end
    end

    return snapped
end

local function buildHud()
    local hud = rageMenu.InstructionalButton.New()

    local hideButton = hud:Add(i18n("emotes_anchors_hide"), 'context_secondary')
    hud:Add(i18n("layouts.words.place_the_point"), 'context_primary')
    local wheelButton = hud:Add(i18n("rotation"), { mouse = 'wheel' })
    hud:Add(i18n("emotes_rotation_height"), rageE.Controls.INPUT_MULTIPLAYER_INFO)
    hud:Add(i18n("emotes_hold_precision"), rageE.Controls.INPUT_DUCK)
    hud:Add(i18n("close"), { key = 'Esc' })

    hud:Refresh()
    hud:Visible(true)

    return hud, hideButton, wheelButton
end

local function buildGizmoHud()
    local hud = rageMenu.InstructionalButton.New()

    hud:Add(i18n("validate"), rageE.Controls.INPUT_FRONTEND_RDOWN)
    hud:Add(i18n("cancel"), { key = 'Esc' })

    hud:Refresh()
    hud:Visible(true)

    return hud
end

local function playPlaced(emoteId, emote, pos, heading)
    local ped = CPlayer().Ped

    local mine = { coords = placed and placed.coords or GetEntityCoords(ped) }
    local previous = m.GetCurrentAnimation()

    SetEntityCoordsNoOffset(ped, pos.x, pos.y, pos.z, false, false, false)
    SetEntityHeading(ped, heading)

    FreezeEntityPosition(ped, true)
    m.PlayEmote(ped, emote, emoteId)

    local animation = m.GetCurrentAnimation()
    placed = mine

    if animation == previous then
        m.EndPlacedEmote()

        return
    end

    m:Thread(function()
        Wait(FROZEN_GRACE_DELAY)

        while placed == mine
            and m.GetCurrentAnimation() == animation
            and DoesEntityExist(ped)
            and not IsEntityDead(ped)
            and not IsPedRagdoll(ped)
            and IsEntityPlayingAnim(ped, emote[1], emote[2], 3) do
            Wait(FROZEN_POLL_DELAY)
        end

        if placed == mine then
            m.EndPlacedEmote()
        end
    end)
end

local function runGizmo(clone, origin, heading)
    SetEntityCoordsNoOffset(clone, origin.x, origin.y, origin.z, false, false, false)
    SetEntityHeading(clone, heading)

    Wait(0)

    local body = GetPedBoneCoords(clone, rageE.PedBoneTag.SKEL_Pelvis, 0.0, 0.0, 0.0)
    local bodyToOrigin = origin - body

    local proxy = GAME.SpawnObject(GIZMO_PROXY_MODEL, body, false, true, true, true)
    if not proxy or not DoesEntityExist(proxy) then
        return nil, nil, nil
    end

    SetEntityVisible(proxy, false, false)
    SetEntityCollision(proxy, false, false)
    FreezeEntityPosition(proxy, true)
    SetEntityCoordsNoOffset(proxy, body.x, body.y, body.z, false, false, false)
    SetEntityRotation(proxy, 0.0, 0.0, heading, 2, false)

    local stopGizmo = GAME.StartGizmo(proxy, function(_, fw, _, at)
        local offset = at - body
        local length = #offset

        if length > MAX_GIZMO_DISTANCE then
            at = body + offset * (MAX_GIZMO_DISTANCE / length)
        end

        local yaw = math.deg(math.atan(-fw.x, fw.y))
        local turn = math.rad(yaw - heading)
        local cos, sin = math.cos(turn), math.sin(turn)

        SetEntityCoordsNoOffset(proxy, at.x, at.y, at.z, false, false, false)
        SetEntityRotation(proxy, 0.0, 0.0, yaw, 2, false)

        local pos = at + vec3(bodyToOrigin.x * cos - bodyToOrigin.y * sin, bodyToOrigin.x * sin + bodyToOrigin.y * cos, bodyToOrigin.z)

        SetEntityCoordsNoOffset(clone, pos.x, pos.y, pos.z, false, false, false)
        SetEntityRotation(clone, 0.0, 0.0, yaw, 2, false)
    end)

    local hud = buildGizmoHud()
    local confirmed = nil

    while confirmed == nil do
        Wait(0)

        blockGizmoControls(isPressed(rageE.Controls.INPUT_AIM))
        hud:Draw()

        if CPlayer().Dead or not DoesEntityExist(clone) or isJustPressed(rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            confirmed = false
        elseif isJustPressed(rageE.Controls.INPUT_FRONTEND_RDOWN) or isJustPressed(rageE.Controls.INPUT_FRONTEND_ACCEPT) then
            confirmed = true
        end
    end

    stopGizmo()
    hud:Destroy()

    local finalBody = GetEntityCoords(proxy)

    GAME.DeleteEntity(proxy)

    if not confirmed then
        return nil, nil, nil
    end

    return GetEntityCoords(clone), GetEntityHeading(clone), finalBody
end

local function runSession(emoteId, emote)
    local ped = CPlayer().Ped
    local clone = spawnPreview(ped, emote)
    if not clone then
        return
    end

    Wait(PREVIEW_POSE_DELAY)

    local pelvis = GetPedBoneCoords(clone, rageE.PedBoneTag.SKEL_Pelvis, 0.0, 0.0, 0.0)
    local bodyOffset = GetOffsetFromEntityGivenWorldCoords(clone, pelvis.x, pelvis.y, pelvis.z)

    local list = getAnchors()
    local hud, hideButton, wheelButton = buildHud()
    local heading, height = GetEntityHeading(ped), 0.0
    local rotating, anchorsHidden, wasSnapped = true, false, false
    local snappedBefore = nil
    local previewVisible, previewPos, spherePos = false, nil, nil
    local lastPos, lastPosAt = nil, 0
    local verdictPos, verdictFrom, verdictValid = nil, nil, false
    local saved = false

    local secondaryControl <const> = GAME.GetControl('context_secondary')
    local primaryControl <const> = GAME.GetControl('context_primary')

    while not saved do
        Wait(0)

        blockControls(true, true)
        GAME.EnableAddonControlAction('context_primary')
        GAME.EnableAddonControlAction('context_secondary')
        hud:Draw()
        drawCrosshair()

        local hideThisFrame, placeThisFrame = secondaryControl:JustPressed(), primaryControl:JustPressed()

        local player = CPlayer()
        local playerCoords = player.Coords
        local now = GetGameTimer()
        local blend = 1.0 - math.exp(-PREVIEW_FOLLOW_RATE * GetFrameTime())

        if player.Dead or not player.OnFoot or IsPedRagdoll(ped) or not DoesEntityExist(clone)
            or IsDisabledControlJustPressed(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            break
        end

        if hideThisFrame then
            anchorsHidden = not anchorsHidden
            hud:SetButtonName(hideButton, anchorsHidden and i18n("emotes_anchors_show") or i18n("emotes_anchors_hide"))
            hud:Refresh()
        end

        if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_MULTIPLAYER_INFO) then
            rotating = not rotating
            hud:SetButtonName(wheelButton, rotating and i18n("rotation") or i18n("emotes_height"))
            hud:Refresh()
        end

        local snapped = not anchorsHidden and drawAnchors(playerCoords, list, snappedBefore) or nil

        if snapped and IsDisabledControlJustPressed(0, rageE.Controls.INPUT_FRONTEND_DELETE) then
            deleteAnchor(snapped)
            GAME.Notification(i18n("emotes_anchor_deleted"))
            snapped = nil
        end

        snappedBefore = snapped

        if (snapped ~= nil) ~= wasSnapped then
            wasSnapped = snapped ~= nil
            verdictPos = nil

            if wasSnapped then
                hud:Add(DELETE_LABEL, rageE.Controls.INPUT_FRONTEND_DELETE, DELETE_HINT_INDEX)
            else
                hud:Remove(DELETE_LABEL)
            end

            hud:Refresh()
        end

        if not snapped then
            local step = (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_PREV) and 1 or 0)
                - (IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_NEXT) and 1 or 0)

            if step ~= 0 then
                local precise = IsDisabledControlPressed(0, rageE.Controls.INPUT_DUCK)

                if rotating then
                    heading = (heading + step * (precise and ROTATION_STEP_PRECISE or ROTATION_STEP)) % 360.0
                else
                    height = math.max(MIN_HEIGHT, math.min(MAX_HEIGHT, height + step * (precise and HEIGHT_STEP_PRECISE or HEIGHT_STEP)))
                end
            end
        end

        local pos, finalHeading, ground, normal = nil, heading, nil, nil

        if snapped then
            pos, finalHeading = vec3(snapped.x, snapped.y, snapped.z), snapped.h
        else
            ground, normal = aimAtGround(ped)
            pos = ground and originFor(ground, bodyOffset, heading) + vec3(0.0, 0.0, height)
        end

        local held = false

        if pos then
            lastPos, lastPosAt = pos, now
        elseif lastPos and now - lastPosAt < PREVIEW_MISS_GRACE then
            pos, held = lastPos, true
        end

        if pos and not held and not (verdictPos and #(pos - verdictPos) < VERDICT_EPSILON and #(playerCoords - verdictFrom) < VERDICT_PLAYER_EPSILON) then
            verdictPos, verdictFrom, verdictValid = pos, playerCoords, isSpotValid(ped, playerCoords, pos, ground, normal)
        end

        local valid = pos ~= nil and verdictValid

        if snapped then
            drawAnchor(snapped, ANCHOR_SNAPPED_SIZE, valid and COLOR_OK or COLOR_KO)
        end

        if ground then
            spherePos = (spherePos and #(ground - spherePos) <= PREVIEW_JUMP_DISTANCE) and spherePos + (ground - spherePos) * blend or ground
            drawAimSphere(spherePos, valid)
        end

        if pos then
            if not previewPos or #(pos - previewPos) > PREVIEW_JUMP_DISTANCE then
                previewPos = pos
            else
                previewPos += (pos - previewPos) * blend
            end

            SetEntityCoordsNoOffset(clone, previewPos.x, previewPos.y, previewPos.z, false, false, false)
            SetEntityHeading(clone, finalHeading)
        end

        if (pos ~= nil) ~= previewVisible then
            previewVisible = pos ~= nil
            SetEntityVisible(clone, previewVisible, false)
        end

        if pos and placeThisFrame then
            if valid then
                hud:Visible(false)

                local gizmoPos, gizmoHeading, gizmoBody = runGizmo(clone, pos, finalHeading)

                hud:Visible(true)
                verdictPos = nil

                if gizmoPos then
                    saveAnchor(gizmoPos, gizmoHeading, emoteId, gizmoBody)
                    GAME.Notification(i18n("emotes_anchor_saved"))
                    saved = true
                end
            else
                GAME.Notification(i18n("emotes_place_invalid"))
            end
        end
    end

    hud:Destroy()
    GAME.DeleteEntity(clone)

    if pauseMenu then
        pauseMenu.CaptureEscape()
    end
end

function m.StartEmotePlacement(emoteId)
    if active or m.GetEmotePedOverride() then
        return false
    end

    local emote = m.GetEmote(emoteId)
    if not emote or not emote.options?.placeable or SCENARIO_DICTS[emote[1]] then
        return false
    end

    local player = CPlayer()
    if player.Dead or not player.OnFoot or IsPedRagdoll(player.Ped) or m.IsEmoteBlocked(emote) then
        GAME.Notification(i18n("emotes_place_unavailable"))
        return false
    end

    active = true

    m:Thread(function()
        runSession(emoteId, emote)
        active = false
    end)

    return true
end

local entries = {}

local worldPreview = nil

local function dropWorldPreview()
    if worldPreview then
        GAME.DeleteEntity(worldPreview.clone)
        worldPreview = nil
    end
end

local function placeAtAnchor(entry)
    local anchor = entry.anchor
    local player = CPlayer()

    if active or player.Dead or not player.OnFoot then
        return
    end

    if m.IsEmoteBlocked(entry.emote) then
        GAME.Notification(i18n("emotes_blocked"))
        return
    end

    if #(entry.pos - player.Coords) > PROMPT_HINT_DISTANCE or probe(player.Coords, entry.pos, MAP_FLAG, player.Ped) then
        GAME.Notification(i18n("emotes_spot_invalid"))
        return
    end

    playPlaced(anchor.emote, entry.emote, entry.pos, anchor.h)
end

local function makeEntry(anchor, emote)
    local pos = vec3(anchor.x, anchor.y, anchor.z)
    local entry = { anchor = anchor, emote = emote, pos = pos, clear = false }

    entry.prompt = GAME.AddPrompt3D({
        text = PROMPT_TEXT,
        coords = anchorSpot(anchor),
        distance = PROMPT_DISTANCE,
        hintDistance = PROMPT_HINT_DISTANCE,
        enabled = function()
            local player = CPlayer()

            return entry.clear and not active and player.OnFoot and #(player.Coords - pos) > ALREADY_PLACED_DISTANCE
        end,
        onInteract = function()
            m:Thread(function()
                placeAtAnchor(entry)
            end)
        end
    })

    return entry
end

local scanNear = {}

local function scanAnchors()
    local player = CPlayer()
    local playerCoords = player.Coords
    table.wipe(scanNear)

    if not player.Dead then
        local list = getAnchors()

        for i = 1, #list do
            local anchor = list[i]
            local emote = anchor.emote and m.GetEmote(anchor.emote)

            if emote and #(anchorFeet(anchor) - playerCoords) <= WORLD_SCAN_RANGE then
                local entry = entries[anchor] or makeEntry(anchor, emote)

                entries[anchor], scanNear[anchor] = entry, true
                entry.clear = #(entry.pos - playerCoords) <= PROMPT_HINT_DISTANCE + 1.0 and not probe(playerCoords, entry.pos, MAP_FLAG, player.Ped)
            end
        end
    end

    for anchor, entry in pairs(entries) do
        if not scanNear[anchor] then
            entry.prompt:Remove()
            entries[anchor] = nil
        end
    end
end

local function updateWorldPreview()
    local focused = nil

    if not active then
        for _, entry in pairs(entries) do
            if entry.prompt.focused then
                focused = entry
                break
            end
        end
    end

    if not focused or (worldPreview and worldPreview.entry ~= focused) then
        dropWorldPreview()
    end

    if not focused then
        return
    end

    if not worldPreview then
        local clone = spawnPreview(CPlayer().Ped, focused.emote)
        if not clone then
            return
        end

        SetEntityCoordsNoOffset(clone, focused.pos.x, focused.pos.y, focused.pos.z, false, false, false)
        SetEntityHeading(clone, focused.anchor.h)
        SetEntityVisible(clone, true, false)

        worldPreview = { entry = focused, clone = clone }
    end
end

m:Thread(function()
    local nextScan = 0

    while true do
        local now = GetGameTimer()

        if now >= nextScan then
            nextScan = now + WORLD_SCAN_DELAY
            scanAnchors()
        end

        updateWorldPreview()

        Wait(next(entries) and 0 or WORLD_SCAN_DELAY)
    end
end)

m:OnStop(function()
    dropWorldPreview()

    for _, entry in pairs(entries) do
        entry.prompt:Remove()
    end
end)
