--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'poolcleaner'
local POOL_REACH <const> = 6.0

local cleaned = {}
local cleaning = {}
local busyPools = {}

local function setCleaned(index, state)
    cleaned[index] = state or nil
    m:EmitClient('pool-cleaner:cachePoolCleanedState', -1, index, state)
end

local function stopCleaning(playerId)
    local session = cleaning[playerId]

    if session then
        cleaning[playerId] = nil
        busyPools[session.index] = nil

        if GetPlayerName(playerId) then
            m.SetCarryProp(playerId, nil)
        end
    end
end

m:OnNetCb('pool-cleaner:getPoolStates', function(playerId, reply)
    reply(cleaned)
end)

m:OnNet('pool-cleaner:startCleaningPool', function(playerId, index)
    local player = SEED.GetPlayer(playerId)
    local pool = CFG.Pools and CFG.Pools[tonumber(index) or -1]

    index = tonumber(index)

    if not player or not pool or not m.IsOnDuty(playerId, JOB) or cleaned[index] or cleaning[playerId] then
        return
    end

    if busyPools[index] and busyPools[index] ~= playerId and GetPlayerName(busyPools[index]) then
        return player:Notify('Quelqu\'un nettoie déjà cette piscine.')
    end

    if not m.IsNear(playerId, pool.coords, POOL_REACH) then
        return player:Notify(i18n('too_far'))
    end

    cleaning[playerId] = { index = index, at = GetGameTimer() }
    busyPools[index] = playerId

    m.SetCarryProp(playerId, { model = `prop_poolskimmer`, group = `poolskimmer_anim`, boneTag = 28422 })
end)

m:OnNet('pool-cleaner:finishedPoolCleaning', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local session = cleaning[playerId]

    stopCleaning(playerId)

    if not player or not session or not m.IsOnDuty(playerId, JOB) then
        return
    end

    if GetGameTimer() - session.at < (CFG.PoolCleaningDuration or 30000) - 2000 then
        return
    end

    setCleaned(session.index, true)

    local paid = m.Pay(player, CFG.PoolReward or 0, 'temp_job_pool')
    player:Notify(('Piscine nettoyée : +%d $'):format(paid))

    SetTimeout(CFG.PoolCleanedDuration or 600000, function()
        setCleaned(session.index, false)
    end)
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId == JOB and not started then
        stopCleaning(playerId)
    end
end)