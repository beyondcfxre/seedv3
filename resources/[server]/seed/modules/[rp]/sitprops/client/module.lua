--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("sitprops")
local CFG = m:CFG()

function m.GetSitPresetEmote()
    local emotes = Modules.Get('emotes-gta5')
    if not emotes then
        return nil
    end

    local _, presetEmote = emotes.GetPresetEmote('sit')

    return presetEmote
end

function m.SeatValue(value, seatIndex)
    if type(value) == 'table' then
        return value[seatIndex]
    end

    return value
end

function m.IsMovable(object)
    return object.movable or Entity(object.id).state.movable
end

local function getSeatPose(object, seatIndex)
    local objData = CFG.Locations[object.cfgIdx]
    local isLay = objData.bench and (object.anim or m.animSelected) == m.AnimTypes.BENCH_LAY
    local lounger = m.SeatValue(objData.lounger, seatIndex)

    if object.lounger ~= nil then
        lounger = object.lounger
    end

    return IS_GTA5 and objData.bed, isLay, IS_GTA5 and lounger
end

function m.UsesSitEmote(object, seatIndex)
    local isBed, isLay, isLounger = getSeatPose(object, seatIndex)

    return not (m.IsMovable(object) or isBed or isLay or isLounger)
end

local function triggerStand(object)
    local lib = CFG.Objects.StandAnimation
    local ped = CPlayer().Ped
    local coords = object.stand.coords

    if not m.inUse then
        m.inUse = true
        m.PlayerLastCoords = coords
    end

    m.seatAnim = lib

    FreezeEntityPosition(ped, true)
    local freeDict = GAME.RequestAnimDict(lib.dict)
    TaskPlayAnimAdvanced(ped, lib.dict, lib.anim, coords.x, coords.y, coords.z, 0.0, 0.0, object.stand.heading, 8.0, 1.0, -1, rageE.AnimationFlags.LOOPING, 0.0, 0, 0)
    freeDict()
end

local function getClipRoot(clip, anchor, heading, phase)
    local root <const> = GetAnimInitialOffsetPosition(
        clip.dict, clip.anim,
        anchor.x, anchor.y, anchor.z,
        0.0, 0.0, heading,
        phase,
        rageE.EulerRotOrder.YXZ
    )

    local rotation <const> = GetAnimInitialOffsetRotation(
        clip.dict, clip.anim,
        anchor.x, anchor.y, anchor.z,
        0.0, 0.0, heading,
        phase,
        rageE.EulerRotOrder.YXZ
    )

    return root, rotation.z
end

local function getHeightProgress(clip, phase)
    local phases <const> = clip.heightPhases

    return (phase - phases[1]) / (phases[2] - phases[1])
end

local function slidePed(ped, from, fromHeading, to, toHeading, progress)
    local eased <const> = Utils.Math.SmoothStep(progress)
    local coords <const> = from + (to - from) * eased

    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, true, false, false)
    SetEntityHeading(ped, Utils.Math.LerpAngle(fromHeading, toHeading, eased))
end

local CLIP_SLIDE_TIME <const> = 500

local function stepClipSlide(ped, slide, elapsed)
    local phase <const> = GetEntityAnimCurrentTime(ped, slide.dict, slide.anim)
    local root <const>, rootHeading <const> = getClipRoot(slide, slide.anchor, slide.heading, phase)
    local z <const> = root.z + slide.heightFrom + (slide.heightTo - slide.heightFrom) * Utils.Math.SmoothStep(getHeightProgress(slide, phase))

    slidePed(ped, vec3(slide.from.x, slide.from.y, z), slide.fromHeading, vec3(root.x, root.y, z), rootHeading, elapsed / CLIP_SLIDE_TIME)
end

local sharedSeat = {}

local function shareSlide(ped, slide)
    if ped == CPlayer().Ped then
        sharedSeat.slide = slide

        LocalPlayer.state:set("sitSeat", sharedSeat, true)
    end
end

function m.ShareSeatBlock(block)
    sharedSeat.block = block
    sharedSeat.slide = nil

    LocalPlayer.state:set("sitSeat", block and sharedSeat, true)
end

local function playTransitionClip(ped, clip, anchor, heading, blendIn, heightFrom, heightTo)
    local duration <const> = GetAnimDuration(clip.dict, clip.anim) * 1000
    local slide <const> = {
        kind = m.Slides.CLIP,
        dict = clip.dict,
        anim = clip.anim,
        heightPhases = clip.heightPhases,
        anchor = anchor,
        heading = heading,
        from = GetEntityCoords(ped),
        fromHeading = GetEntityHeading(ped),
        heightFrom = heightFrom,
        heightTo = heightTo,
        ending = GetNetworkTimeAccurate() + duration
    }

    TaskPlayAnim(
        ped,
        clip.dict, clip.anim,
        blendIn, rageE.BlendSpeed.SLOW_BLEND_OUT,
        -1,
        rageE.AnimationFlags.HOLD_LAST_FRAME,
        0.0,
        false,
        rageE.AIK.DISABLE_LEG_IK,
        false
    )

    ForcePedAiAndAnimationUpdate(ped, false, false)

    shareSlide(ped, slide)

    local started <const> = GetGameTimer()
    local ending <const> = started + duration

    while m.inUse do
        local now <const> = GetGameTimer()

        if now >= ending then
            return
        end

        stepClipSlide(ped, slide, now - started)

        Wait(0)
    end
end

local function getEnterStart(enter, coords, heading)
    local turn <const> = GetAnimInitialOffsetRotation(
        enter.dict, enter.anim,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        1.0,
        rageE.EulerRotOrder.YXZ
    ).z

    local startHeading <const> = heading - turn
    local seated <const> = GetAnimInitialOffsetPosition(
        enter.dict, enter.anim,
        0.0, 0.0, 0.0,
        0.0, 0.0, startHeading,
        1.0,
        rageE.EulerRotOrder.YXZ
    )

    return coords - seated, startHeading
end

local function findClosestEnter(enters, coords, heading, from)
    local enter, start, startHeading = enters[1], nil, nil

    for _, candidate in ipairs(enters) do
        local candidateStart <const>, candidateHeading <const> = getEnterStart(candidate, coords, heading)

        if not start or #(candidateStart - from) < #(start - from) then
            enter, start, startHeading = candidate, candidateStart, candidateHeading
        end
    end

    return enter, start, startHeading
end

local ENTER_WALK_TIMEOUT <const> = 4000
local ENTER_REACH <const> = 0.3
local ENTER_STOP_RADIUS <const> = 0.1

local function playEnter(ped, enters, coords, heading)
    local freeDict <const> = GAME.RequestAnimDict(enters[1].dict)
    local enter <const>, start <const>, startHeading <const> = findClosestEnter(enters, coords, heading, GetEntityCoords(ped))

    m.inTransition = true

    FreezeEntityPosition(ped, false)

    local walked <const> = SEED.WalkTo(ped, start, startHeading, {
        timeout = ENTER_WALK_TIMEOUT,
        radius = ENTER_STOP_RADIUS,
        slide = ENTER_REACH,
        keepGoing = function()
            return m.inUse
        end
    })

    local stood <const> = GetEntityCoords(ped)
    local reached <const> = walked and m.inUse and #(stood.xy - start.xy) < ENTER_REACH

    FreezeEntityPosition(ped, m.inUse)

    if reached then
        m.enteredSide = enter.side

        playTransitionClip(ped, enter, start, startHeading, rageE.BlendSpeed.NORMAL_BLEND_IN, stood.z - start.z, 0.0)
    end

    freeDict()

    m.inTransition = false

    return reached
end

local PoseChangeIID <const> = IID.NewFactory()
local poseChangeId = 0
local POSE_SLIDE_TIME <const> = 1000 / rageE.BlendSpeed.REALLY_SLOW_BLEND_IN

local function slideToPose(ped, lib, coords, rot)
    local from <const> = GetEntityCoords(ped)
    local fromHeading <const> = GetEntityHeading(ped)
    local id <const> = PoseChangeIID:NextId()

    poseChangeId = id
    m.posing = true

    TaskPlayAnim(
        ped,
        lib.dict, lib.anim,
        rageE.BlendSpeed.REALLY_SLOW_BLEND_IN, rageE.BlendSpeed.NORMAL_BLEND_OUT,
        -1,
        rageE.AnimationFlags.LOOPING,
        0.0,
        false,
        rageE.AIK.DISABLE_LEG_IK,
        false
    )

    ForcePedAiAndAnimationUpdate(ped, false, false)

    shareSlide(ped, {
        kind = m.Slides.POSE,
        dict = lib.dict,
        anim = lib.anim,
        from = from,
        fromHeading = fromHeading,
        to = coords,
        toHeading = rot.z,
        ending = GetNetworkTimeAccurate() + POSE_SLIDE_TIME
    })

    local start <const> = GetGameTimer()
    local progress = 0.0

    while progress < 1.0 do
        Wait(0)

        if poseChangeId ~= id or not m.inUse then
            m.posing = poseChangeId ~= id

            return
        end

        progress = math.min((GetGameTimer() - start) / POSE_SLIDE_TIME, 1.0)

        slidePed(ped, from, fromHeading, coords, rot.z, progress)
    end

    m.posing = false
end

local SCOOT_BLEND_TIME <const> = 1000 / rageE.BlendSpeed.SLOW_BLEND_IN

local function getClipTravel(clip, phase)
    return getClipRoot(clip, vec3(0.0, 0.0, 0.0), 0.0, phase).x
end

local function stepScoot(ped, slide)
    local phase <const> = GetEntityAnimCurrentTime(ped, slide.dict, slide.anim)
    local progress <const> = getClipTravel(slide, phase) / slide.reach
    local seat <const> = slide.from + (slide.to - slide.from) * progress

    local blend <const> = math.min(phase * slide.duration / SCOOT_BLEND_TIME, 1.0)
    local coords <const> = slide.start + (seat - slide.start) * blend

    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, true, false, false)
    SetEntityHeading(ped, Utils.Math.LerpAngle(slide.fromHeading, slide.toHeading, progress))
end

local function newScootSlide(dict, anim, startPhase, start, from, fromHeading, target)
    local duration <const> = GetAnimDuration(dict, anim) * 1000

    return {
        kind = m.Slides.SCOOT,
        dict = dict,
        anim = anim,
        duration = duration,
        start = start,
        from = from,
        fromHeading = fromHeading,
        to = target.to,
        toHeading = target.rot.z,
        ending = GetNetworkTimeAccurate() + duration * (1.0 - startPhase)
    }
end

local function isScootReach(slide)
    slide.reach = getClipTravel(slide, 1.0)

    return math.floor(#(slide.to - slide.from) / math.abs(slide.reach) + 0.5) == 1
end

local scootQueue = nil

local function getDoubleScoot(ped, past, side, queue)
    local target <const> = queue[1]
    local phase <const> = GetEntityAnimCurrentTime(ped, past.dict, past.anim)

    if not target or GetOffsetFromEntityGivenWorldCoords(ped, target.to.x, target.to.y, target.to.z).x * past.reach < 0.0 or getClipTravel(past, phase) / past.reach >= 1.0 then
        return nil
    end

    if math.floor(#(target.to - past.to) / math.abs(past.reach) + 0.5) ~= 1 then
        return nil
    end

    local startPhase <const> = phase * past.duration / (GetAnimDuration(side.dict, side.double) * 1000)
    local slide <const> = newScootSlide(side.dict, side.double, startPhase, past.start, past.from, past.fromHeading, target)

    if not isScootReach(slide) then
        return nil
    end

    return slide, startPhase
end

local function runScoot(ped, slide, startPhase, side, queue)
    TaskPlayAnim(
        ped,
        slide.dict, slide.anim,
        rageE.BlendSpeed.SLOW_BLEND_IN, rageE.BlendSpeed.SLOW_BLEND_OUT,
        -1,
        rageE.AnimationFlags.HOLD_LAST_FRAME,
        startPhase,
        false,
        rageE.AIK.DISABLE_LEG_IK,
        false
    )

    ForcePedAiAndAnimationUpdate(ped, false, false)

    shareSlide(ped, slide)

    local ending <const> = GetGameTimer() + slide.duration * (1.0 - startPhase)
    local fresh = false

    while m.inUse and GetGameTimer() < ending do
        local phase <const> = GetEntityAnimCurrentTime(ped, slide.dict, slide.anim)

        fresh = fresh or (IsEntityPlayingAnim(ped, slide.dict, slide.anim, 3) and phase >= startPhase and phase < 1.0)

        if fresh then
            stepScoot(ped, slide)
        end

        if queue then
            local double <const>, doublePhase <const> = getDoubleScoot(ped, slide, side, queue)

            if double then
                local target <const> = table.remove(queue, 1)

                m.EndMove()
                runScoot(ped, double, doublePhase)

                return target
            end
        end

        Wait(0)
    end
end

local function playScoots(ped, scoots, lib, target)
    local poseOffset <const> = target.pose - target.to
    local scooted = false

    while m.posing do
        Wait(0)
    end

    scootQueue = {}
    m.inTransition = true

    local freeDict <const> = GAME.RequestAnimDict(scoots.right.dict)

    while m.inUse do
        local start <const> = GetEntityCoords(ped)
        local side <const> = GetOffsetFromEntityGivenWorldCoords(ped, target.to.x, target.to.y, target.to.z).x < 0.0 and scoots.left or scoots.right
        local from <const> = scooted and start or start - poseOffset
        local slide = newScootSlide(side.dict, side.anim, 0.0, start, from, GetEntityHeading(ped), target)

        scooted = isScootReach(slide)

        local isDouble <const> = not scooted

        if isDouble then
            slide = newScootSlide(side.dict, side.double, 0.0, start, from, GetEntityHeading(ped), target)
            scooted = isScootReach(slide)
        end

        if scooted and isDouble then
            runScoot(ped, slide, 0.0)
        elseif scooted then
            target = runScoot(ped, slide, 0.0, side, scootQueue) or target
        end

        if scooted then
            while not scootQueue[1] and m.movesAsked > 1 and m.inUse do
                Wait(0)
            end
        end

        local following <const> = table.remove(scootQueue, 1)

        if not following then
            break
        end

        if not scooted then
            slideToPose(ped, lib, target.pose, target.rot)
        end

        target = following

        m.EndMove()
    end

    scootQueue = nil

    freeDict()

    return scooted, target
end

function m.GetScootReach()
    local scoot <const> = CFG.Objects.SitAnimation.scoots.right
    local freeDict <const> = GAME.RequestAnimDict(scoot.dict)
    local reach <const> = getClipTravel(scoot, 1.0)

    freeDict()

    return reach
end

function m.TriggerAnim(object, seatIndex, ped, transition)
    if object.stand then
        triggerStand(object)
        return
    end

    local isPlayer = not ped
    local animSelected = object.anim or m.animSelected
    local objData = CFG.Locations[object.cfgIdx]
    local isBedAnim, isLayAnim, isLoungerAnim = getSeatPose(object, seatIndex)

    local seatOffset = object.animOffset or m.SeatValue(objData.animOffset, seatIndex)
    local direction = object.direction or m.SeatValue(objData.direction, seatIndex)
    local sitOffset, sitDirection = seatOffset, direction or 180.0
    local isMovable = m.IsMovable(object)
    local presetEmote = object.emote
    local lib = CFG.Objects.SitAnimation
    local entryLib = nil

    if presetEmote == nil and isPlayer and m.UsesSitEmote(object, seatIndex) then
        presetEmote = m.GetSitPresetEmote()
        object.emote = presetEmote or false
    end

    if isLayAnim then
        lib = CFG.Objects.BenchLayAnimation
        seatOffset = seatOffset + lib.offset
        direction = lib.direction
    elseif isBedAnim then
        if animSelected == m.AnimTypes.SIT then
            lib = CFG.Objects.BedSitAnimation
        else
            lib = animSelected == m.AnimTypes.BED_BACK and CFG.Objects.BedBackAnimation or CFG.Objects.BedStomachAnimation
        end

        entryLib = CFG.Objects.BedBackAnimation
        direction = (direction or 0.0) + (lib.turn or 0.0)
    elseif isLoungerAnim then
        lib = objData.deckchair and CFG.Objects.DeckchairAnimation or CFG.Objects.LoungerAnimation
    elseif presetEmote then
        lib = { dict = presetEmote[1], anim = presetEmote[2] }
        entryLib = CFG.Objects.SitAnimation

        if presetEmote.options?.sitOffset then
            seatOffset = seatOffset + presetEmote.options.sitOffset
        end
    end

    direction = direction or 180.0

    if isPlayer and not m.inUse then
        m.inUse = true
        m.enteredSide = nil

        if isMovable then
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
            m.PlayerLastCoords = GetEntityCoords(object.id) - GetEntityForwardVector(object.id) + vector3(0, 0, 1)
        else
            FreezeEntityPosition(object.id, true)

            local start = CPlayer().Coords
            local startOffset = GetOffsetFromEntityGivenWorldCoords(object.id, start.x, start.y, start.z)
            local facing = math.rad(sitDirection)
            local fx, fy = -math.sin(facing), math.cos(facing)
            local depth = (startOffset.x - sitOffset.x) * fx + (startOffset.y - sitOffset.y) * fy

            m.PlayerLastCoords = GetOffsetFromEntityInWorldCoords(object.id, sitOffset.x + fx * depth, sitOffset.y + fy * depth, startOffset.z)
        end
    end

    if isPlayer then
        m.seatAnim = lib
    end

    ped = ped or CPlayer().Ped

    local placeAt = not object.dontAttach and not NetworkGetEntityIsNetworked(object.id)
    local enters <const> = lib.dict and (entryLib or lib).enters
    local isEnter <const> = not object.dontAttach and transition == m.Transitions.ENTER and enters
    local coords, rot

    local function attach()
        AttachEntityToEntity(ped, object.id, -1, seatOffset.x, seatOffset.y, seatOffset.z, 0.0, 0.0, direction, false, false, false, true, 2, true)
    end

    if placeAt then
        coords = GetOffsetFromEntityInWorldCoords(object.id, seatOffset.x, seatOffset.y, seatOffset.z)
        rot = GetEntityRotation(object.id) + vec3(0.0, 0.0, direction)

        FreezeEntityPosition(ped, true)
    elseif not object.dontAttach then
        rot = GetEntityRotation(object.id) + vec3(0.0, 0.0, direction)

        if not isEnter then
            attach()
        end
    end

    if lib.dict then
        local scoots <const> = (entryLib or lib).scoots
        local entryOffset <const> = entryLib and sitOffset or seatOffset
        local entryCoords <const> = GetOffsetFromEntityInWorldCoords(object.id, entryOffset.x, entryOffset.y, entryOffset.z)
        local isScoot <const> = placeAt and transition == m.Transitions.SCOOT

        if isEnter then
            local entered <const> = playEnter(ped, enters, entryCoords, rot.z)

            if not m.inUse then
                return
            end

            if not placeAt then
                FreezeEntityPosition(ped, false)
                attach()
            end

            transition = entered and entryLib and entryLib ~= lib and m.Transitions.SLIDE or m.Transitions.INSTANT
        end

        if isScoot then
            local target = { to = entryCoords, pose = coords, rot = rot }

            if scootQueue then
                scootQueue[#scootQueue + 1] = target

                return true
            end

            transition = m.Transitions.SLIDE

            if scoots then
                local scooted

                scooted, target = playScoots(ped, scoots, lib, target)
                coords, rot = target.pose, target.rot

                if scooted and not (entryLib and entryLib ~= lib) then
                    transition = m.Transitions.INSTANT
                end
            end

            if not m.inUse then
                m.inTransition = false

                return
            end
        end

        local freeDict = GAME.RequestAnimDict(lib.dict)

        if placeAt and transition == m.Transitions.SLIDE then
            slideToPose(ped, lib, coords, rot)
        elseif placeAt then
            TaskPlayAnimAdvanced(ped, lib.dict, lib.anim, coords.x, coords.y, coords.z, rot.x, rot.y, rot.z, 8.0, 1.0, -1, rageE.AnimationFlags.LOOPING, 0.0, 0, rageE.AIK.DISABLE_LEG_IK)
        else
            local blendIn <const> = transition == m.Transitions.SLIDE and rageE.BlendSpeed.REALLY_SLOW_BLEND_IN or 8.0

            TaskPlayAnim(ped, lib.dict, lib.anim, blendIn, 1.0, -1, rageE.AnimationFlags.LOOPING, 0.0, false, rageE.AIK.DISABLE_LEG_IK, false)
        end

        freeDict()

        if isScoot then
            m.inTransition = false
        end
    else
        TaskStartScenarioInPlace(ped, lib.anim, 0, false)
    end
end

local EXIT_PROBE_RADIUS <const> = 0.25

local function isExitClear(ped, object, exit)
    local from <const> = GetEntityCoords(ped)
    local to <const> = GetOffsetFromEntityInWorldCoords(ped, exit.offset.x, exit.offset.y, exit.offset.z)
    local handle <const> = StartShapeTestCapsule(
        from.x, from.y, from.z,
        to.x, to.y, to.z,
        EXIT_PROBE_RADIUS,
        rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
        object.id,
        rageE.TraceOptionFlags.OptionDefault
    )

    local status, hit

    repeat
        Wait(0)

        status, hit = GetShapeTestResult(handle)
    until status ~= rageE.ShapeTestStatus.ResultsNotready

    return not hit
end

local function findExit(ped, object)
    local fallback = nil

    for _, exit in ipairs(m.seatAnim.exits) do
        if isExitClear(ped, object, exit) then
            if exit.side == m.enteredSide then
                return exit
            end

            fallback = fallback or exit
        end
    end

    return fallback
end

local function playExit(ped, exit)
    local coords <const> = GetEntityCoords(ped)
    local heading <const> = GetEntityHeading(ped)

    if GetEntityAttachedTo(ped) ~= 0 then
        DetachEntity(ped, true, false)
    end

    FreezeEntityPosition(ped, true)

    local freeDict <const> = GAME.RequestAnimDict(exit.dict)
    local landing <const> = getClipRoot(exit, coords, heading, 1.0)

    playTransitionClip(ped, exit, coords, heading, rageE.BlendSpeed.INSTANT_BLEND_IN, 0.0, m.PlayerLastCoords.z - landing.z)

    freeDict()
end

function m.PlayGetUp(object)
    if not object.cfgIdx or m.IsMovable(object) then
        m.StandUp()

        return
    end

    m.inTransition = true

    if not m.seatAnim.exits then
        object.anim = getSeatPose(object, object.seatIndex) and m.AnimTypes.BED_BACK or object.anim
        object.emote = false

        m.TriggerAnim(object, object.seatIndex, nil, m.Transitions.SLIDE)
    end

    local ped <const> = CPlayer().Ped
    local exit <const> = findExit(ped, object)

    if exit then
        playExit(ped, exit)

        m.PlayerLastCoords = GetEntityCoords(ped)
    end

    m.inTransition = false

    if m.inUse then
        m.StandUp()
    end
end

local REMOTE_POSE_SLIDE_TIME <const> = 125
local followedSlides = {}

local function followSlide(player, slide)
    local ped <const> = GetPlayerPed(player)

    followedSlides[player] = slide

    while followedSlides[player] == slide and GetNetworkTimeAccurate() < slide.ending and not IsEntityPlayingAnim(ped, slide.dict, slide.anim, 3) do
        Wait(0)
    end

    local started <const> = GetGameTimer()

    while followedSlides[player] == slide and IsEntityPlayingAnim(ped, slide.dict, slide.anim, 3) do
        local elapsed <const> = GetGameTimer() - started

        if slide.kind == m.Slides.POSE then
            slidePed(ped, slide.from, slide.fromHeading, slide.to, slide.toHeading, math.min(elapsed / REMOTE_POSE_SLIDE_TIME, 1.0))

            if elapsed >= REMOTE_POSE_SLIDE_TIME then
                break
            end
        elseif slide.kind == m.Slides.SCOOT and GetNetworkTimeAccurate() < slide.ending then
            stepScoot(ped, slide)
        elseif GetNetworkTimeAccurate() < slide.ending then
            stepClipSlide(ped, slide, elapsed)
        else
            break
        end

        Wait(0)
    end

    if followedSlides[player] == slide then
        followedSlides[player] = nil
    end
end

AddStateBagChangeHandler("sitSeat", nil, function(bagName, _, seat)
    local player <const> = GetPlayerFromStateBagName(bagName)
    local slide <const> = seat?.slide

    if not slide or player == 0 or player == CPlayer().ID or GetNetworkTimeAccurate() >= slide.ending then
        return
    end

    m:Thread(function()
        followSlide(player, slide)
    end)
end)

function m.IsInUse()
    return m.inUse
end

function m.DisableStandUpNextFrame()
    m.standUpDisabledNextFrame = true
end
