--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("golf-gta5")
local CFG = m:CFG()

local npcs = Modules.Get("npcs")
local rageshit = Modules.Get("rageshit")

local parties = Modules.Get("player-parties")

local polyzone = Modules.Get("polyzone")

local ui = Modules.Get("ui")

local session = {}

local use <const> = GAME.GetControl('context_primary')

local function isGolfSessionValid()
    local party = parties.GetCurrentParty()
    return session ~= nil and party ~= nil and party.type == "golf"
end

local function initHeadsImages()
    m:Thread(function()
        for playerId, playerScore in pairs(session.leaderboard) do
            local playerPed = GetPlayerPed(GetPlayerFromServerId(playerId))

            local headShot = RegisterPedheadshot(playerPed)
            local i = 0

            while not IsPedheadshotReady(headShot) do
                if i > 6 then
                    break
                end

                i += 1
                Wait(1000)
            end

            playerScore.head = GetPedheadshotTxdString(headShot) or ""
            playerScore.headId = headShot
        end
    end)
end

local function setBallBlipColour(colour)
    session.blips.ballBlip:SetColour(colour)
    session.blips.ballPulseBlip:SetColour(colour)
end

local function unregisterCircuitBlips()
    for _, blip in pairs(session.blips) do
        blip:Remove()
    end
end

local function registerCircuitBlips(ball, flag)
    unregisterCircuitBlips()

    session.blips = {
        ballBlip = GAME.RegisterBlip(ball)
           :SetSprite(286)
           :SetName(i18n("golf_ball"))
           :SetColour(0)
           :SetScale(0.5)
           :SetAsShortRange(false)
           :Init(),

        ballPulseBlip = GAME.RegisterBlip(ball)
            :SetSprite(161)
            :SetName(i18n("golf_ball"))
            :SetColour(0)
            :SetScale(0.5)
            :SetAsShortRange(false)
            :Init(),

        holeBlip = GAME.RegisterBlip(flag)
           :SetSprite(358)
           :SetName(i18n("golf_course_hole"))
           :SetColour(6)
           :SetScale(0.5)
           :SetAsShortRange(false)
           :Init(),

        holePulseBlip = GAME.RegisterBlip(flag)
            :SetSprite(161)
            :SetName(i18n("golf_course_hole"))
            :SetColour(6)
            :SetScale(0.5)
            :SetAsShortRange(false)
            :Init(),
    }
end

local function ensureBallExist()
    if not DoesEntityExist(session.ball.entity) then
        session.ball.entity = GAME.SpawnObject(CFG.BallModel, session.ball.coords, false)
    end
end

local function setBallCoords(ball, coords, heading)
    SetEntityCoords(ball, coords.x, coords.y, coords.z)
    SetEntityRecordsCollisions(ball, true)
    SetEntityCollision(ball, true, true)
    SetEntityHasGravity(ball, true)
    FreezeEntityPosition(ball, true)
    PlaceObjectOnGroundProperly(ball)

    if heading then
        SetEntityHeading(ball, heading)
    end
end

local function createBallFlag(ballCoords, holeCoords)
    GAME.DeleteEntity(session.hole?.entity)
    local ball = GAME.SpawnObject(CFG.BallModel, ballCoords, false)
    setBallCoords(ball, ballCoords)

    local holeFlag = GAME.SpawnObject(CFG.FlagModel, holeCoords, false)
    FreezeEntityPosition(holeFlag, true)
    PlaceObjectOnGroundProperly(holeFlag)
    local holeFlagCoords = GetEntityCoords(holeFlag) + vector3(0.0, 0.0, 0.1)
    SetEntityCoords(holeFlag, holeFlagCoords.x, holeFlagCoords.y, holeFlagCoords.z)
    SetEntityRotation(holeFlag, 0.0, 0.0, 0.0)

    return ball, holeFlag
end

local function unregisterPedHeadshots()
    for _, playerScore in pairs(session.leaderboard) do
        UnregisterPedheadshot(playerScore.headId)
    end
end

local function unloadMinimap()
    UnlockMinimapPosition()
    UnlockMinimapAngle()
    SetMinimapGolfCourseOff()
    DisplayRadar(true)
end

local function initMinimap(circuitId)
    local minimapData = m.CIRCUITS_DATA[circuitId].minimap

    session.zoomRatio = math.ceil(1100 * minimapData.zoomRatio)
    LockMinimapPosition(minimapData.pos.x, minimapData.pos.y)
    LockMinimapAngle(minimapData.angle)

    DisplayRadar(true)
    ToggleStealthRadar(false)
    SetRadarBigmapEnabled(false, false)
    SetMinimapGolfCourse(circuitId)
end

local function initCircuit(circuitId)
    local ballCoords = CFG.GolfingZones.circuits[circuitId].ballCoords
    local holeCoords = CFG.GolfingZones.circuits[circuitId].holeCoords

    local ball, holeFlag = createBallFlag(ballCoords, holeCoords)

    session.currentHole = circuitId

    session.ball = {
        entity = ball,
        coords = ballCoords
    }
    session.hole = {
        entity = holeFlag,
        coords = holeCoords
    }

    registerCircuitBlips(ball, holeFlag)
    initMinimap(circuitId)
end

local function playGolfSound(audioName, entity)
    RequestScriptAudioBank('GOLF_I', 0)
    RequestScriptAudioBank('GOLF_2', 0)
    RequestScriptAudioBank('GOLF_3', 0)

    PlaySoundFromCoord(-1, audioName, GetEntityCoords(entity), '', false, 50, false)
    PlaySoundFromEntity(-1, audioName, entity, '', false, 0)
end

local function playShotSound()
    local PlayerPed = CPlayer().Ped
    local PlayerCoords = CPlayer().Coords

    local shapeTestHandle = StartShapeTestCapsule(PlayerCoords.x, PlayerCoords.y, PlayerCoords.z, PlayerCoords.x, PlayerCoords.y, PlayerCoords.z + -1.5, 2.0, 145, PlayerPed, 4)

    local shapeTestStatus, hit, endCoords, surfaceNormal, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    while shapeTestStatus == 1 do
        Wait(0)
        shapeTestStatus, hit, endCoords, surfaceNormal, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    end

    local material = m.MATERIALS[materialHash]
    local swingSound = material?.SWING or m.MATERIALS.TYPES.FAIRWAY.SWING

    playGolfSound(swingSound, PlayerPed)
end

local function loadPtfxAssets()
    if not HasNamedPtfxAssetLoaded("scr_minigamegolf") then
        RequestNamedPtfxAsset("scr_minigamegolf")
        while not HasNamedPtfxAssetLoaded("scr_minigamegolf") do
            Wait(0)
        end
    end

    SetPtfxAssetNextCall("scr_minigamegolf")
end

local function manageBallCourse(isStrokeInvoker)
    local lastMaterialHit, ballParticle, camera
    local ball = session.ball.entity
    local ballCoords = session.ball.coords
    local stillGoing = true

    local function ballCameraAction()
        m:Thread(function()
            StartScreenEffect('FocusOut', 100, false)
            PlaySoundFrontend(-1, 'FocusIn', 'HintCamSounds', false)

            local ballOffset = GetOffsetFromCoordAndHeadingInWorldCoords(ballCoords.x, ballCoords.y, ballCoords.z, GetEntityHeading(ball), 2.0, 0.0, 1.0)
            camera = GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', ballOffset, vec3(0.0, 0.0, GetEntityHeading(ball)), 90.0, true, 2)
            PointCamAtEntity(camera, ball, 0.0, 0.0, 0.0, true)
            ShakeCam(camera, 'HAND_SHAKE', 0.75)
            RenderScriptCams(true, true, 900, true, false, 0)

            Wait(500)
            while GetCamFov(camera) > 15.0 do
                local current = GetCamFov(camera)
                SetCamFov(camera, current - 1)
                Wait(5)
            end

            Wait(1000)
            SetCamFov(camera, 90.0)

            SetTimeout(1000, function()
                StopScreenEffect('FocusOut')
            end)

            while DoesCamExist(camera) do
                local newBallCoords = GetEntityCoords(ball)
                local camCoords = GetOffsetFromCoordAndHeadingInWorldCoords(newBallCoords.x, newBallCoords.y, newBallCoords.z, CPlayer().Ped, 2.0, 0.0, 1.0)
                SetCamCoord(camera, camCoords.x, camCoords.y, camCoords.z)
                Wait(0)
            end
        end)
    end

    local function ballActionEnd(isInHole)
        stillGoing = false
        session.focused = false
        FreezeEntityPosition(ball, true)
        if DoesParticleFxLoopedExist(ballParticle) then
            RemoveParticleFx(ballParticle)
            ballParticle = nil
        end

        RenderScriptCams(false, true, 900, true, false, 0)
        if DoesCamExist(camera) then
            GAME.DestroyCam(camera, false)
        end

        if isStrokeInvoker then
            local newBallCoords = GetEntityCoords(ball)
            if not session.polyzone:isPointInside(newBallCoords) then
                ui.ShowSplash(i18n("golf_out_of_bounds"), nil, 3000)

                Wait(2500)

                newBallCoords = ballCoords
            end
            session.isMyTurn = false
            m:EmitServer("strokeDone", isInHole, newBallCoords, GetEntityHeading(ball))
        end
    end

    local function handleBallImpact()
        PlaySoundFromEntity(-1, 'GOLF_BALL_IMPACT_FLAG_MASTER', session.ball?.entity, '', false, 0)
        ballActionEnd(true)
        GAME.DeleteEntity(session.ball?.entity)
    end

    local function checkBallStopped()
        local vecSpeed = GetEntityVelocity(session.ball.entity)
        local magnitude = math.sqrt((vecSpeed.x * vecSpeed.x) + (vecSpeed.y * vecSpeed.y) + (vecSpeed.z * vecSpeed.z))
        if magnitude < 0.25 then
            ballActionEnd()
        end
    end

    local function applyDifferentForces(materialHit)
        local curVel = GetEntityVelocity(session.ball.entity)
        curVel = curVel * -4.0

        local materialType = m.MATERIALS.IDS[materialHit]
        local material = m.MATERIALS.TYPES[materialType]
        if not material then return end

        local materialForce = material.FORCE_MULTIPLIER
        ApplyForceToEntity(session.ball.entity, 0, curVel.x * materialForce.x, curVel.y * materialForce.y, curVel.z * materialForce.z, 0.0, 0.0, 0.0, 0, false, false, true, false, true)
    end

    local function monitorBall()
        m:Thread(function()
            while stillGoing do
                Wait(m.GROUND_SLOWING_INTERVAL)

                local materialHit = GetLastMaterialHitByEntity(ball)
                if materialHit == 0 then goto continue end

                local nextVel = GetEntityVelocity(ball) * 0.9
                SetEntityVelocity(ball, nextVel.x, nextVel.y, nextVel.z)

                :: continue ::
            end
        end)
    end

    m:Thread(function()
        while stillGoing do
            local flagObj = session.hole.entity

            if not IsEntityInAir(ball) then
                if #(ballCoords - GetEntityCoords(flagObj)) < 0.30 then
                    handleBallImpact()
                    break
                end
            end

            if IsEntityTouchingEntity(ball, flagObj) then
                PlaySoundFromEntity(-1, 'GOLF_BALL_IMPACT_FLAG_MASTER', ball, '', false, 0)
                ballActionEnd(true)

                GAME.DeleteEntity(ball)
                break
            end

            if IsEntityInWater(ball) then
                PlaySoundFromEntity(-1, 'GOLF_BALL_IN_WATER_MASTER', ball, '', false, 0)
                loadPtfxAssets()
                local newBallCoords = GetEntityCoords(ball)
                StartParticleFxNonLoopedAtCoord('scr_golf_landing_water', newBallCoords.x, newBallCoords.y, newBallCoords.z, 0.0, 0.0, 0.0, 1.0, false, false, false)

                ui.ShowSplash(i18n("golf_ball_in_water"), nil, 3000)
                SetTimeout(2500, function()
                    setBallCoords(ball, ballCoords)
                    ballActionEnd()
                end)

                break
            end

            local materialHit = GetLastMaterialHitByEntity(ball)
            if materialHit ~= 0 then
                applyDifferentForces(materialHit)
            end

            lastMaterialHit = materialHit
            local materialType = m.MATERIALS.IDS[materialHit]
            local material = m.MATERIALS.TYPES[materialType]

            if material?.VFX then
                loadPtfxAssets()
                local newBallCoords = GetEntityCoords(ball)
                StartParticleFxNonLoopedAtCoord(material.VFX, newBallCoords.x, newBallCoords.y, newBallCoords.z, 0.0, 0.0, 0.0, 1.0, false, false, false)
            end

            if material?.SFX then
                playGolfSound(material.SFX, ball)
            end

            checkBallStopped()

            Wait(0)
        end
    end)

    ballCameraAction()

    loadPtfxAssets()
    ballParticle = StartParticleFxLoopedOnEntity("scr_golf_ball_trail", ball, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
    SetParticleFxLoopedColour(ballParticle, (240.0 / 255.0), (200.0 / 255.0), (80.0 / 255.0), false)

    monitorBall()
end

local function playGolfAnimation(plyPed, animDict, animName, duration, flags, speed)
    speed = speed or 1.0
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(plyPed, animDict, animName, speed, -1.0, duration, flags, 0.0, false, false, false)
    return freeAnimDict
end

local function playShotAnimation(playerPed, power)
    local anim = power > 0.65 and m.ANIMS.RELEASE_HIGH or m.ANIMS.RELEASE_LOW
    playGolfAnimation(playerPed, "mini@golf", anim, -1, 0, 8.0)

    local freeze = true
    m:ThreadNow(function()
        while freeze do
            SetEntityAnimCurrentTime(playerPed, "mini@golf", anim, 0.0)
            Wait(0)
        end
    end)

    Wait(150)
    freeze = false
    Wait(200)
end

local function calculateHitStrength(power)
    local clubStrength = m.CLUB_STRENGHT
    return clubStrength * power, clubStrength * power, (clubStrength * power) / 2
end

local function rotateShot(moveType)
    local ball = session.ball.entity
    local curHeading = GetEntityHeading(ball)
    local rotateSpeed = CFG.RotateSpeed

    if curHeading >= 360.0 then
        curHeading = 0.0
    end

    if moveType then
        SetEntityHeading(ball, curHeading - rotateSpeed)
    else
        SetEntityHeading(ball, curHeading + rotateSpeed)
    end
end

local function openGolfMenu(npc)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    npc:PlaySpeech("GENERIC_HI", "SPEECH_PARAMS_FORCE")
    npc:SetFocused(true)

    local menu = parties.CreatePartyMenu("golf", npc, nil, function(refreshMenu)
        m:TriggerServerCallback("createGolfSession", function(errorCode)
            if errorCode then
                GAME.Notification(CFG.Errors[errorCode])
                return refreshMenu()
            end

            GAME.Notification(i18n("golf_game_created"))
            PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")
            refreshMenu()
        end)
    end, function(_, goingToMenu)
        if goingToMenu then return end
        npc:PlaySpeech("GENERIC_BYE", "SPEECH_PARAMS_FORCE")
        npc:SetFocused(false)
    end)

    menu:Show(true)
end

local function addTempStrokeToPlayer(playerId)
    local playerScore = session.leaderboard[playerId]
    if not playerScore then return end

    playerScore.tempStrokes = playerScore.tempStrokes and playerScore.tempStrokes + 1 or 1
end

local function swing(power, isStrokeInvoker)
    local ball = session.ball.entity
    local ballCoords = session.ball.coords

    addTempStrokeToPlayer(session.playerTurn, session.currentHole)

    if isStrokeInvoker then
        local PlayerPed = CPlayer().Ped
        playShotAnimation(PlayerPed, power)
        FreezeEntityPosition(PlayerPed, false)

        local p = promise.new()
        m:TriggerServerCallback("stroke", function()
            p:resolve()
        end, power, GetEntityHeading(ball))

        Citizen.Await(p)
    end

    playShotSound()
    setBallBlipColour(81)

    local off = GetOffsetFromCoordAndHeadingInWorldCoords(ballCoords.x, ballCoords.y, ballCoords.z, GetEntityHeading(ball), 20.0, 0.0, 0.0)
    local di = (ballCoords - off) / 10
    FreezeEntityPosition(ball, false)
    Wait(0)
    SetObjectPhysicsParams(ball, -1.0, -1.0, 0.0, 0.0, 0.01, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0)

    local s1, s2, s3 = calculateHitStrength(power)
    ApplyForceToEntity(ball, 1, di.x * s1, di.y * s2, s3, 0.0, 0.0, 0.0, 0, false, true, true, false, true)

    manageBallCourse(isStrokeInvoker)
    setBallBlipColour(0)
end

local function createFocusedThread()
    local PlayerPed = CPlayer().Ped

    local ball = session.ball.entity
    m:EmitServer("setGolfClub")

    FreezeEntityPosition(PlayerPed, true)
    AttachEntityToEntity(PlayerPed, ball, 20, 0.4, -0.83, 0.99, 0.0, 0.0, 0.0, false, false, false, false, 1, true)
    local freeAnimDict = playGolfAnimation(PlayerPed, "mini@golf", "iron_swing_intro_high", -1, 1)

    rotateShot(false)

    local ballCoords = GetEntityCoords(ball)

    local power = 0.1
    local isPowerDecreasing = false
    local lastPowerTick = GetGameTimer()
    local powerTickRate = 0

    local canChargePower = not use:IsPressed()

    while true do
        PlayerPed = CPlayer().Ped

        SetEntityAnimSpeed(PlayerPed, "mini@golf", "iron_swing_intro_high", 0.0)
        SetEntityAnimCurrentTime(PlayerPed, "mini@golf", "iron_swing_intro_high", 0.0)

        local heading = GetEntityHeading(ball)
        local headingRad = math.rad(heading)
        local invertedHeadingRad = headingRad + math.pi

        local endCoords = vec3(
            ballCoords.x + 10 * math.cos(invertedHeadingRad),
            ballCoords.y + 10 * math.sin(invertedHeadingRad),
            ballCoords.z + 2
        )

        if canChargePower then
            if session.isChargingPower then
                if GetGameTimer() - lastPowerTick > powerTickRate then
                    lastPowerTick = GetGameTimer()

                    if not isPowerDecreasing then
                        power = math.min(power + m.POWER_INCREMENT, 1.0)
                        isPowerDecreasing = power == 1.0
                    else
                        power = math.max(power - m.POWER_INCREMENT, 0.0)
                        isPowerDecreasing = power ~= 0.0
                    end

                    session.power = power
                end

                local animForce = math.min(power, 0.95)
                SetEntityAnimCurrentTime(PlayerPed, "mini@golf", "iron_swing_intro_high", animForce)

                if not use:IsPressed() then
                    session.isChargingPower = false
                    DetachEntity(PlayerPed, true, false)

                    ClearPedTasks(PlayerPed)

                    if not session.isMyTurn then return end

                    PlaySoundFrontend(-1, "GOLF_BIRDIE", "HUD_AWARDS")
                    Wait(250)
                    swing(power, true)

                    break
                end
            else
                GAME.HelpText(i18n("golf_hold_to_hit"))

                if use:IsPressed() then
                    session.isChargingPower = true
                end
            end
        else
            if not use:IsPressed() then
                canChargePower = true
            end
        end

        if IsControlPressed(0, 34) then
            rotateShot(false)
        end

        if IsControlPressed(0, 35) then
            rotateShot(true)
        end

        DrawLine(ballCoords.x, ballCoords.y, ballCoords.z, endCoords.x, endCoords.y, endCoords.z, 255, 0, 0, 255)
        local holeCoords = session.hole.coords
        DrawMarker(1, holeCoords.x, holeCoords.y, holeCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 150.0, 255, 96, 84, 185, true)

        Wait(0)
    end

    freeAnimDict()
end

local function startSessionThread()
    m:Thread(function()
        while isGolfSessionValid() do
            local focusPressed <const> = use:JustPressed()

            local ball = session.ball?.entity
            local ballCoords = session.ball?.coords or 0
            local dstToBall = #(CPlayer().Coords - ballCoords)

            if session.isGameOver then goto skip end

            if session.isInWaitingList then
                GAME.MissionText(i18n("golf_waiting_next_hole"))
                goto skip
            end

            if not session.isMyTurn then
                GAME.MissionText(i18n("golf_wait_your_turn"))
                goto skip
            end

            if dstToBall > 2.0 and IsEntityPositionFrozen(ball) then
                GAME.MissionText(i18n("golf_go_to_ball"))
                local _ballCoords = GetEntityCoords(ball)
                DrawMarker(1, _ballCoords.x, _ballCoords.y, _ballCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 150.0, 255, 255, 255, 185, true)
                goto skip
            end

            if not session.focused then
                GAME.HelpText(i18n("golf_press_to_position"))

                if focusPressed then
                    session.focused = true
                    createFocusedThread()
                end
                goto skip
            end

            :: skip ::

            Wait(0)
        end

        GAME.DeleteEntity(session.ball?.entity)
        GAME.DeleteEntity(session.hole?.entity)
        session.polyzone:destroy()
        unregisterCircuitBlips()
        unloadMinimap()
        unregisterPedHeadshots()

        table.wipe(session)
    end)
end

local function addScoreToPlayer(playerId, circuitId, strokes)
    local playerScore = session.leaderboard[playerId]
    if not playerScore then return end

    local parForCircuit = m.CIRCUITS_DATA[circuitId].par

    playerScore.holes[circuitId] = strokes

    playerScore.totalStrokes += strokes
    playerScore.score += (strokes - parForCircuit)

    playerScore.tempStrokes = 0
end

local function getColorForScore(score)
    if score > 5 then
        return 6
    elseif score > 0 then
        return 7
    elseif score < 0 then
        return 19
    elseif score < -5 then
        return 18
    end

    return 2
end

local function startUiThread()
    initHeadsImages()

    m:Thread(function()
        local scaleform = SEED.Classes.Scaleform('golf')
        scaleform:Init()
        while isGolfSessionValid() do
            SetRadarZoom(session.zoomRatio)
            rageshit.PauseRadarZoomNextFrame()

            local currentHole = session.currentHole or 1
            local playerTurn = session.playerTurn
            local tempStrokes = session.leaderboard[playerTurn]?.tempStrokes or 0

            SetScriptGfxDrawOrder(1)
            scaleform:Call("SET_SCOREBOARD_TITLE", "Golf", i18n("hole"), "Par", i18n("score"), i18n("golf_hole_in_one"), i18n("golf_under_par"), i18n("golf_over_par"), "1", "2", "3", "4", "5", "6", "7", "8", "9")
            scaleform:Call("COURSE_PAR", m.CIRCUITS_DATA[1].par, m.CIRCUITS_DATA[2].par, m.CIRCUITS_DATA[3].par, m.CIRCUITS_DATA[4].par, m.CIRCUITS_DATA[5].par, m.CIRCUITS_DATA[6].par, m.CIRCUITS_DATA[7].par, m.CIRCUITS_DATA[8].par, m.CIRCUITS_DATA[9].par, m.CIRCUITS_DATA.TOTAL_PAR)
            scaleform:Call("SET_HOLE_DISPLAY", i18n("golf_hole_number", currentHole), "Par " .. m.CIRCUITS_DATA[currentHole].par, i18n("golf_strokes_count", tempStrokes))

            if IsControlPressed(0, 20) or session.isGameOver then
                DisplayRadar(false)
                local i = 0
                for playerId, playerScore in pairs(session.leaderboard) do
                    local eState = m.PLAYERCARD_STATES.NONE
                    if playerId == playerTurn then
                        eState = m.PLAYERCARD_STATES.HIGHLIGHT
                    end
                    scaleform:Call("SET_SCOREBOARD_SLOT", i, eState, playerScore.displayName, "", "PLAYER_READY", 1, playerScore.totalStrokes .. " (" .. tostring(playerScore.score) .. ")", getColorForScore(playerScore.score), playerScore.holes[1], playerScore.holes[2], playerScore.holes[3], playerScore.holes[4], playerScore.holes[5], playerScore.holes[6], playerScore.holes[7], playerScore.holes[8], playerScore.holes[9])
                    i += 1
                end
                scaleform:Call("SET_DISPLAY", 16)
                scaleform:Draw()
                Wait(0)
                goto continue
            elseif IsControlJustReleased(0, 20) then
                DisplayRadar(true)
            end

            local power = session.power

            scaleform:Call("SET_DISPLAY", 9)

            local i = 1
            for playerId, playerScore in pairs(session.leaderboard) do
                local eState = m.PLAYERCARD_STATES.NONE
                if playerId == playerTurn then
                    eState = m.PLAYERCARD_STATES.HIGHLIGHT
                end
                scaleform:Call("SET_PLAYERCARD_SLOT", i, eState, playerScore.displayName, "", playerScore.head, playerScore.head, 1, tostring(playerScore.score), getColorForScore(playerScore.score))
                i += 1
            end

            if use:IsPressed() and session.isChargingPower then
                scaleform:Call('SWING_METER_TRANSITION_IN')
                scaleform:Call('SWING_METER_POSITION', 0.65, 0.55)
                scaleform:Call('SWING_METER_SET_FILL', true, power, true)
                scaleform:Call('SWING_METER_SET_MARKER', true, power, false)
            elseif session.isChargingPower then
                scaleform:Call('SWING_METER_TRANSITION_OUT')
            end

            scaleform:Draw()
            Wait(0)
            :: continue ::
        end
        scaleform:Destroy()
    end)
end

local function startGameThreads()
    startUiThread()
    startSessionThread()
end

local function startGame(playerTurnId, leaderboard, isInWaitingList)
    session = {
        leaderboard = leaderboard,
        playerTurn = playerTurnId,
        isMyTurn = playerTurnId == CPlayer().ServerID,
        focused = false,
        power = 0,
        blips = {},
        polyzone = polyzone.PolyZone:Create(m.GOLF_ZONE, {
            name = "golf",
            gridDivisions = 100,
        })
    }

    if isInWaitingList then
        session.isInWaitingList = true
        initMinimap(1)
    else
        initCircuit(1)
    end
end

local function checkPlayerDeath(playerServerId, coords, heading)
    local playerId = GetPlayerFromServerId(playerServerId)

    if IsPlayerDead(playerId) then
        local wasMyTurn = session.isMyTurn

        if wasMyTurn then
            session.isMyTurn = false
        end

        ui.ShowSplash(i18n("golf_player_ko"), nil, 3000)
        addTempStrokeToPlayer(session.playerTurn, session.currentHole)
        Wait(2500)

        if wasMyTurn then
            m:EmitServer("strokeDone", false, coords, heading)
        end
    end
end

m:OnNet("replicateStroke", function(ballPower, ballHeading)
    SetEntityHeading(session.ball.entity, ballHeading)
    swing(ballPower, false)
end)

m:OnNet("ballIn", function(strokerId, strokes)
    local playerScore = session.leaderboard[strokerId]
    if not playerScore then return end

    addScoreToPlayer(strokerId, session.currentHole, strokes)

    ui.ShowSplash(i18n("golf_point_scored"), strokes > 1 and i18n("golf_scored_in_strokes", playerScore.displayName, strokes) or i18n("golf_scored_in_stroke", playerScore.displayName, strokes), 4500)
    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET")
    PlaySoundFrontend(-1, "Criminal_Damage_High_Value", "GTAO_FM_Events_Soundset")
end)

m:OnNet("inWaitingList", function()
    session.isInWaitingList = true
end)

m:OnNet("nextPlayer", function(playerTurnId, newCircuit, lastBallPos, playerTurnUsername)
    session.isInWaitingList = false
    session.playerTurn = playerTurnId
    session.isMyTurn = playerTurnId == CPlayer().ServerID

    if newCircuit then
        GAME.Notification(i18n("golf_new_hole", newCircuit))
        initCircuit(newCircuit)
        return
    end

    GAME.Notification(i18n("golf_player_turn", playerTurnUsername))

    local heading = nil
    if lastBallPos?.pos then
        session.ball.coords = lastBallPos.pos
        heading = lastBallPos.heading
    else
        session.ball.coords = CFG.GolfingZones.circuits[session.currentHole].ballCoords
    end

    local ballCoords = session.ball.coords

    ensureBallExist()
    setBallCoords(session.ball.entity, ballCoords, heading)
    checkPlayerDeath(playerTurnId, ballCoords, heading)
end)

m:OnNet("setBallCoords", function(position, heading)
    setBallCoords(session.ball.entity, position, heading)
end)

m:OnNet("golfSessionStarted", function(playerTurnId, leaderboard, isInWaitingList)
    startGame(playerTurnId, leaderboard, isInWaitingList)
    startGameThreads()
end)

m:OnNet("gameOver", function()
    session.isGameOver = true
end)

m:OnStart(function()
    unloadMinimap()

    local npcCoords <const> = CFG.GolfingZones.npcCoords

    GAME.RegisterBlip(npcCoords.xyz)
        :SetSprite(109)
        :SetName(i18n("golf"))
        :Init()

    local golfNpc = nil
    golfNpc = npcs.CreateLocalNpc(CFG.NpcModel, npcCoords.xyz, npcCoords.w, i18n("golf_manager"), function(npc)
        openGolfMenu(golfNpc)
    end)

    golfNpc:on("streamedIn", function(pedHandle)
        GiveWeaponToPed(pedHandle, CFG.GolfClubWeapon, 1, false, true)
        SetCurrentPedWeapon(pedHandle, CFG.GolfClubWeapon, true)
        SetPedCurrentWeaponVisible(pedHandle, true)
    end)
end)

SEED.On("playerDied", function()
    if not isGolfSessionValid() or not session?.isMyTurn then return end
    checkPlayerDeath(CPlayer().ServerID, session.ball.coords, session.heading)
end)

if DEV then
    RegisterCommand("golf",function()
        openGolfMenu(nil, 1)
    end)
end