--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('atm-robbery-gta5')
local CFG = m:CFG()

local banking = Modules.Get('banking-gta5')

local inventory = Modules.Get('inventory')

local ui = Modules.Get('ui')

local target = Modules.Get('target')

local DRILLING_ANIM_ATM_OFFSET <const> = vec3(0.0, -0.7, 1.0)

local CASH_MODELS <const> = { `prop_cash_pile_01`, `prop_cash_pile_02` }
local CASH_PICKUP_DICT <const> = 'pickup_object'
local CASH_PICKUP_ANIM <const> = 'pickup_low'
local CASH_SPAWN_RADIUS <const> = 40.0
local CASH_DESPAWN_RADIUS <const> = 60.0

local camHandle = nil
local soundIdsPerObject = {}

local cashDrops = {}
local cashSyncRunning = false

local function waitForDrillObject()
    if not m.currentDrillObject then
        while m.currentDrillObject == nil do
            IO.Debug('Waiting for m.currentDrillObject')
            Wait(100)
        end
    end
end

function m.StartDrillSound(object)
    local banks = { 'DLC_MPHEIST\\HEIST_FLEECA_DRILL', 'DLC_MPHEIST\\HEIST_FLEECA_DRILL_2' }

    for i = 1, #banks do
        while not RequestScriptAudioBank(banks[i], false) do
            Wait(0)
        end
    end

    local soundId = GetSoundId()
    PlaySoundFromEntity(soundId, 'Drill', object, 'DLC_HEIST_FLEECA_SOUNDSET', false, 0)
    soundIdsPerObject[object] = soundId

    for i = 1, #banks do
        ReleaseScriptAudioBank(banks[i], false)
    end
end

function m.StartDrillParticles(object)
    local ptfxAsset <const> = 'fm_mission_controler'
    local freeParticleAsset = GAME.RequestNamedPtfxAsset(ptfxAsset)
    UseParticleFxAsset(ptfxAsset)

    local particle = StartParticleFxLoopedOnEntity('scr_drill_debris', object, 0.0, -0.59, 0.01, -90.0, 0.0, 0.0, 1.0, false, false, false)
    SetParticleFxLoopedEvolution(particle, 'power', 1.0, false)

    freeParticleAsset()
end

local function startDrillingAnim()
    local playerPed = CPlayer().Ped
    local dict <const> = 'anim@heists@fleeca_bank@drilling'
    local anim <const> = 'drill_straight_start'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local animCoords = GetOffsetFromEntityInWorldCoords(m.currentAtmObject, DRILLING_ANIM_ATM_OFFSET.x, DRILLING_ANIM_ATM_OFFSET.y, DRILLING_ANIM_ATM_OFFSET.z)

    local function playAnim()
        TaskPlayAnimAdvanced(playerPed, dict, anim, animCoords.x, animCoords.y, animCoords.z, 0.0, 0.0, GetEntityHeading(m.currentAtmObject), 8.0, -8.0, -1, 1)
    end

    ClearPedTasksImmediately(playerPed)
    playAnim()
    FreezeEntityPosition(playerPed, true)

    m:Thread(function()
        while m.currentAtmObject do
            GAME.DisableAllAddonControlActions()
            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
            EnableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)

            if not IsEntityPlayingAnim(playerPed, dict, anim, 3) then
                playAnim()
            end

            Wait(0)
        end
    end)

    freeAnimDict()
end

local function createCam()
    waitForDrillObject()

    camHandle = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    local camCoords = GetOffsetFromEntityInWorldCoords(CPlayer().Ped, -1.5, 0.0, 0.5)

    SetCamCoord(camHandle, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtEntity(camHandle, m.currentDrillObject)
    SetCamFov(camHandle, 60.0)
    ShakeCam(camHandle, 'VIBRATE_SHAKE', 0.3)
    SetCamActive(camHandle, true)
    RenderScriptCams(true, false, 0, true, false, 0)
end

local function startDrilling(atmEntity)
    m.currentAtmObject = atmEntity

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

    startDrillingAnim()

    if CFG.EnableCamera then
        createCam()
    end

    local success = m.ShowDrillScaleform()

    if not success then
        GAME.Notification(i18n('broke_drill'))
    end

    m:Emit('drillingDone', success)
end

function m.RobAtm(entity, onStarted)
    local atmCoords = GetEntityCoords(entity)
    local answered = promise.new()

    m:TriggerServerCallback('robAtm', function(success, msgLocale)
        if msgLocale then
            GAME.Notification(i18n(msgLocale))
        end

        if not success then
            answered:resolve(false)

            return
        end

        if onStarted then
            onStarted()
        end

        answered:resolve(true)

        startDrilling(entity)
    end, Utils.CoordsToUniqueId(atmCoords.x, atmCoords.y, atmCoords.z))

    return Citizen.Await(answered)
end

local function despawnCashBundle(bundle)
    if bundle.target then
        bundle.target:Destroy()
        bundle.target = nil
    end

    if bundle.entity then
        if DoesEntityExist(bundle.entity) then
            GAME.DeleteEntity(bundle.entity)
        end

        bundle.entity = nil
    end
end

local function removeCashDrop(atmUniqueId)
    local drop <const> = cashDrops[atmUniqueId]
    if not drop then
        return
    end

    for _, bundle in pairs(drop.bundles or {}) do
        despawnCashBundle(bundle)
    end

    cashDrops[atmUniqueId] = nil
end

local function pickUpCashBundle(drop, bundle, index)
    if bundle.busy or bundle.taken or not bundle.entity then
        return
    end

    bundle.busy = true

    local ped <const> = CPlayer().Ped
    TaskTurnPedToFaceEntity(ped, bundle.entity, 400)
    Wait(400)

    local freeAnimDict <const> = GAME.RequestAnimDict(CASH_PICKUP_DICT)
    TaskPlayAnim(ped, CASH_PICKUP_DICT, CASH_PICKUP_ANIM, 8.0, -8.0, 1200, 0, 0.0, false, false, false)
    freeAnimDict()
    Wait(700)

    local answered <const> = promise.new()

    m:EmitServerCb('collectAtmCash', function(collected)
        answered:resolve(collected)
    end, drop.id, index)

    if not Citizen.Await(answered) then
        bundle.busy = false
        return
    end

    bundle.taken = true
    PlaySoundFrontend(-1, 'ROBBERY_MONEY_TOTAL', 'HUD_FRONTEND_CUSTOM_SOUNDSET', true)
    despawnCashBundle(bundle)
end

local function spawnCashBundle(drop, index, bundle)
    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(bundle.x, bundle.y, drop.coords.z + 1.0, false)
    local falling <const> = drop.fresh
    local entity <const> = GAME.SpawnObject(CASH_MODELS[bundle.model], vec3(bundle.x, bundle.y, (found and groundZ or drop.coords.z) + (falling and 0.9 or 0.1)), false, true, true)

    SetEntityHeading(entity, bundle.heading + 0.0)
    bundle.entity = entity

    m:Thread(function()
        Wait(falling and 1200 or 150)

        if bundle.entity ~= entity or not DoesEntityExist(entity) then
            return
        end

        PlaceObjectOnGroundProperly(entity)
        FreezeEntityPosition(entity, true)

        if bundle.taken then
            return
        end

        bundle.target = target.Entity(entity, { mode = 'prompt', distance = 1.6 })
        bundle.target:AddOption(i18n('atm_robbery_pick_up_cash'), 'banknote'):on('select', function()
            pickUpCashBundle(drop, bundle, index)
        end)
    end)
end

local function makeCashBundle(atm, index)
    local column <const>, row <const> = (index - 1) % 3, (index - 1) // 3
    local position <const> = GetOffsetFromEntityInWorldCoords(atm, (column - 1) * 0.45, -0.9 - row * 0.4, 0.0)

    return {
        x = position.x,
        y = position.y,
        model = index % 2 + 1,
        heading = (index * 137.5) % 360.0,
        busy = false,
        taken = false
    }
end

local function layoutCashDrop(drop, playerCoords)
    if #(playerCoords.xy - drop.coords.xy) > CASH_SPAWN_RADIUS then
        return
    end

    local atm <const> = next(banking.GetAtmTargets(drop.coords, 1.0, 0.0))
    if not atm then
        return
    end

    drop.bundles = {}

    for index = 1, drop.count do
        if not drop.taken[index] then
            drop.bundles[index] = makeCashBundle(atm, index)
        end
    end
end

local function startCashSync()
    if cashSyncRunning then
        return
    end

    cashSyncRunning = true

    m:Thread(function()
        while next(cashDrops) do
            local coords <const> = CPlayer().Coords

            for _, drop in pairs(cashDrops) do
                if not drop.bundles then
                    layoutCashDrop(drop, coords)
                end

                for index, bundle in pairs(drop.bundles or {}) do
                    if not bundle.taken then
                        if bundle.entity and not DoesEntityExist(bundle.entity) then
                            bundle.entity = nil
                            bundle.target = nil
                        end

                        local dx <const>, dy <const> = coords.x - bundle.x, coords.y - bundle.y
                        local distance <const> = math.sqrt(dx * dx + dy * dy)

                        if not bundle.entity and distance <= CASH_SPAWN_RADIUS then
                            spawnCashBundle(drop, index, bundle)
                        elseif bundle.entity and distance > CASH_DESPAWN_RADIUS then
                            despawnCashBundle(bundle)
                        end
                    end
                end

                drop.fresh = false
            end

            Wait(1000)
        end

        cashSyncRunning = false
    end)
end

m:OnNet('atmCashDropped', function(atmUniqueId, coords)
    if cashDrops[atmUniqueId] then
        return
    end

    local count <const> = CFG.CashBundlesCount

    cashDrops[atmUniqueId] = { id = atmUniqueId, coords = coords, fresh = true, count = count, left = count, taken = {} }
    startCashSync()
end)

m:OnNet('atmCashTaken', function(atmUniqueId, index)
    local drop <const> = cashDrops[atmUniqueId]
    if not drop or drop.taken[index] then
        return
    end

    drop.taken[index] = true
    drop.left = drop.left - 1

    local bundle <const> = drop.bundles and drop.bundles[index]
    if bundle then
        bundle.taken = true
        despawnCashBundle(bundle)
        drop.bundles[index] = nil
    end

    if drop.left <= 0 then
        cashDrops[atmUniqueId] = nil
    end
end)

m:OnNet('atmCashEnded', function(atmUniqueId)
    removeCashDrop(atmUniqueId)
end)

local ATM_DISTANCE <const> = 1.4

m:OnStart(function()
    inventory.RegisterHandContext('atm-drill', function()
        return {
            label = i18n('rob_atm'),
            targets = banking.GetAtmTargets,
            distance = ATM_DISTANCE,
            onInteract = function(atm)
                return m.RobAtm(atm, function()
                    inventory.ReleaseHandProp()
                end)
            end
        }
    end)
end)

function m.DestroyCam()
    if not camHandle then
        return
    end

    GAME.DestroyCam(camHandle)
    RenderScriptCams(false, false, 0, false, false)

    camHandle = nil
end

function m.StopSoundIdFromObject(object)
    local soundId = soundIdsPerObject[object]
    if not soundId then
        return
    end

    StopSound(soundId)
    ReleaseSoundId(soundId)

    soundIdsPerObject[object] = nil
end

local atmModelsAsKeys = nil

function m.IsObjectAnAtm(object)
    if not atmModelsAsKeys then
        atmModelsAsKeys = {}

        for _, model in ipairs(banking:CFG().AtmModels or {}) do
            atmModelsAsKeys[type(model) == 'number' and model or GetHashKey(model)] = true
        end
    end

    return atmModelsAsKeys[GetEntityModel(object)]
end

banking:On('settingsChanged', function()
    atmModelsAsKeys = nil
end)

local brokenParticlesStops = {}

function m.StartAtmBrokenParticle(atmObject, stopTimer, stopCb)
    local ptfxCoords = GetOffsetFromEntityInWorldCoords(atmObject, 0.0, 0.0, 1.0)
    local ptfx = GAME.StartParticleFx('core', 'ent_amb_elec_crackle', true, ptfxCoords, nil, vec3(0), 1.0)

    local function stop()
        if not brokenParticlesStops[ptfx] then
            return
        end

        brokenParticlesStops[ptfx] = nil

        StopParticleFxLooped(ptfx, true)
        if stopCb then stopCb() end
    end

    brokenParticlesStops[ptfx] = stop
    SEED.SetTimeout(stopTimer, stop)
end

function m.StopAtmBrokenParticles()
    for _, stop in pairs(brokenParticlesStops) do
        stop()
    end
end