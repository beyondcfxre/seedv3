--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local clothesShops = Modules.Get('clothes-shops-gta5')

local netEventMod = Modules.Get('net-event')

local GAS_SYNC_DISTANCE <const> = 50.0
local CLERK_FEAR_RADIUS <const> = 40.0
local VANGELICO_INTERIOR <const> = 82690
local STORE_NET_EVENT_ID <const> = 'vangelico-store'
local gasTimeElapsed = nil
local gasActive = false

m:On('smashDone', function(cabinetIndex, cam, smashed)
    if cam then
        SetCamActive(cam, false)
        RenderScriptCams(false, false, 0, true, false, 0)
    end

    StopAudioScene('JSH_2B_CABINET_SMASH')
    DisplayRadar(true)
    m.SetSmashHudHidden(false)

    m.isSmashing = false

    if smashed then
        m:EmitServer('getCabinetReward', cabinetIndex)
    end
end)

local function isNearVangelico()
    return #(CPlayer().Coords - m.heist.interactions['start'].ped.coords.xyz) <= 250.0
end

local cabinetZones, cabinetBlips = {}, {}

clothesShops.SetBrandBlocker(clothesShops.ShopBrands.JEWELRY, function()
    return next(cabinetZones) ~= nil or m.isSmashing == true
end)

function m.SetCabinetInteraction(index, zone, blip)
    cabinetZones[index] = zone
    cabinetBlips[index] = blip
end

function m.RemoveCabinetInteraction(index)
    if cabinetZones[index] then
        cabinetZones[index]:Destroy()
        cabinetZones[index] = nil
    end

    if cabinetBlips[index] then
        cabinetBlips[index]:Remove()
        cabinetBlips[index] = nil
    end
end

local function syncCabinetStates(cabStates)
    for i = 1, #(CFG.CabinetsList or {}) do
        local state = cabStates[i]

        if state ~= nil then
            if state == -1 then
                m.RemoveCabinetInteraction(i)
            else
                m.ApplyCabinetState(i, state)

                if state == 6 or state == 9 then
                    m.RemoveCabinetInteraction(i)
                end
            end
        end
    end
end

AddStateBagChangeHandler('CabinetsStates', 'global', function(bagName, key, value, reserved, replicated)
    syncCabinetStates(value)
end)

local scaredPeds = {}

local deadStorePeds = {}

netEventMod:On('netEventReplicatedCreated', function(netEvent)
    if netEvent.id ~= STORE_NET_EVENT_ID then
        return
    end

    netEvent:on('subscribed', function(_, data)
        deadStorePeds = data.deadPeds
    end)
end)

m:OnNet('storePedDied', function(model)
    deadStorePeds[model] = true
end)

m:OnNet('playSmashSound', function(cabinetIndex, smasherServerId)
    local cabinet = CFG.CabinetsList[cabinetIndex]

    if not cabinet then
        return
    end

    local soundId = GetSoundId()
    PlaySoundFromCoord(soundId, 'Glass_Smash', cabinet.coords.x, cabinet.coords.y, cabinet.coords.z, '', false, 10, false)
    ReleaseSoundId(soundId)

    local smasher = GetPlayerFromServerId(smasherServerId)

    if smasher ~= -1 then
        m.StartSmashParticle(GetPlayerPed(smasher))
    end
end)

local function syncStorePedDeaths()
    for ped in pairs(scaredPeds) do
        local model = GetEntityModel(ped)
        local isDead = IsPedDeadOrDying(ped, true)
        local isKnownDead = deadStorePeds[model]

        if isDead and not isKnownDead then
            deadStorePeds[model] = true
            m:EmitServer('storePedKilled', model)
        elseif isKnownDead and not isDead then
            SetEntityHealth(ped, 0)
        end
    end
end

local function scareStorePeds()
    for ped in pairs(scaredPeds) do
        if not DoesEntityExist(ped) then
            scaredPeds[ped] = nil
        end
    end

    local freeAnimDict = GAME.RequestAnimDict('mp_am_hold_up')
    local peds = GetGamePool('CPed')

    for i = 1, #peds do
        local ped = peds[i]

        if not scaredPeds[ped] and not IsPedAPlayer(ped) and GetInteriorFromEntity(ped) == VANGELICO_INTERIOR then
            local coords = GetEntityCoords(ped)

            scaredPeds[ped] = vector4(coords.x, coords.y, coords.z, GetEntityHeading(ped))

            SetEntityInvincible(ped, false)
            FreezeEntityPosition(ped, false)
            TaskPlayAnim(ped, 'mp_am_hold_up', 'handsup_base', 8.0, -8.0, -1, 1, 0.0)
        end
    end

    freeAnimDict()
    syncStorePedDeaths()
end

local function calmStorePeds()
    for ped, spawn in pairs(scaredPeds) do
        if DoesEntityExist(ped) then
            if IsPedDeadOrDying(ped, true) then
                ResurrectPed(ped)
                SetEntityHealth(ped, GetEntityMaxHealth(ped))
                ClearPedBloodDamage(ped)
            end

            ClearPedTasksImmediately(ped)
            SetEntityCoordsNoOffset(ped, spawn.x, spawn.y, spawn.z, false, false, false)
            SetEntityHeading(ped, spawn.w)
            SetEntityInvincible(ped, true)
            FreezeEntityPosition(ped, true)
        end
    end

    table.wipe(scaredPeds)
    deadStorePeds = {}
end

m:OnStop(function()
    m.ResetCabinetViews()
end)

local cachedActiveHeists = GlobalState.ActiveHeists
local cachedCabinetsStates = GlobalState.CabinetsStates

AddStateBagChangeHandler('ActiveHeists', 'global', function(_, _, value)
    cachedActiveHeists = value
end)

AddStateBagChangeHandler('CabinetsStates', 'global', function(_, _, value)
    cachedCabinetsStates = value
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(2500)

            if isNearVangelico() then
                syncCabinetStates(cachedCabinetsStates)
            end

            if gasTimeElapsed == nil then
                local vangelicoDistance = #(CPlayer().Coords - CFG.StartPedCoords.xyz)

                if vangelicoDistance < GAS_SYNC_DISTANCE and cachedActiveHeists and cachedActiveHeists['vangelico'] then
                    local p = promise.new()
                    m:TriggerServerCallback('getGasTimeElapsed', function(serverGasTimeElapsed)
                        p:resolve(serverGasTimeElapsed)
                    end)

                    gasTimeElapsed = Citizen.Await(p)
                    local waitDuration = CFG.GasDuration - gasTimeElapsed

                    if waitDuration > 0 then
                        local gasEndTimer = GetGameTimer() + waitDuration

                        if m.IsInVangelico() then
                            m:Thread(function()
                                while m.IsInVangelico() and gasTimeElapsed do
                                    local currentTimer = GetGameTimer()
                                    if currentTimer >= gasEndTimer then
                                        return
                                    end

                                    local remainingSeconds = Utils.Math.Round((gasEndTimer - currentTimer) / 1000)
                                    GAME.MissionText(i18n('vangelico_heist_gas_wait', SEED.SecondsToLocalizedString(remainingSeconds)))
                                    Wait(0)
                                end
                            end)
                        end

                        local particle = m.StartGas()
                        gasActive = true

                        while gasTimeElapsed and GetGameTimer() < gasEndTimer do
                            Wait(100)
                        end

                        StopParticleFxLooped(particle, false)
                        gasActive = false
                    end

                    if gasTimeElapsed then
                        m.CreateCabinets()
                    end
                end
            end
        end
    end)

    m:Thread(function()
        while true do
            if gasActive and m.IsInVangelico() then
                local lastHealthRemoval = nil
                local animDict <const> = 'timetable@gardener@smoking_joint'

                AnimpostfxPlay(m.GasPostfxName)

                local playerPed = CPlayer().Ped
                local freeAnimDict = GAME.RequestAnimDict(animDict)
                TaskPlayAnim(playerPed, animDict, 'idle_cough', 8.0, -8.0, -1, 49)

                while m.IsInVangelico() and gasActive do
                    Wait(0)

                    if not lastHealthRemoval or (GetGameTimer() - lastHealthRemoval) >= 1000 then
                        lastHealthRemoval = GetGameTimer()
                        SetEntityHealth(playerPed, GetEntityHealth(playerPed) - 1)
                    end

                    GAME.HelpText(i18n('vangelico_heist_gas_poisoning'))
                end

                Wait(2000)
                AnimpostfxStop(m.GasPostfxName)
                ClearPedTasks(playerPed)
                freeAnimDict()
            end

            Wait(2500)
        end
    end)

    local function setClerkFear(scared)
        clothesShops.SetScareZone(m.heist.name, scared and {
            brand = clothesShops.ShopBrands.JEWELRY,
            coords = CFG.StartPedCoords.xyz,
            radius = CLERK_FEAR_RADIUS
        } or nil)
    end

    if cachedActiveHeists and cachedActiveHeists[m.heist.name] then
        setClerkFear(true)
    end

    m.heist:on('heistStarted', function()
        setClerkFear(true)
    end)

    m:Thread(function()
        while true do
            Wait(1000)

            if cachedActiveHeists and cachedActiveHeists['vangelico'] and netEventMod.IsSubscribedTo(STORE_NET_EVENT_ID) then
                scareStorePeds()
            end
        end
    end)

    m.heist:on('shouldRegenerate', function()
        m.CancelSmashGame()
        calmStorePeds()
        setClerkFear(false)

        for i = 1, #(CFG.CabinetsList or {}) do
            m.RemoveCabinetInteraction(i)
        end

        m.ResetCabinetViews()

        gasTimeElapsed = nil
        gasActive = false
    end)
end)

m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'CabinetsList') then
        return
    end

    for index in pairs(cabinetZones) do
        m.RemoveCabinetInteraction(index)
    end

    m.ResetCabinetViews()

    if m.IsInVangelico() then
        m.CreateCabinets()
    end
end)
