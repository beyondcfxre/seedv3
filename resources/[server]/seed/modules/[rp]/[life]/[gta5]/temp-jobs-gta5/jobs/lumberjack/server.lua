--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'lumberjack'
local TREE_REACH <const> = 6.0

local statuses = {}
local chopping = {}
local carrying = {}

local function states()
    return m.LumberjackTreesStates
end

local function setStatus(index, status)
    statuses[index] = status
    m:EmitClient('lumberjack:cacheTreeStatus', -1, index, status)
end

local function statusOf(index)
    return statuses[index] or states().AVAILABLE
end

m:OnNetCb('lumberjack:getTreesStatuses', function(playerId, reply)
    local list = {}

    for i = 1, #(CFG.Trees or {}) do
        list[i] = statusOf(i)
    end

    reply(list)
end)

m:OnNet('lumberjack:startedChopping', function(playerId, index)
    local player = SEED.GetPlayer(playerId)
    local tree = CFG.Trees and CFG.Trees[tonumber(index) or -1]

    index = tonumber(index)

    if not player or not tree or not m.IsOnDuty(playerId, JOB) or chopping[playerId] or carrying[playerId] then
        return
    end

    if statusOf(index) ~= states().AVAILABLE or not m.IsNear(playerId, tree.coords, TREE_REACH) then
        return
    end

    chopping[playerId] = { index = index, at = GetGameTimer() }
    setStatus(index, states().OCCUPIED)
end)

m:OnNet('lumberjack:finishedChopping', function(playerId)
    local session = chopping[playerId]
    chopping[playerId] = nil

    if not session then
        return
    end

    if not m.IsOnDuty(playerId, JOB) or GetGameTimer() - session.at < (CFG.TreeChoppingDuration or 20000) - 2000 then
        setStatus(session.index, states().AVAILABLE)
        return
    end

    setStatus(session.index, states().CHOPPED)

    SetTimeout(CFG.TreeChoppedStateDuration or 240000, function()
        setStatus(session.index, states().AVAILABLE)
    end)

    carrying[playerId] = true
    m:EmitClient('lumberjack:startWoodLogCarry', playerId)
end)

m:OnNet('lumberjack:sellWoodLog', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if not carrying[playerId] then
        return player:Notify('Vous ne portez pas de bûche.')
    end

    if not m.IsNearDutyPed(playerId, JOB, 8.0) then
        return player:Notify(i18n('too_far'))
    end

    carrying[playerId] = nil
    m.Pay(player, CFG.WoodLogReward or 0, 'temp_job_lumberjack')
    m:EmitClient('lumberjack:sellWoodLog:result', playerId, true)
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId ~= JOB or started then
        return
    end

    local session = chopping[playerId]
    chopping[playerId] = nil
    carrying[playerId] = nil

    if session then
        setStatus(session.index, states().AVAILABLE)
    end

    if GetPlayerName(playerId) then
        m:EmitClient('lumberjack:sellWoodLog:result', playerId, false)
    end
end)