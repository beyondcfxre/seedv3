--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local COMPATIBLE_WEAPON_GROUPS <const> = {
    [`GROUP_RIFLE`] = true,
    [`GROUP_SHOTGUN`] = true
}

local STRIKE_DICT <const> = 'melee@rifle@streamed_core'
local STRIKE_CLIP <const> = 'rifle_idle_whip'
local STRIKE_FLAGS <const> = 48
local STRIKE_IMPACT_DELAY <const> = 380
local RECOIL_CLIP <const> = 'non_melee_damage_front'
local CANCEL_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE
local GAME_MISTAKES <const> = 2
local GAME_TIME_LIMIT <const> = 40
local FAILURE_DAMAGE <const> = 12
local RETRY_DELAY <const> = 15000
local WALK_TIMEOUT <const> = 3000
local WALK_ARRIVED_DISTANCE <const> = 0.6
local MODEL_HIDE_RADIUS <const> = 0.4
local GLASS_BREAK_ANIM_SPEED <const> = 1.0

local CAM_OFFSETS <const> = {
    vec3(0.55, -1.1, 0.45),
    vec3(0.4, -0.8, 0.4),
    vec3(0.25, -0.55, 0.35)
}

local gameCam = nil
local smashGame = nil

local retryAfter = {}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if not smashGame then
            return
        end

        if data.action == 'vangelico_smash_strike_result' then
            smashGame.onStrike(data.kind)
            cb('ok')
        elseif data.action == 'vangelico_smash_done' then
            local game <const> = smashGame
            smashGame = nil
            game.ended:resolve(data.reason)
            cb('ok')
        end
    end)
end)

function m.SetSmashHudHidden(hidden)
    if hidden then
        local keptComponents = {}

        for _, id in pairs(ui.HudComponent) do
            keptComponents[id] = id ~= ui.HudComponent.MINIMAP and id ~= ui.HudComponent.STATUSES
        end

        target.Pause('vangelico-heist-gta5')
        ui.SetHudHiddenBy('vangelico-heist-gta5', true, keptComponents)
        return
    end

    target.Resume('vangelico-heist-gta5')
    ui.SetHudHiddenBy('vangelico-heist-gta5', false)
end

local function startSmashCam(scene, camAnim)
    local cam = GAME.CreateCam('DEFAULT_ANIMATED_CAMERA', false)

    PlaySynchronizedCamAnim(cam, scene, camAnim, 'missheist_jewel')
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 3000, true, false, 0)

    return cam
end

function m.StartSmashParticle(ped)
    local ptfxAsset <const> = 'scr_jewelheist'

    RequestNamedPtfxAsset(ptfxAsset)
    while not HasNamedPtfxAssetLoaded(ptfxAsset) do
        IO.Debug('Loading', ptfxAsset)
        Wait(0)
    end

    UseParticleFxAsset(ptfxAsset)
    StartParticleFxNonLoopedOnEntity('scr_jewel_cab_smash', GetCurrentPedWeaponEntityIndex(ped, 1), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
    RemoveNamedPtfxAsset(ptfxAsset)
end

local function walkToScene(ped, scene)
    local heading <const> = scene.rotation.z % 360.0
    local timeout <const> = GetGameTimer() + WALK_TIMEOUT

    TaskGoStraightToCoord(ped, scene.coords.x, scene.coords.y, scene.coords.z, 1.0, WALK_TIMEOUT, heading, 0.05)

    while GetGameTimer() < timeout and #(GetEntityCoords(ped).xy - scene.coords.xy) > 0.25 do
        DisableAllControlActions(0)
        Wait(0)
    end

    ClearPedTasks(ped)
    SetEntityHeading(ped, heading)

    return #(GetEntityCoords(ped).xy - scene.coords.xy) <= WALK_ARRIVED_DISTANCE
end

local function resolveScene(cabinet, playerCoords)
    local scene <const> = cabinet.scene
    local center <const> = cabinet.glass and cabinet.glass.coords

    if not center then
        return scene
    end

    local awayX <const>, awayY <const> = scene.coords.x - center.x, scene.coords.y - center.y
    local side <const> = (awayX * (playerCoords.x - center.x) + awayY * (playerCoords.y - center.y)) >= 0.0 and 1.0 or -1.0
    local x <const>, y <const> = center.x + awayX * side, center.y + awayY * side

    return {
        coords = vector3(x, y, scene.coords.z),
        rotation = vector3(0.0, 0.0, GetHeadingFromVector_2d(center.x - x, center.y - y))
    }
end

local function createGameCam(ped, lookAt)
    local head <const> = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)

    for i = 1, #CAM_OFFSETS do
        local position <const> = GetOffsetFromEntityInWorldCoords(ped, CAM_OFFSETS[i].x, CAM_OFFSETS[i].y, CAM_OFFSETS[i].z)
        local probe <const> = StartExpensiveSynchronousShapeTestLosProbe(head.x, head.y, head.z, position.x, position.y, position.z, 1, ped, 4)
        local _, blocked <const> = GetShapeTestResult(probe)

        if blocked == 0 then
            local cam <const> = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

            SetCamCoord(cam, position.x, position.y, position.z)
            PointCamAtCoord(cam, lookAt.x, lookAt.y, lookAt.z)
            SetCamFov(cam, 45.0)
            SetCamActive(cam, true)
            RenderScriptCams(true, true, 700, true, false)

            return cam
        end
    end

    return nil
end

local function destroyGameCam()
    if not gameCam then
        return
    end

    GAME.DestroyCam(gameCam, false)
    gameCam = nil
end

local function shakeGame(amplitude)
    if gameCam then
        ShakeCam(gameCam, 'SMALL_EXPLOSION_SHAKE', amplitude)
    else
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', amplitude)
    end
end

local function startStrikeParticle(coords)
    local ptfxAsset <const> = 'scr_jewelheist'
    local freePtfxAsset <const> = GAME.RequestNamedPtfxAsset(ptfxAsset)

    UseParticleFxAsset(ptfxAsset)
    StartParticleFxNonLoopedAtCoord('scr_jewel_cab_smash', coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.8, false, false, false)
    freePtfxAsset()
end

local function playStrikeImpact(cabinet, kind)
    if kind == 'miss' then
        PlaySoundFrontend(-1, 'CHECKPOINT_MISSED', 'HUD_MINI_GAME_SOUNDSET', true)
        shakeGame(0.12)

        return
    end

    PlaySoundFrontend(-1, kind == 'perfect' and 'CHECKPOINT_PERFECT' or 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
    shakeGame(0.05)
    startStrikeParticle(cabinet.coords)
end

local function playSmashGame(cabinet, cabinetData)
    local startPed <const> = CPlayer().Ped
    local ended <const> = promise.new()
    local freeStrikeDict <const> = DoesAnimDictExist(STRIKE_DICT) and GAME.RequestAnimDict(STRIKE_DICT) or nil

    DisplayRadar(false)

    if not walkToScene(startPed, cabinet.scene) then
        if freeStrikeDict then
            freeStrikeDict()
        end

        return 'cancel'
    end

    gameCam = createGameCam(startPed, cabinet.coords)

    smashGame = {
        ended = ended,
        onStrike = function(kind)
            if freeStrikeDict then
                TaskPlayAnim(CPlayer().Ped, STRIKE_DICT, STRIKE_CLIP, 8.0, -8.0, -1, STRIKE_FLAGS, 0.0, false, false, false)
            end

            SEED.SetTimeout(STRIKE_IMPACT_DELAY, function()
                playStrikeImpact(cabinet, kind)
            end)
        end
    }

    ui.vueUi:Focus(false, true)
    ui.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'vangelicoSmash',
        data = { visible = true, strikes = cabinetData.strikes, mistakes = GAME_MISTAKES, timeLimit = GAME_TIME_LIMIT }
    })

    local hints <const> = ui.Hints.New()
    hints:Set({
        { i18n('cancel'), CANCEL_CONTROL },
        { i18n('vangelico_heist_strike'), { mouse = 'left' } }
    }):Show()

    m:Thread(function()
        local lastHealth = GetEntityHealth(startPed)

        while smashGame and smashGame.ended == ended do
            local ped <const> = CPlayer().Ped

            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            pauseMenu.CaptureMenuKeys()

            if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_ATTACK) then
                ui.vueUi:SendMessage({ action = 'vangelico_smash_strike' })
            end

            local health <const> = GetEntityHealth(ped)
            local wasHurt <const> = health < lastHealth

            lastHealth = health

            if IsDisabledControlJustReleased(0, CANCEL_CONTROL) then
                smashGame = nil
                ended:resolve('cancel')
            elseif ped ~= startPed or wasHurt or CPlayer().Dead or IsPedRagdoll(ped) then
                smashGame = nil
                ended:resolve('interrupted')
            end

            Wait(0)
        end
    end)

    local result <const> = Citizen.Await(ended)

    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'vangelicoSmash', data = { visible = false } })
    ui.vueUi:Unfocus()
    hints:Destroy()

    if result ~= 'won' then
        StopAnimTask(CPlayer().Ped, STRIKE_DICT, STRIKE_CLIP, 1.0)
    end

    if freeStrikeDict then
        freeStrikeDict()
    end

    return result
end

function m.CancelSmashGame()
    if not smashGame then
        return
    end

    local ended <const> = smashGame.ended

    smashGame = nil

    ended:resolve('cancel')
end

local function failSmashGame(index, result)
    local ped <const> = CPlayer().Ped

    DisplayRadar(true)

    if result == 'noisy' then
        local freeRecoilDict <const> = DoesAnimDictExist(STRIKE_DICT) and GAME.RequestAnimDict(STRIKE_DICT) or nil

        if freeRecoilDict then
            TaskPlayAnim(ped, STRIKE_DICT, RECOIL_CLIP, 8.0, -8.0, 1000, STRIKE_FLAGS, 0.0, false, false, false)
            freeRecoilDict()
        end

        ApplyDamageToPed(ped, FAILURE_DAMAGE, false)
        shakeGame(0.25)
        GAME.Notification(i18n('vangelico_heist_smash_noisy'))
    elseif result == 'timeout' then
        GAME.Notification(i18n('vangelico_heist_smash_late'))
    end

    if result == 'noisy' or result == 'timeout' then
        retryAfter[index] = GetGameTimer() + RETRY_DELAY
    end

    if gameCam then
        GAME.DestroyCamSmooth(gameCam, 500)
        gameCam = nil
    end
end

local cabinetViews = {}

local function getCabinetView(index)
    if not cabinetViews[index] then
        cabinetViews[index] = { hidden = {}, objects = {}, primed = false, glassBroken = false, jewelsTaken = false }
    end

    return cabinetViews[index]
end

local function hideCabinetModel(view, modelName, coords)
    local model <const> = GetHashKey(modelName)

    CreateModelHide(coords.x, coords.y, coords.z, MODEL_HIDE_RADIUS, model, true)
    view.hidden[#view.hidden + 1] = { coords = coords, model = model }
end

local function spawnCabinetPiece(view, modelName, piece)
    local object <const> = GAME.SpawnObject(modelName, vector4(piece.coords.x, piece.coords.y, piece.coords.z, piece.heading), false, false, true, true)

    if not DoesEntityExist(object) then
        IO.Warn('Cabinet piece model is not streamed', modelName)
        return nil
    end

    SetEntityCollision(object, false, false)
    FreezeEntityPosition(object, true)
    view.objects[#view.objects + 1] = object

    return object
end

local function getBreakPlacement(baseModel, breakModel, glass)
    local baseHash <const>, breakHash <const> = GetHashKey(baseModel), GetHashKey(breakModel)
    local freeBase <const> = GAME.RequestModel(baseHash)
    local freeBreak <const> = GAME.RequestModel(breakHash)
    local baseMin <const>, baseMax <const> = GetModelDimensions(baseHash)
    local breakMin <const>, breakMax <const> = GetModelDimensions(breakHash)

    freeBase()
    freeBreak()

    local shift <const> = (baseMin + baseMax) / 2 - (breakMin + breakMax) / 2
    local heading <const> = math.rad(glass.heading)
    local cos <const>, sin <const> = math.cos(heading), math.sin(heading)

    return {
        coords = vector3(glass.coords.x + cos * shift.x - sin * shift.y, glass.coords.y + sin * shift.x + cos * shift.y, glass.coords.z + shift.z),
        heading = glass.heading
    }
end

function m.BreakCabinetGlass(index, finished)
    local cabinet <const> = CFG.CabinetsList[index]
    local view <const> = getCabinetView(index)
    local breakModel <const> = cabinet and cabinet.glass and m.glassBreaks[cabinet.glass.model]

    if not breakModel or view.glassBroken then
        return
    end

    view.glassBroken = true

    local dict <const> = 'anim@' .. breakModel

    hideCabinetModel(view, cabinet.glass.model, cabinet.glass.coords)

    local object <const> = spawnCabinetPiece(view, breakModel, getBreakPlacement(cabinet.glass.model, breakModel, cabinet.glass))

    if not object then
        return
    end

    view.freeDict = GAME.RequestAnimDict(dict)
    PlayEntityAnim(object, breakModel, dict, GLASS_BREAK_ANIM_SPEED, false, true, false, 0.0, 2)

    if finished then
        SetEntityAnimCurrentTime(object, dict, breakModel, 1.0)
    end
end

function m.TakeCabinetJewels(index)
    local cabinet <const> = CFG.CabinetsList[index]
    local view <const> = getCabinetView(index)

    if not cabinet or not cabinet.jewels or view.jewelsTaken then
        return
    end

    view.jewelsTaken = true

    hideCabinetModel(view, cabinet.jewels.model, cabinet.jewels.coords)
    spawnCabinetPiece(view, cabinet.jewels.model:gsub('_base_', '_rob_'), cabinet.jewels)
end

function m.ResetCabinetView(index)
    local view <const> = cabinetViews[index]

    if not view then
        return
    end

    for i = 1, #view.hidden do
        local hidden <const> = view.hidden[i]
        RemoveModelHide(hidden.coords.x, hidden.coords.y, hidden.coords.z, MODEL_HIDE_RADIUS, hidden.model, false)
    end

    for i = 1, #view.objects do
        GAME.DeleteEntity(view.objects[i])
    end

    if view.freeDict then
        view.freeDict()
    end

    cabinetViews[index] = nil
end

function m.ResetCabinetViews()
    for index in pairs(cabinetViews) do
        m.ResetCabinetView(index)
    end
end

function m.ApplyCabinetState(index, state)
    local view <const> = getCabinetView(index)

    if state == 4 then
        view.primed = true
    elseif state == 6 or state == 9 then
        local live <const> = state == 6 and view.primed

        m.BreakCabinetGlass(index, not live)
        m.TakeCabinetJewels(index)
    end
end

local function updateCabState(index, state)
    m.ApplyCabinetState(index, state)
    m:EmitServer('setCabState', index, state)
end

local function startCabinetScene(ped, cabinet, cabinetIndex)
    local cabData = m.cabinetsData[cabinet.smashType]
    local dict <const> = 'missheist_jewel'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    local cabCoords = cabinet.scene.coords
    local cabRot = cabinet.scene.rotation
    local scene = NetworkCreateSynchronisedScene(cabCoords.x, cabCoords.y, cabCoords.z, cabRot.x, cabRot.y, cabRot.z, 2, false, false, 1.0, 0.0, 1.0)

    NetworkAddPedToSynchronisedScene(ped, scene, dict, cabData.animName, 1000.0, -4.0, 1, 0, 1000.0, 0)
    NetworkStartSynchronisedScene(scene)
    freeAnimDict()

    Wait(1)

    local localScene = NetworkGetLocalSceneFromNetworkId(scene)
    local cam = startSmashCam(localScene, cabData.camAnim)

    destroyGameCam()

    m:Thread(function()
        local currentPhase = 0
        local object

        while true do
            Wait(0)

            if not IsSynchronizedSceneRunning(localScene) then
                if object then
                    GAME.DeleteEntity(object)
                end

                break
            end

            local phase = GetSynchronizedScenePhase(localScene)

            if phase > cabData.firstPhase and currentPhase == 0 then
                currentPhase = 1

                m:EmitServer('smashSound', cabinetIndex)
                updateCabState(cabinetIndex, 6)
            elseif phase > cabData.secondPhase and currentPhase == 1 then
                currentPhase = 2

                object = GAME.SpawnObject(cabData.objectModel, CPlayer().Coords)
                AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, 60309), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, 0)
            elseif phase > cabData.thirdPhase and currentPhase == 2 then
                currentPhase = 3

                GAME.DeleteEntity(object)
                object = nil

                break
            end
        end

        m:Emit('smashDone', cabinetIndex, cam, currentPhase > 0)
    end)
end

function m.SmashCabinet(cabinet, index)
    m.isSmashing = true

    local session <const> = table.clone(cabinet)

    session.scene = resolveScene(cabinet, CPlayer().Coords)

    local result <const> = playSmashGame(session, m.cabinetsData[cabinet.smashType])

    if result ~= 'won' then
        failSmashGame(index, result)
        m.isSmashing = false
        return
    end

    if not m.ArmCabinetScene(index) then
        failSmashGame(index, 'cancel')
        m.isSmashing = false
        return
    end

    local playerPed = CPlayer().Ped

    DisplayRadar(false)
    m.SetSmashHudHidden(true)
    StartAudioScene('JSH_2B_CABINET_SMASH')

    updateCabState(index, 4)
    startCabinetScene(playerPed, session, index)
end

function m.BeginCabinetSmash(cabinetIndex)
    local p = promise.new()

    m:EmitServerCb('beginCabinetSmash', function(canCarry, message)
        p:resolve({ canCarry, message })
    end, cabinetIndex)

    return table.unpack(Citizen.Await(p))
end

function m.ArmCabinetScene(cabinetIndex)
    local armed <const> = promise.new()

    m:EmitServerCb('armCabinetScene', function(success)
        armed:resolve(success)
    end, cabinetIndex)

    return Citizen.Await(armed)
end

function m.CreateCabinets()
    if m.IsInVangelico() then
        GAME.HelpText(i18n('vangelico_heist_help'), 5000, true)
    end

    for i = 1, #(CFG.CabinetsList or {}) do
        local cabinet = CFG.CabinetsList[i]

        local zone = target.Circle({ coords = cabinet.coords, radius = 1.5 }, { mode = 'prompt', promptOffset = vec3(0.0, 0.0, 0.4) })

        zone:AddOption(i18n('vangelico_heist_steal_jewels')):on('select', function()
            if m.isSmashing then
                return
            end

            local retryIn <const> = (retryAfter[i] or 0) - GetGameTimer()
            if retryIn > 0 then
                GAME.Notification(i18n('vangelico_heist_smash_retry', math.ceil(retryIn / 1000)))
                return
            end

            if not COMPATIBLE_WEAPON_GROUPS[GetWeapontypeGroup(CPlayer().Weapon)] then
                GAME.Notification(i18n('vangelico_heist_need_weapon'))
                return
            end

            local canCarry, message = m.BeginCabinetSmash(i)

            if canCarry then
                m.SmashCabinet(cabinet, i)
            else
                GAME.Notification(message or i18n('vangelico_heist_no_space'))
            end
        end)

        local blip = GAME.RegisterBlip(cabinet.coords)
        blip:SetSprite(1)
        blip:SetColour(2)
        blip:SetScale(0.3)
        blip:SetName(i18n('vangelico_heist_cabinet'))
        blip:SetDisplay(5)
        blip:Init()

        m.SetCabinetInteraction(i, zone, blip)
    end
end

function m.StartGas()
    local ptfxAsset <const> = 'scr_jewelheist'
    local freePtfxAsset = GAME.RequestNamedPtfxAsset(ptfxAsset)
    UseParticleFxAsset(ptfxAsset)

    local ptfxName <const> = 'scr_jewel_fog_volume'
    local particle = StartParticleFxLoopedAtCoord(ptfxName, -622.0, -231.0, 38.0, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
    SetParticleFxLoopedEvolution(particle, ptfxName, 1.0, false)
    freePtfxAsset()

    return particle
end

function m.IsInVangelico()
    if #(CPlayer().Coords - CFG.StartPedCoords.xyz) > 50.0 then
        return false
    end

    return GetInteriorFromEntity(CPlayer().Ped) == 82690
end
