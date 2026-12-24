--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')

local worldEditorMod = Modules.Get('world-editor')
local CFG = m:CFG()

local target = Modules.Get('target')
local npcs = Modules.Get('npcs')

local jobMenu = nil
local currentDutyJobId = nil
local lastPartialSkin = nil
local activeTempJobId = nil

function m.GetActiveTempJobId()
    return activeTempJobId
end

local function setLocalPlayerAnimSet(animSet)
    local freeAnimSet = GAME.RequestAnimSet(animSet)
    SetPedMovementClipset(CPlayer().Ped, animSet, 0.2)
    freeAnimSet()
end

m:OnNet('dutyStarted', function(jobId)
    local jobData = m.GetTempJob(jobId)

    GAME.Notification(i18n('duty_started'))
    activeTempJobId = jobId

    if jobData.outfit then
        local outfit = CPlayer.IsPedMale() and jobData.outfit.male or jobData.outfit.female

        local updatedIds = {}
        for key in pairs(outfit) do updatedIds[#updatedIds + 1] = key end
        lastPartialSkin = CPlayer.GetPartialSkin(updatedIds)

        CPlayer.ApplyPartialSkin(outfit)
        CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, true)
    end
    
    if jobData.blockMovementClipsetChange then
        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)

        if CPlayer.Get('PersistentMovementClipset') then
            CPlayer.Set('PersistentMovementClipset', nil)
        end
        
        local animSet <const> = CPlayer.IsPedMale() and 'move_m@multiplayer' or 'move_f@multiplayer'
        setLocalPlayerAnimSet(animSet)
    end

    m:Emit('tempJobStarted', jobId)
end)

m:OnNet('dutyStopped', function()
    local jobData = m.GetTempJob(activeTempJobId)
    
    GAME.Notification(i18n('duty_stopped'))

    if lastPartialSkin then
        CPlayer.ApplyPartialSkin(lastPartialSkin)
        lastPartialSkin = nil
        CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, nil)
    end
    
    if jobData.blockMovementClipsetChange then
        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, nil)
    end

    m:Emit('tempJobStopped', activeTempJobId)
    activeTempJobId = nil
end)

m:OnNet('takeVehicleOut:result', function(vehicleNet)
    GAME.Notification(i18n('duty_vehicle_out'))

    local vehicle = GAME.GetEntityFromNetworkId(vehicleNet)
    SetPedIntoVehicle(CPlayer().Ped, vehicle, -1)
    m:Emit('vehicleSpawned', activeTempJobId, vehicle, vehicleNet)
    m.currentVehicleId = vehicleNet
end)

local function openJobMenu(isVehicleAvailable)
    jobMenu:Reset()

    jobMenu:AddButton(i18n('toggle_duty')):SetIcon('briefcase'):on('buttonPress', function()
        m:EmitServer('toggleDuty', currentDutyJobId)
    end)

    if isVehicleAvailable then
        jobMenu:AddButton(i18n('take_duty_vehicle_out')):SetIcon('car'):on('buttonPress', function()
            local outCoords = m.GetTempJob(currentDutyJobId).vehicle.outCoords.xyz
            if IsAnyPedNearPoint(outCoords.x, outCoords.y, outCoords.z, 3.0) or IsAnyVehicleNearPoint(outCoords.x, outCoords.y, outCoords.z, 3.0) then
                GAME.Notification(i18n('no_free_out_spot'))
                return
            end

            m:EmitServer('takeVehicleOut', currentDutyJobId)
            jobMenu:Show(false)
        end)
    end

    m:Emit('jobMenuCreating', jobMenu, currentDutyJobId)

    Wait(0)
    jobMenu:Show(true)
end

local jobBlips = {}
local jobNpcs = {}
local jobPutVehZones = {}

local function removeJobsWorld()
    for jobId, blip in pairs(jobBlips) do
        blip:Remove()
        jobBlips[jobId] = nil
    end

    for jobId, npc in pairs(jobNpcs) do
        npc:Destroy()
        jobNpcs[jobId] = nil
    end

    for jobId, zone in pairs(jobPutVehZones) do
        zone:Destroy()
        jobPutVehZones[jobId] = nil
    end
end

local function spawnJobsWorld()
    removeJobsWorld()

    for jobId, jobData in pairs(m.GetTempJobs()) do
        local blip = GAME.RegisterBlip(jobData.dutyPed.coords.xyz)

        blip:SetSprite(jobData.blip.sprite)
        blip:SetName(jobData.blip.name)
        if jobData.blip.colour ~= nil then blip:SetColour(jobData.blip.colour) end
        blip:Init()

        jobBlips[jobId] = blip

        local npc = npcs.CreateLocalNpc(jobData.dutyPed.model, jobData.dutyPed.coords.xyz, jobData.dutyPed.coords.w, jobData.dutyPed.name, function()
            currentDutyJobId = jobId
            openJobMenu(jobData.vehicle ~= nil)
        end)

        npc:on('streamedIn', function(pedHandle)
            TaskStartScenarioInPlace(pedHandle, jobData.dutyPed.scenario or 'WORLD_HUMAN_CLIPBOARD')

            if MATCH_PROJECT('rp:ninja') then
                local ninjaCore = Modules.Get('ninja-core')
                if ninjaCore then
                    ninjaCore.ApplyNinjaFreemodePedComponents(pedHandle)

                    if jobData.dutyPed.npcOutfitId then
                        local outfitsManager = Modules.Get('ninja-outfits-manager')
                        if outfitsManager then
                            outfitsManager.UseOutfit(jobData.dutyPed.npcOutfitId, pedHandle)
                        end
                    end
                end
            end
        end)

        jobData.npc = npc
        jobNpcs[jobId] = npc

        if jobData.vehicle then
            local putVehZone = target.Circle({ coords = jobData.vehicle.putCoords, radius = 2.5 }, { mode = 'prompt' })

            putVehZone:AddOption(i18n('store_duty_veh')):on('select', function()
                if not CPlayer().InVehicle then
                    return
                end

                m:EmitServer('putVehicle')
                m.currentVehicleId = nil
            end)

            jobPutVehZones[jobId] = putVehZone
        end
    end
end

m:On('settingsInit', function()
    jobMenu = SEED.Classes.xMenu('temp_job_menu', i18nU('work'), i18n('available_actions'), true, true)

    jobMenu:on('open', function()
        local npc = m.GetTempJob(currentDutyJobId).npc
        if not MATCH_PROJECT('rp:ninja') then
            npc:SetFocused(true)
        end
    end)

    jobMenu:on('close', function()
        local npc = m.GetTempJob(currentDutyJobId).npc
        currentDutyJobId = nil
        if not MATCH_PROJECT('rp:ninja') then
            npc:SetFocused(false)
        end
    end)

    spawnJobsWorld()
end)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Jobs') then
        spawnJobsWorld()
    end
end)