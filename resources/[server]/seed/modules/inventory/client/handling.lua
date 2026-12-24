--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local weaponsMod = Modules.Get('weapons')

local HANDLING <const> = {
    GiveDistance = 3.0,
    PlaceReach = 4.5,
    ThrowSpeed = 18.0,
    ThrowLift = 0.3,
    ThrowReleasePhase = 0.4,
    ThrowReleaseMinMs = 120,
    ThrowReleaseMaxMs = 650,
    AimDistance = 60.0,
    LandingCapMs = 4000,
    SpinStep = 15.0,
    ArmDelay = 350
}

local PUT_DOWN <const> = { dict = 'random@domestic', clip = 'pickup_low' }

local AIM <const> = { dict = 'weapons@projectile@', clip = 'aimlive_m' }
local THROW <const> = { dict = 'weapons@projectile@', clip = 'throw_m_fb_stand' }

local HAND_BONE <const> = 28422
local INPUT_ATTACK <const> = 24
local INPUT_AIM <const> = 25
local INPUT_BACK <const> = 194

local BLOCKED_CONTROLS <const> = { 24, 25, 257, 140, 141, 142, 143, 263, 264, 37, 14, 15, 16, 17, 200, 241, 242, INPUT_BACK }

local TRANSITIONS <const> = {
    idle = {
        aimDown = { state = 'aim' },
        mmb = { state = 'place' },
        wheel = { state = 'place' },
        lmb = { action = 'drop' },
        esc = { action = 'cancel' }
    },
    aim = {
        aimUp = { state = 'idle' },
        lmb = { action = 'throw' },
        esc = { action = 'cancel' }
    },
    place = {
        lmb = { action = 'place' },
        aimDown = { state = 'aim' },
        back = { state = 'idle' },
        esc = { action = 'cancel' }
    }
}

local CONTEXT_TRANSITIONS <const> = {
    idle = {
        esc = { action = 'cancel' }
    }
}

local CONTEXT_PRIMARY_TRANSITIONS <const> = {
    idle = {
        lmb = { action = 'primary' },
        esc = { action = 'cancel' }
    }
}

function m.NextHandlingState(state, input, context)
    local transitions = TRANSITIONS

    if context then
        transitions = type(context) == 'table' and context.onPrimary and CONTEXT_PRIMARY_TRANSITIONS or CONTEXT_TRANSITIONS
    end

    local transition = transitions[state] and transitions[state][input]

    if not transition then
        return state, nil
    end

    return transition.state or state, transition.action
end

function m.IsThrowReleased(elapsedMs, phase, fired)
    if elapsedMs >= HANDLING.ThrowReleaseMaxMs then
        return true
    end

    if elapsedMs < HANDLING.ThrowReleaseMinMs then
        return false
    end

    return fired == true or (phase ~= nil and phase >= HANDLING.ThrowReleasePhase)
end

local function dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local function cross(a, b)
    return vec3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

local function normalize(v)
    local length = math.sqrt(dot(v, v))

    return length > 1.0e-6 and vec3(v.x / length, v.y / length, v.z / length) or v
end

function m.GetPlacementPose(normal, headingDeg, spinDeg)
    local up = normalize(normal)
    local reference

    if math.abs(up.z) < 0.5 then
        reference = vec3(0.0, 0.0, 1.0)
    else
        local heading = math.rad(headingDeg)
        reference = vec3(-math.sin(heading), math.cos(heading), 0.0)
    end

    local along = dot(reference, up)
    local forward = normalize(vec3(reference.x - up.x * along, reference.y - up.y * along, reference.z - up.z * along))

    local angle = math.rad(spinDeg)
    local sin, cos = math.sin(angle), math.cos(angle)
    local turned = cross(up, forward)

    return normalize(vec3(forward.x * cos + turned.x * sin, forward.y * cos + turned.y * sin, forward.z * cos + turned.z * sin)), up
end

function m.GetHandlingHints(state, context, busy)
    local escape = { key = i18n('esc') }

    if context then
        local hints = {}

        if context.onPrimary and not busy then
            hints[1] = { context.primaryLabel, INPUT_ATTACK }
        end

        hints[#hints + 1] = { i18n('store'), escape }

        return hints
    end

    if state == 'aim' then
        return {
            { i18n('throw'), INPUT_ATTACK },
            { i18n('store'), INPUT_AIM },
            { i18n('inventory_hint_cancel_all'), escape }
        }
    elseif state == 'place' then
        return {
            { i18n('validate'), INPUT_ATTACK },
            { i18n('rotate'), { mouse = 'wheel' } },
            { i18n('aim'), INPUT_AIM },
            { i18n('inventory_hint_cancel_placement'), INPUT_BACK },
            { i18n('inventory_hint_cancel_all'), escape }
        }
    end

    return {
        { i18n('give'), 'context_primary' },
        { i18n('inventory_hint_drop'), INPUT_ATTACK },
        { i18n('throw'), { keys = { { mouse = 'right', pad = 'lt' }, { mouse = 'left', pad = 'rt' } } } },
        { i18nU('place'), { mouse = 'wheel' } },
        { i18n('cancel'), escape }
    }
end

if not IS_GTA5 then
    return
end

local handling = nil

local placeControl <const> = GAME.RegisterControl('inventory_hand_place', i18n('inventory_control_hand_place'), { 'MOUSE_BUTTON', 'MOUSE_MIDDLE' })

local function playOnce(anim)
    local ped = CPlayer().Ped
    local freeAnimDict = GAME.RequestAnimDict(anim.dict)

    TaskPlayAnim(ped, anim.dict, anim.clip, 8.0, -8.0, -1, 48, 0.0, false, false, false)
    freeAnimDict()
end

local function getItemModel(item)
    local objectModel = item.objectModel or (item.name and m.GetItemObjectModel(item.name))

    if objectModel then
        return IsModelInCdimage(objectModel) and objectModel or m.GetDefaultItemModel()
    end

    local weaponHash = item.weaponHash

    if not weaponHash and item.category == 'weapon' then
        local weapon = weaponsMod.GetWeapon(item.name)
        weaponHash = weapon and weapon.hash
    end

    local model = weaponHash and GetWeapontypeModel(weaponHash) or 0

    return model ~= 0 and model or m.GetDefaultItemModel()
end

local function createItemObject(item, coords)
    local object = GAME.SpawnObject(getItemModel(item), coords, false, false, true, true)

    SetEntityCollision(object, false, false)
    SetEntityCompletelyDisableCollision(object, false, false)
    FreezeEntityPosition(object, true)

    return object
end

local function deleteObject(object)
    if object and DoesEntityExist(object) then
        GAME.DeleteEntity(object)
    end
end

local function holdProp(session)
    m:EmitServer('holdItem', session.itemUid, session.inventoryId)
end

local function playUpperBody(anim, looping)
    local freeAnimDict = GAME.RequestAnimDict(anim.dict)

    TaskPlayAnim(CPlayer().Ped, anim.dict, anim.clip, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | (looping and rageE.AF.LOOPING or 0), 0.0, false, false, false)
    freeAnimDict()
end

local function stopAnim(anim, blendOut)
    StopAnimTask(CPlayer().Ped, anim.dict, anim.clip, blendOut or 2.0)
end

local function playHold()
    local hold = handling and handling.context and handling.context.hold

    if not hold then
        stopAnim(AIM)
        return
    end

    playUpperBody(hold, true)
end

local function playAim(session)
    playUpperBody(AIM, true)

    session.aimFrozen = false
    session.aimAt = GetGameTimer()
end

local function refreshHints(session)
    session.hints:Set(m.GetHandlingHints(session.state, session.context, session.busy))
end

local function finish(session, released, keepPose)
    if handling ~= session then
        return
    end

    handling = nil

    session.nearby.Clear()
    deleteObject(session.preview)

    if session.busy and session.context.onCancel then
        session.context.onCancel()
    end

    if not released then
        m:EmitServer('holdItem', nil)
    end

    session.hints:Destroy()

    if not keepPose then
        stopAnim(AIM)

        if session.context and session.context.hold then
            stopAnim(session.context.hold)
        end
    end
end

local function giveTo(session, targetServerId)
    m.ExpectOwnChange(session.itemUid, -session.amount)
    m:EmitServer('giveItem', targetServerId, session.itemUid, session.amount, session.slot, session.inventoryId)
    m:Emit('giveItemTriggered')
    finish(session, true)
end

local function runBusy(session, work)
    session.busy = true
    session.nearby.Clear()
    refreshHints(session)

    m:Thread(function()
        local done = work()

        if handling ~= session then
            return
        end

        session.busy = false

        if done then
            finish(session)
        else
            playHold()
            refreshHints(session)
        end
    end)
end

local function interactWith(session, target)
    runBusy(session, function()
        return session.context.onInteract(target, session)
    end)
end

local function primary(session)
    runBusy(session, function()
        return session.context.onPrimary(session)
    end)
end

local PED_PROMPT_OFFSET <const> = vec3(0.0, 0.0, 0.3)

local TARGET_KINDS <const> = {
    player = function(coords, reach, distance)
        local found, playerId = {}, PlayerId()

        for _, otherId in ipairs(GetActivePlayers()) do
            local ped = GetPlayerPed(otherId)

            if otherId ~= playerId and ped ~= 0 and IsPedOnFoot(ped) and IsEntityVisible(ped) and #(GetEntityCoords(ped) - coords) <= reach then
                found[otherId] = { entity = ped, offset = PED_PROMPT_OFFSET, distance = distance, data = GetPlayerServerId(otherId) }
            end
        end

        return found
    end,
    ped = function(coords, reach, distance)
        local found = {}

        for _, ped in ipairs(GetGamePool('CPed')) do
            if not IsPedAPlayer(ped) and #(GetEntityCoords(ped) - coords) <= reach then
                found[ped] = { entity = ped, offset = PED_PROMPT_OFFSET, distance = distance, data = ped }
            end
        end

        return found
    end,
    vehicle = function(coords, reach, distance)
        local found = {}

        for _, vehicle in ipairs(GetGamePool('CVehicle')) do
            local vehicleCoords = GetEntityCoords(vehicle)

            if #(vehicleCoords - coords) <= 12.0 + reach then
                local minimum, maximum = GetModelDimensions(GetEntityModel(vehicle))
                local radius = math.max(maximum.x - minimum.x, maximum.y - minimum.y) / 2.0

                if #(vehicleCoords - coords) <= radius + reach then
                    found[vehicle] = { entity = vehicle, offset = vec3(0.0, 0.0, maximum.z * 0.6), distance = radius + distance, data = vehicle }
                end
            end
        end

        return found
    end
}

function m.AddNearbyPrompts(spec)
    local distance = spec.distance or HANDLING.GiveDistance
    local find = type(spec.targets) == 'function' and spec.targets or TARGET_KINDS[spec.targets or 'player']
    local prompts, nextAt = {}, 0
    local nearby = {}

    function nearby.Clear()
        for key, prompt in pairs(prompts) do
            prompt:Remove()
            prompts[key] = nil
        end

        nextAt = 0
    end

    function nearby.Update()
        local now = GetGameTimer()

        if now < nextAt then
            return
        end

        nextAt = now + 250

        local found = find(GetEntityCoords(CPlayer().Ped), distance * 2.0, distance)

        if spec.canTarget then
            for key, target in pairs(found) do
                if not spec.canTarget(target.entity, target.data) then
                    found[key] = nil
                end
            end
        end

        for key, prompt in pairs(prompts) do
            if not found[key] then
                prompt:Remove()
                prompts[key] = nil
            end
        end

        for key, target in pairs(found) do
            if not prompts[key] then
                prompts[key] = GAME.AddPrompt3D({
                    entity = target.entity,
                    coords = target.coords,
                    bone = target.bone,
                    offset = target.offset,
                    distance = target.distance or distance,
                    text = spec.label,
                    scale = 0.75,
                    enabled = spec.enabled,
                    onInteract = function()
                        spec.onInteract(target.data)
                    end
                })
            end
        end
    end

    return nearby
end

local function createNearby(session)
    local context = session.context

    local function isArmed()
        return handling == session and session.state == 'idle' and not session.busy and GetGameTimer() >= session.armedAt
    end

    return m.AddNearbyPrompts({
        targets = context and context.targets,
        label = context and context.label or i18n('give'),
        distance = context and context.distance,
        canTarget = context and context.canTarget,
        enabled = isArmed,
        onInteract = function(target)
            if not isArmed() then
                return
            end

            if context then
                interactWith(session, target)
            else
                giveTo(session, target)
            end
        end
    })
end

local function castRay(from, to, flags)
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags or (1 | 2 | 16), CPlayer().Ped, 4)
    local _, hit, point, normal = GetShapeTestResult(handle)

    if hit == true or hit == 1 then
        return point, normal
    end
end

local function getLookedAtSpot(reach)
    local pedCoords = GetEntityCoords(CPlayer().Ped)
    local camCoords = GetGameplayCamCoord()
    local direction = Utils.Math.RotationToDirection(GetGameplayCamRot(2))
    local length = #(camCoords - pedCoords) + reach

    local point, normal = castRay(camCoords, camCoords + direction * length)

    if not point then
        local tip = camCoords + direction * length
        point, normal = castRay(tip + vec3(0.0, 0.0, 0.5), tip - vec3(0.0, 0.0, 4.0))
    end

    if not point or #(point - pedCoords) > reach then
        return nil, nil
    end

    return point, normal
end

local function getAimPoint()
    local camCoords = GetGameplayCamCoord()
    local direction = Utils.Math.RotationToDirection(GetGameplayCamRot(2))
    local tip = camCoords + direction * HANDLING.AimDistance

    return castRay(camCoords, tip) or tip
end

local function updateAim(session)
    local ped = CPlayer().Ped

    SetEntityHeading(ped, GetGameplayCamRot(2).z)

    if session.aimFrozen then
        return
    end

    if IsEntityPlayingAnim(ped, AIM.dict, AIM.clip, 3) then
        SetEntityAnimSpeed(ped, AIM.dict, AIM.clip, 0.0)
        session.aimFrozen = true
    elseif GetGameTimer() - session.aimAt > 400 then
        playAim(session)
    end
end

local function throw(session)
    local ped = CPlayer().Ped
    local uid, amount, slot, inventoryId = session.itemUid, session.amount, session.slot, session.inventoryId

    finish(session, true, true)

    m:Thread(function()
        SetEntityHeading(ped, GetGameplayCamRot(2).z)
        playUpperBody(THROW, false)

        local startedAt = GetGameTimer()

        repeat
            Wait(0)

            local elapsed = GetGameTimer() - startedAt
            local playing = IsEntityPlayingAnim(ped, THROW.dict, THROW.clip, 3)
            local phase = playing and GetEntityAnimCurrentTime(ped, THROW.dict, THROW.clip) or nil
        until m.IsThrowReleased(elapsed, phase, HasAnimEventFired(ped, `fire`))

        if CPlayer().Dead then
            m:EmitServer('holdItem', nil)

            return
        end

        local start = GetPedBoneCoords(ped, HAND_BONE, 0.0, 0.0, 0.0)
        local velocity = m.GetThrowVelocity(start, getAimPoint(), HANDLING.ThrowSpeed, HANDLING.ThrowLift)

        m.ExpectOwnChange(uid, -amount)
        m:EmitServer('throwItem', uid, amount, start, velocity, slot, inventoryId)

        Wait(600)
        stopAnim(THROW, 1.0)
    end)
end

local thrownProps = {}
local landedProps = {}
local PROP_LIFETIME_MS <const> = 12000
local LOOT_WAIT_MS <const> = 3000

local function createPhysicsProp(item, start, velocity, throwerPed)
    local prop = GAME.SpawnObject(getItemModel(item), start, false, true, true, true)

    SetEntityCollision(prop, true, true)
    FreezeEntityPosition(prop, false)
    SetEntityDynamic(prop, true)
    ActivatePhysics(prop)
    SetEntityHasGravity(prop, true)

    if throwerPed ~= 0 then
        SetEntityNoCollisionEntity(prop, throwerPed, false)
    end

    SetEntityVelocity(prop, velocity.x, velocity.y, velocity.z)
    SetEntityAngularVelocity(prop, math.random() * 8.0 - 4.0, math.random() * 8.0 - 4.0, math.random() * 8.0 - 4.0)

    return prop
end

local function findArcLanding(start, velocity)
    local previous = start

    for step = 1, 40 do
        local point = m.GetThrowPosition(start, velocity, step * 0.1)
        local hit, normal = castRay(previous, point, 1)

        if hit then
            return hit + (normal or vec3(0.0, 0.0, 1.0)) * 0.05
        end

        previous = point
    end

    return m.EstimateThrowLanding(start, velocity, start.z - 1.0, 4.0)
end

local function followThrownProp(throwId, prop, start, velocity)
    local startedAt = GetGameTimer()
    local lastCoords, lastForward, lastUp, still = start, nil, nil, 0

    while thrownProps[throwId] == prop and DoesEntityExist(prop) and GetGameTimer() - startedAt < HANDLING.LandingCapMs do
        Wait(100)

        if not DoesEntityExist(prop) then
            break
        end

        local coords = GetEntityCoords(prop)
        local elapsed = GetGameTimer() - startedAt

        local crossed, crossedNormal = castRay(lastCoords, coords, 1)

        if crossed then
            lastCoords = crossed + (crossedNormal or vec3(0.0, 0.0, 1.0)) * 0.05
            lastForward, lastUp = nil, nil
            SetEntityVelocity(prop, 0.0, 0.0, 0.0)
            SetEntityCoords(prop, lastCoords.x, lastCoords.y, lastCoords.z, false, false, false, false)
            break
        end

        if coords.z > start.z - 30.0 then
            local forward, _, up = GetEntityMatrix(prop)

            lastCoords, lastForward, lastUp = coords, forward, up
        end

        if elapsed > 500 and #(coords - start) < 0.15 then
            lastCoords = findArcLanding(start, velocity)
            lastForward, lastUp = nil, nil
            SetEntityCoords(prop, lastCoords.x, lastCoords.y, lastCoords.z, false, false, false, false)
            break
        end

        still = (elapsed > 600 and GetEntitySpeed(prop) < 0.08) and still + 1 or 0

        if still >= 6 then
            break
        end
    end

    if thrownProps[throwId] == prop then
        m:EmitServer('thrownItemLanded', throwId, lastCoords, lastForward, lastUp)
    end
end

m:OnNet('handItemThrown', function(throwId, throwerServerId, itemName, start, velocity, model, weaponHash)
    local playerIdx = GetPlayerFromServerId(throwerServerId)
    local ped = playerIdx ~= -1 and GetPlayerPed(playerIdx) or 0
    local prop = createPhysicsProp({ name = itemName, objectModel = model, weaponHash = weaponHash }, start, velocity, ped ~= 0 and DoesEntityExist(ped) and ped or 0)

    thrownProps[throwId] = prop

    if throwerServerId == GetPlayerServerId(PlayerId()) then
        m:Thread(function()
            followThrownProp(throwId, prop, start, velocity)
        end)
    end

    SetTimeout(PROP_LIFETIME_MS, function()
        if thrownProps[throwId] == prop then
            thrownProps[throwId] = nil
            deleteObject(prop)
        end
    end)
end)

m:OnNet('handItemLanded', function(throwId, lootId)
    local prop = thrownProps[throwId]
    thrownProps[throwId] = nil

    if not prop then
        return
    end

    if m.IsDroppedLootCreated(lootId) then
        deleteObject(prop)

        return
    end

    landedProps[lootId] = prop

    SetTimeout(LOOT_WAIT_MS, function()
        if landedProps[lootId] == prop then
            landedProps[lootId] = nil
            deleteObject(prop)
        end
    end)
end)

m:On('createdDroppedLoot', function(lootId)
    local prop = landedProps[lootId]

    if prop then
        landedProps[lootId] = nil
        deleteObject(prop)
    end
end)

local function createPreview(session)
    session.preview = createItemObject(session.item, GetEntityCoords(CPlayer().Ped))
    SetEntityAlpha(session.preview, 140, false)
    SetEntityVisible(session.preview, false, false)
end

local function updatePlacement(session)
    local preview = session.preview

    if not preview then
        return
    end

    local pedCoords = GetEntityCoords(CPlayer().Ped)
    local point, normal = getLookedAtSpot(HANDLING.PlaceReach)

    if IsDisabledControlPressed(0, 14) or IsDisabledControlPressed(0, 241) then
        session.spin = (session.spin + HANDLING.SpinStep) % 360.0
    elseif IsDisabledControlPressed(0, 15) or IsDisabledControlPressed(0, 242) then
        session.spin = (session.spin - HANDLING.SpinStep) % 360.0
    end

    if not point then
        session.placement = nil
        SetEntityVisible(preview, false, false)

        return
    end

    local forward, up = m.GetPlacementPose(normal, GetGameplayCamRot(2).z, session.spin)
    local right = cross(forward, up)

    local minimum = GetModelDimensions(GetEntityModel(preview))
    local coords = point + up * (-minimum.z)

    SetEntityMatrix(preview, forward.x, forward.y, forward.z, right.x, right.y, right.z, up.x, up.y, up.z, coords.x, coords.y, coords.z)
    SetEntityVisible(preview, true, false)

    session.placement = { coords = coords, forward = forward, up = up }
end

local function place(session)
    local placement = session.placement

    if not placement then
        return
    end

    m.ExpectOwnChange(session.itemUid, -session.amount)
    m:EmitServer('placeItem', session.itemUid, session.amount, placement.coords, placement.forward, placement.up, session.slot, session.inventoryId)
    playOnce(PUT_DOWN)
    finish(session, true)
end

local function putDown(session)
    m.ExpectOwnChange(session.itemUid, -session.amount)
    m:EmitServer('dropItem', session.itemUid, session.amount, nil, session.slot, session.inventoryId)
    playOnce(PUT_DOWN)
    finish(session, true)
end

local function enter(session, state)
    if session.state == 'place' then
        deleteObject(session.preview)
        session.preview = nil
        session.placement = nil
    end

    local wasAiming = session.state == 'aim'

    session.state = state

    if state == 'place' then
        createPreview(session)
    end

    if state == 'aim' then
        playAim(session)
    elseif wasAiming then
        playHold()
    end

    refreshHints(session)
end

local function collectInputs(session)
    local inputs = {}

    local placePressed <const> = placeControl:JustPressed()

    if GetGameTimer() >= session.armedAt then
        if IsDisabledControlJustPressed(0, INPUT_ATTACK) then
            inputs[#inputs + 1] = 'lmb'
        end

        if IsDisabledControlJustPressed(0, INPUT_AIM) then
            inputs[#inputs + 1] = 'aimDown'
        end

        if IsDisabledControlJustReleased(0, INPUT_AIM) then
            inputs[#inputs + 1] = 'aimUp'
        end

        if IsDisabledControlJustPressed(0, INPUT_BACK) then
            inputs[#inputs + 1] = 'back'
        end

        if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_NEXT) or IsDisabledControlJustPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_PREV)
            or IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_UP) or IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_DOWN) then
            inputs[#inputs + 1] = 'wheel'
        end

        if placePressed then
            inputs[#inputs + 1] = 'mmb'
        end
    end

    if IsDisabledControlJustPressed(0, 200) and not pauseMenu.IsEscapeTakenByMenu() then
        inputs[#inputs + 1] = 'esc'
    end

    return inputs
end

local function swallowEscape()
    pauseMenu.SwallowEscape()
end

local ACTIONS <const> = { drop = putDown, throw = throw, place = place, primary = primary }

local function mustStop()
    local player = CPlayer()

    return player.Dead or not player.OnFoot or IsPedRagdoll(player.Ped) or IsPedBeingStunned(player.Ped, 0)
end

local function waitForInventory(session)
    if session.state ~= 'idle' then
        enter(session, 'idle')
    end

    session.nearby.Clear()

    session.armedAt = GetGameTimer() + HANDLING.ArmDelay
end

local function tick(session)
    for i = 1, #BLOCKED_CONTROLS do
        DisableControlAction(0, BLOCKED_CONTROLS[i], true)
    end

    local contextBlocked = session.context and session.context.blockControls

    if contextBlocked then
        for i = 1, #contextBlocked do
            DisableControlAction(0, contextBlocked[i], true)
        end
    end

    local ped = CPlayer().Ped
    SetPedResetFlag(ped, rageE.PedResetFlags.OnlyAllowLeftArmDoorIk, true)
    SetPedResetFlag(ped, rageE.PedResetFlags.OnlyAllowRightArmDoorIk, true)

    DisablePlayerFiring(CPlayer().ID, true)
    pauseMenu.CaptureEscape()

    for _, input in ipairs(collectInputs(session)) do
        local state, action = m.NextHandlingState(session.state, input, session.context)

        if action == 'cancel' and session.busy and session.context and session.context.keepsEscape then
            swallowEscape()
        elseif action == 'cancel' then
            finish(session)
            swallowEscape()

            return true
        elseif action then
            ACTIONS[action](session)

            if handling ~= session then
                return true
            end
        elseif state ~= session.state then
            enter(session, state)
        end
    end

    if session.state == 'idle' then
        if not session.busy then
            session.nearby.Update()
        end
    elseif session.state == 'aim' then
        updateAim(session)
    else
        updatePlacement(session)
    end

    session.hints:Show(not IsNuiFocused())

    return false
end

local function run(session)
    playHold()

    while handling == session do
        if mustStop() then
            finish(session)

            return
        end

        if m.IsUiVisible() then
            waitForInventory(session)
        elseif tick(session) then
            return
        end

        Wait(0)
    end
end

function m.StartHandling(options)
    local player = CPlayer()

    if player.Dead or not player.OnFoot then
        return false, i18n('inventory_must_be_on_foot')
    end

    if handling then
        m.CancelHandling()
    end

    local invItem = options.invItem
    local item = SEED.GetItem(invItem.name)

    local session = {
        itemUid = options.itemUid,
        amount = options.amount,
        slot = options.slot,
        inventoryId = options.inventoryId or CPlayer.GetCharacterInventoryId(),
        item = { name = invItem.name, label = invItem.label, category = invItem.category, objectModel = item and item.objectModel },
        context = options.context,
        state = 'idle',
        spin = 0.0,
        armedAt = GetGameTimer() + HANDLING.ArmDelay,
        hints = ui.Hints.New()
    }

    session.nearby = createNearby(session)
    handling = session

    holdProp(session)
    refreshHints(session)
    session.hints:Show()

    m:Thread(function()
        run(session)
    end)

    if options.context and options.context.onStart then
        runBusy(session, function()
            return options.context.onStart(session) == false
        end)
    end

    return true
end

local contextFactories = {}

function m.RegisterHandContext(id, factory)
    contextFactories[id] = factory
end

m:OnNet('startHandContext', function(itemUid, inventoryId, contextId, ...)
    local factory = contextFactories[contextId]
    local name, uniqueId = m.UnpackItemUid(itemUid)
    local inventory = inventoryId and m.GetInventory(inventoryId) or CPlayer.GetCharacterInventory()
    local invItem = inventory and inventory:GetItem(name, uniqueId, false)

    if not factory or not invItem then
        return
    end

    local context = factory(...)

    if not context then
        return
    end

    context.id = contextId

    local started, reason = m.StartHandling({ itemUid = itemUid, amount = 1, inventoryId = inventory.identifier, invItem = invItem, context = context })

    if not started then
        GAME.Notification(reason)

        return
    end

    if m.IsUiVisible() then
        m.ToggleInventoryUi(false)
    end
end)

function m.ReleaseHandProp()
    m:EmitServer('holdItem', nil)
end

function m.ClearHand()
    m:EmitServer('clearHand')
    SEED.EmitSync('inventory:handTaken', 'clear')
end

function m.RestoreHand(propGone)
    if handling then
        if propGone then
            holdProp(handling)
        end

        playHold()
    end
end

function m.CancelHandling()
    if handling then
        finish(handling)
    end
end

m:OnNet('handTaken', function(by)
    if by ~= 'item' then
        m.CancelHandling()
    end

    SEED.Emit('inventory:handTaken', by)
end)

SEED.On('cinventory:init', function(inventory)
    local function isHeld(invItem)
        if not handling or invItem:GetUID() ~= handling.itemUid then
            return false
        end

        return invItem.parent == m.GetInventory(handling.inventoryId)
    end

    inventory:on('itemRemoved', function(invItem)
        if isHeld(invItem) then
            m.CancelHandling()
        end
    end)

    inventory:on('item:amountUpdated', function(invItem, amount)
        if isHeld(invItem) and amount < handling.amount then
            m.CancelHandling()
        end
    end)
end)

m:OnNet('handItemModel', function(model, weaponHash)
    if handling then
        handling.item.objectModel = model
        handling.item.weaponHash = weaponHash
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        m.CancelHandling()

        for _, prop in pairs(thrownProps) do
            deleteObject(prop)
        end

        for _, prop in pairs(landedProps) do
            deleteObject(prop)
        end
    end
end)

function m.IsHandling()
    return handling ~= nil
end

local HAND_BONE_TAGS <const> = {}

for name, boneTag in pairs(rageE.PedBoneTag) do
    if name:find('_Hand') or name:find('_Finger') then
        HAND_BONE_TAGS[boneTag] = true
    end
end

function m.IsHandBusy()
    if handling then
        return true
    end

    local netAttachedEntities <const> = SEED.GetPlayerNetAttachedEntities(CPlayer().ServerID)

    for i = 1, #netAttachedEntities do
        if HAND_BONE_TAGS[netAttachedEntities[i].attach.boneTag] then
            return true
        end
    end

    return false
end

function m.GetHeldContextId()
    return handling and handling.context and handling.context.id or nil
end
