--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("arm-wrestling-gta5")
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local parties = Modules.Get('player-parties')

local rageMenu = Modules.Get('rage-menu')

local ui = Modules.Get('ui')

local ERRORS <const> = {
    [0x1] = "generic_error",
    [0x2] = "alr_party",
    [0x3] = "pl_alr_party",
    [0x4] = "table_alr_party",
}

local modelTarget = nil

local session = nil

local function getTableNode(nodeId)
    local manager = worldEditorMod.GetNodeManager('arm-wrestlings')
    return manager and manager:GetNode(nodeId) or nil
end

local function getIntroCameraHeading(table, tableHeading)
    if table.inverseCam then
        return tableHeading - 180.0
    end

    return tableHeading
end

local function getCoordsFromTableOffset(table, offset, tableHeading)
    local entityCoords = table.coords

    local headingRad = tableHeading * math.pi / 180.0

    return vec3(
        entityCoords.x + (offset.x * math.cos(headingRad)) - (offset.y * math.sin(headingRad)),
        entityCoords.y + (offset.y * math.cos(headingRad)) + (offset.x * math.sin(headingRad)),
        entityCoords.z + offset.z
    )
end

local function getWrestlerFightCoords(playerType, table, tableHeading)
    local offset = playerType == "champion" and vec3(0.59, -0.12, 0.0) or vec3(-0.59, 0.12, 0.0)
    return getCoordsFromTableOffset(table, offset, tableHeading)
end

local function setupWrestler(playerType, table, ped, tableHeading)
    local attachmentCoords = getWrestlerFightCoords(playerType, table, tableHeading)
    local deltaHeading = playerType == "champion" and 90 or -90.0

    session.attachment = GAME.SpawnObject(CFG.AttachmentModel, attachmentCoords, false, false, true)
    local attachment = session.attachment

    SetEntityHeading(attachment, tableHeading + deltaHeading)
    FreezeEntityPosition(attachment, true)
    SetEntityVisible(attachment, false, false)
    AttachEntityToEntity(ped, attachment, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, false, 2, true)
end

local function isSessionValid()
    local party = parties.GetCurrentParty()
    return session ~= nil and party ~= nil and party.type == "arm_wrestling"
end

local function initSession(zoneId)
    session = {
        zoneIdx = zoneId,
        players = {},
    }

    local zoneNode = getTableNode(zoneId)
    if not zoneNode then
        return
    end

    m:Thread(function()
        while isSessionValid() do
            if #(CPlayer().Coords - zoneNode.coords) > 8.0 then
                parties.LeaveParty()
            end

            Wait(1000)
        end
    end)
end

local function getColorForScore(score)
    if score >= 10 then
        return 6
    elseif score > 5 then
        return 18
    elseif score > 0 then
        return 19
    end

    return 2
end

local function unregisterPedHeadshots()
    for _, headshot in pairs(session.heads.unregisterTable) do
        UnregisterPedheadshot(headshot)
    end
end

local function initHeadsImages()
    m:Thread(function()
        if not session.heads then
            session.heads = {
                actives = {},
                cache = {},
                unregisterTable = {}
            }
        end

        local heads = session.heads

        for playerType, playerServerId in pairs(session.players) do
            local cachedHead = heads.cache[playerServerId]
            if cachedHead then
                heads.actives[playerType] = cachedHead
                goto continue
            end

            local playerPed = GetPlayerPed(GetPlayerFromServerId(playerServerId))

            local headShot = RegisterPedheadshot(playerPed)
            local try = 0
            while not IsPedheadshotReady(headShot) do
                if try > 6 then
                    break
                end

                try += 1
                Wait(1000)
            end

            heads.actives[playerType] = GetPedheadshotTxdString(headShot) or ""
            heads.cache[playerServerId] = heads.actives[playerType]
            heads.unregisterTable[playerServerId] = headShot

            :: continue ::
        end
    end)
end

local function endGameLogic(entity)
    GAME.DeleteEntity(session.attachment)
    SetCamActive(session.cam, false)
    GAME.DestroyCam(session.cam)
    RenderScriptCams(0, true, false)
    FreezeEntityPosition(entity, false)
    DisplayRadar(true)

    if session.animDict then
        session.animDict()
        session.animDict = nil
    end
end

local function lerpAnimTime(entity, animDict, animName, fromTime, toTime, duration, mustClean)
    m:ThreadNow(function()
        local startTime = GetGameTimer()
        local endTime = startTime + duration

        while true do
            local currentTime = GetGameTimer()
            if currentTime >= endTime then
                SetEntityAnimSpeed(entity, animDict, animName, 0.0)
                SetEntityAnimCurrentTime(entity, animDict, animName, toTime)
                break
            else
                local progress = (currentTime - startTime) / duration
                local interpolatedTime = fromTime + (toTime - fromTime) * progress
                SetEntityAnimSpeed(entity, animDict, animName, 0.0)
                SetEntityAnimCurrentTime(entity, animDict, animName, interpolatedTime)
            end

            Wait(0)
        end

        if mustClean then
            endGameLogic(entity)
        end
    end)
end


local function startGameThread()
    session.gameRunning = true
    local playerPed = CPlayer().Ped
    local animName = session.localType == 'champion' and "sweep_a" or "sweep_b"
    session.animDict = m.PlayWrestlingAnim("mini@arm_wrestling", animName, 1)

    SetEntityAnimCurrentTime(playerPed, "mini@arm_wrestling", animName, 0.5)
    Wait(50)
    SetEntityAnimSpeed(playerPed, "mini@arm_wrestling", animName, 0.0)
    SetEntityAnimCurrentTime(playerPed, "mini@arm_wrestling", animName, 0.5)

    local score = 0

    m:Thread(function()
        local hasPressedLeft = false

        local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()
        instructionalButtonsMgr:Add(i18n("arm_wrestling_push"), {34, 35})

        instructionalButtonsMgr:Refresh()
        instructionalButtonsMgr:Visible(true)

        while session.gameRunning do
            instructionalButtonsMgr:Draw()

            if not hasPressedLeft then
                if IsControlJustReleased(0, 34) then
                    hasPressedLeft = true
                end
            else
                if IsControlJustReleased(0, 35) then
                    hasPressedLeft = false
                    score += 1
                end
            end

            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)

    Wait(1000)
    m:Thread(function()
        while session.gameRunning do
            if not session.gameRunning then
                break
            end

            IO.Debug('Update arm wrestling score', score)
            m:EmitServer("updateScore", score)
            score = 0
            Wait(1000)
        end
    end)
end

local function startUiThread()
    initHeadsImages()

    if session.isUiRunning then
        return
    end

    m:Thread(function()
        session.isUiRunning = true
        local timerScaleform = SEED.Classes.Scaleform('countdown')
        timerScaleform:Init()

        RequestScriptAudioBank("HUD_321_GO")
        local head = session.heads.actives

        while isSessionValid() do
            local timer = session.timer
            if timer then
                timerScaleform:Call("SET_MESSAGE", timer)
            end

            timerScaleform:Draw()
            Wait(0)
        end

        ReleaseNamedScriptAudioBank("HUD_321_GO")
        unregisterPedHeadshots()
        timerScaleform:Destroy()
        session = nil
    end)
end

local function assignLocalType(championId, challengerId)
    local localPlayerId = CPlayer().ServerID
    local typeToAssign
    if localPlayerId == championId then
        typeToAssign = "champion"
    elseif localPlayerId == challengerId then
        typeToAssign = "challenger"
    end

    session.localType = typeToAssign
end

local function playIntroCamScene(table, tableHeading)
    SEED.DoScreenFadeOut(300)
    Wait(2000)
    SEED.DoScreenFadeIn(6000)
    local camHeading = getIntroCameraHeading(table, tableHeading)

    local sceneId = CreateSynchronizedScene(table.coords.x, table.coords.y, table.coords.z, 0.0, 0.0, camHeading + 180.0)
    session.cam = GAME.CreateCam('DEFAULT_ANIMATED_CAMERA', false)

    DisplayRadar(false)

    local cam = session.cam
    PlaySynchronizedCamAnim(cam, sceneId, "aw_ig_intro_cam", "mini@arm_wrestling")
    SetCamActive(cam, true)
    RenderScriptCams(true, false)
end

local function setWrestleCam(ped)
    GAME.DestroyCam(session.cam)
    session.cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)

    local cam = session.cam
    AttachCamToEntity(cam, CPlayer().Ped, -0.8117, -0.1240, 0.0094, true)
    PointCamAtPedBone(cam, ped, 31086)
    SetCamFov(cam, 31.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false)
end

local function initTimer()
    if session.timer then
        return
    end

    session.timer = 3

    PlaySoundFrontend(-1, "3_2_1_NON_RACE", "HUD_MINI_GAME_SOUNDSET", true)
    local sessionPlayers = session.players
    local localId = CPlayer().ServerID

    m:Thread(function()
        Wait(1000)

        session.timer = 2
        PlaySoundFrontend(-1, "3_2_1_NON_RACE", "HUD_MINI_GAME_SOUNDSET", true)
        Wait(1000)

        session.timer = 1
        PlaySoundFrontend(-1, "3_2_1_NON_RACE", "HUD_MINI_GAME_SOUNDSET", true)
        Wait(1000)

        session.timer = "GO"
        PlaySoundFrontend(-1, "GO_NON_RACE", "HUD_MINI_GAME_SOUNDSET", true)
        session.timer = nil

        if localId == sessionPlayers.champion or localId == sessionPlayers.challenger then
            startGameThread()
        end
    end)
end

local function startPedScene(table, playerType, playerServerId, tableHeading)
    local ped = GetPlayerPed(GetPlayerFromServerId(playerServerId))
    local opponentTurn = nil
    Wait(100)

    FreezeEntityPosition(ped, true)

    local isChampion = playerType == "champion"
    local faceType = isChampion and 'a' or 'b'
    if CPlayer().ServerID == playerServerId then
        setupWrestler(playerType, table, ped, tableHeading)
    else
        opponentTurn = ped
    end

    Wait(1000)

    GAME.RequestAnimDict("mini@arm_wrestling")
    local taskName = isChampion and "arm_wrestling_sweep_paired_a_rev3" or "arm_wrestling_sweep_paired_b_rev3"
    TaskMoveNetworkByName(ped, taskName, 0, true, "mini@arm_wrestling", 0)
    Wait(1000)

    RequestTaskMoveNetworkStateTransition(ped, "Walk")
    Wait(2000)

    TaskPlayAnim(CPlayer().Ped, "mini@arm_wrestling", ("nuetral_idle_%s_face"):format(faceType), 1.0, -1.0, -1, 32, 0.0, false, false, false)
    Wait(2000)

    RequestTaskMoveNetworkStateTransition(ped, "Approach")
    Wait(2000)

    TaskPlayAnim(CPlayer().Ped, "mini@arm_wrestling", ("idle_to_nuetral_%s_face"):format(faceType), 1.0, -1.0, -1, 33, 0.0, false, false, false)
    Wait(3000)

    RequestTaskMoveNetworkStateTransition(ped, "Running")
    SetTaskMoveNetworkSignalFloat(ped, "Phase", 0.5)

    if opponentTurn then
        setWrestleCam(ped)
    end

    initTimer()
end

local function startEntrance()
    local party = parties.GetCurrentParty()
    local table = getTableNode(session.zoneIdx)
    local tableHeading = party.extra.tableHeading

    for playerType, playerServerId in pairs(session.players) do
        m:Thread(function()
            startPedScene(table, playerType, playerServerId, tableHeading)
        end)
    end

    playIntroCamScene(table, tableHeading)
end

local function playProgressAnimation(isStrongest, endGame)
    local playerPed = CPlayer().Ped
    local isChampion = session.localType == "champion"
    local animName = isChampion and "sweep_a" or "sweep_b"
    local currentAmount = GetEntityAnimCurrentTime(playerPed, "mini@arm_wrestling", animName)
    local goalAmount = currentAmount

    local increment = (1 / ((CFG.NbRounds or 10) * 2))

    if isChampion then
        if not isStrongest then
            increment *= -1
        end
    else
        if isStrongest then
            increment *= -1
        end
    end

    goalAmount += increment

    PlayFacialAnim(playerPed, "electrocuted_1", "facials@gen_male@base")
    lerpAnimTime(playerPed, "mini@arm_wrestling", animName, currentAmount, goalAmount, 1000, endGame)
    SetEntityAnimSpeed(playerPed, "mini@arm_wrestling", animName, 0.0)
end

local function joinArmWrestling(entity)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local table <const> = entity
    local tableNodeId

    local tableCoords <const> = GetEntityCoords(table)
    local tableHeading = GetEntityHeading(table)

    local manager = worldEditorMod.GetNodeManager('arm-wrestlings')
    if manager then
        for _, node in pairs(manager:GetAllNodes()) do
            if node.coords and #(tableCoords.xy - node.coords.xy) <= 2.0 then
                tableNodeId = node.id
                break
            end
        end
    end

    if not tableNodeId then
        GAME.Notification(i18n("arm_wrestling_table_unplayable"))
        return
    end

    m:TriggerServerCallback("createOrJoinArmWrestlingSession", function(err)
        if err then
            GAME.Notification(i18nU(ERRORS[err]))
            return
        end

        PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")

        parties:On('playerJoined', function(playerId, playerLeaderboard, playerPartyState)
            parties.StartParty()
        end)

        parties:On('partyRemoved', function()
            parties:RemoveListeners('playerJoined')
            parties:RemoveListeners('partyRemoved')
        end)
    end, tableNodeId, tableHeading)
end

m:OnNet("matchEnd", function(winnerType)
    session.gameRunning = false
end)

m:OnNet("roundResult", function(strongestId, wrestlerType, haveGameWinner)
    if not session?.gameRunning then
        return
    end

    local isStrongest = strongestId == CPlayer().ServerID

    playProgressAnimation(isStrongest, haveGameWinner)
    if not haveGameWinner then
        return
    end

    session.gameRunning = false
    Wait(1000)

    local winnerAnim = ''
    local loserAnim = ''
    if wrestlerType == "champion" then
        winnerAnim = 'a'
        loserAnim = 'b'
    else
        winnerAnim = 'b'
        loserAnim = 'a'
    end

    ClearPedTasksImmediately(CPlayer().Ped)

    local animName = ''
    if isStrongest then
        ui.ShowSplash(i18n("arm_wrestling_won"), nil, 3000)
        animName = ('win_%s_ped_%s'):format(winnerAnim, winnerAnim)
    else
        ui.ShowSplash(i18n("arm_wrestling_lost"), nil, 3000)
        animName = ('win_%s_ped_%s'):format(winnerAnim, loserAnim)
    end

    GAME.RequestAnimDict("mini@arm_wrestling")
    TaskPlayAnim(CPlayer().Ped, "mini@arm_wrestling", animName, 8.0, -8.0, 5000, rageE.AF.UPPERBODY, 0.0, false, false, false)
end)

m:OnNet("startArmWrestling", function(zoneIdx, championId, challengerId)
    if not session then
        initSession(zoneIdx)
    end

    local sessionPlayers = session.players

    sessionPlayers.champion = championId
    sessionPlayers.challenger = challengerId

    assignLocalType(championId, challengerId)

    startUiThread()
    startEntrance()
end)

local function refreshTarget()
    if modelTarget then
        modelTarget:Destroy()
        modelTarget = nil
    end

    local models = CFG.PropModel or {}

    if #models == 0 then
        return
    end

    modelTarget = target.Model(models, { distance = 2.0 })
    modelTarget:AddOption(i18n("arm_wrestling"), "handshake")
        :on("select", function(ctx)
            joinArmWrestling(ctx.entity)
        end)
        :UnlockWhen(function()
            return not session?.gameRunning, i18n('arm_wrestling_in_progress')
        end)
end

m:On('settingsInit', refreshTarget)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'PropModel') then
        refreshTarget()
    end
end)