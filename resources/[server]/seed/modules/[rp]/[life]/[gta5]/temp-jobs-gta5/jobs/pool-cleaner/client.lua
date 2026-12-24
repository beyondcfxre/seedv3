--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local currentPoolCoords = nil
local poolsCleanedState = {}

local function getAvailablePools()
    local availablePools = {}

    for i = 1, #CFG.Pools do
        if poolsCleanedState[i] then
            goto skip
        end

        availablePools[i] = CFG.Pools[i]
        ::skip::
    end

    return availablePools
end

local function createPoolBlip(pool)
    local blipData = CFG.PoolBlip
    local blip = GAME.RegisterBlip(pool.coords.xyz)

    blip:SetSprite(blipData.sprite)
    blip:SetName(blipData.name)
    blip:SetScale(blipData.scale)
    blip:SetColour(blipData.colour)
    blip:Init()

    pool.blip = blip
end

local function startCleanAnim(coords, object)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local blockAddonControls = true
    m:ThreadNow(function()
        while blockAddonControls do
            GAME.DisableAllAddonControlActions()
            Wait(0)
        end
    end)

    local dict <const> = 'timetable@gardener@clean_pool@'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local player = CPlayer()
    local playerPed = player.Ped

    if not coords.w then
        TaskPlayAnim(playerPed, dict, 'idle_b_gardener', 8.0, -8.0, -1, 1)
    else
        TaskPlayAnimAdvanced(playerPed, dict, 'idle_b_gardener', coords.x, coords.y, coords.z + 1.0, 0.0, 0.0, coords.w, 8.0, -8.0, -1, 1)
    end

    PlayEntityAnim(object, 'idle_b_skimmer', dict, 0.0, true, true, false, 0.0, 8)

    ForceEntityAiAndAnimationUpdate(object)
    ForcePedAiAndAnimationUpdate(playerPed, false, false)
    FreezeEntityPosition(playerPed, true)

    freeAnimDict()

    local p = promise.new()
    local progressBar = SEED.Classes.ProgressBar(i18n('cleaning_pool'), CFG.PoolCleaningDuration)

    progressBar:on('done', function()
        p:resolve()
    end)

    Citizen.Await(p)

    FreezeEntityPosition(playerPed, false)
    ClearPedTasks(playerPed)

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    blockAddonControls = false
end

local function isDutyVehicleNearPool(pool)
    if not m.currentVehicleId then
        return false
    end

    local vehicleJob = GAME.GetEntityFromNetworkId(m.currentVehicleId)
    if vehicleJob == 0 then
        return false
    end

    local vehicleDistance = #(GetEntityCoords(vehicleJob) - pool.coords.xyz)
    if vehicleDistance > CFG.PoolMaxDutyVehicleDistance then
        return false
    end

    return true
end

local function setupPool(poolIndex)
    local pool = CFG.Pools[poolIndex]
    if not pool then
        return
    end

    createPoolBlip(pool)

    local zone = target.Circle({ coords = pool.coords.xyz + vec3(0.0, 0.0, 1.0), radius = 1.0 }, { mode = 'prompt' })

    zone:AddOption(i18n('clean_pool')):on('select', function()
        if currentPoolCoords then
            return
        end

        if not isDutyVehicleNearPool(pool) then
            GAME.Notification(i18n('duty_veh_too_far'))
            return
        end

        currentPoolCoords = pool.coords
        m:EmitServer('pool-cleaner:startCleaningPool', poolIndex)
    end)

    pool.zone = zone
end

local function createPoolsZones()
    local availablePools = getAvailablePools()

    for poolIndex in pairs(availablePools) do
        setupPool(poolIndex)
    end
end

local function removePool(index)
    local pool = CFG.Pools[index]
    if not pool then
        return
    end

    if pool.zone then
        pool.zone:Destroy()
        pool.zone = nil
    end

    if pool.blip then
        pool.blip:Remove()
        pool.blip = nil
    end
end

local function removePoolsZones()
    for i = 1, #CFG.Pools do
        removePool(i)
    end
end

m:OnNet('pool-cleaner:cachePoolCleanedState', function(poolIndex, state)
    local previousState = poolsCleanedState[poolIndex] or false
    if previousState == state then return end

    if state then
        removePool(poolIndex)
    else
        setupPool(poolIndex)
    end

    poolsCleanedState[poolIndex] = state
    IO.Debug(('Pool %s cleaned state changed to %s'):format(poolIndex, state))
end)

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'poolcleaner' then return end

    m:TriggerServerCallback('pool-cleaner:getPoolStates', function(_poolsCleanedState)
        poolsCleanedState = _poolsCleanedState

        GAME.HelpText(i18n('pool_help_text', CFG.PoolBlip.spriteName), 10000)
        createPoolsZones()
    end)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'poolcleaner' then return end
    removePoolsZones()
    table.wipe(poolsCleanedState)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `poolskimmer_anim` then return end
    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then return end

    startCleanAnim(currentPoolCoords, netAttachedEntity.handle)
    m:EmitServer('pool-cleaner:finishedPoolCleaning')
    currentPoolCoords = nil
end)