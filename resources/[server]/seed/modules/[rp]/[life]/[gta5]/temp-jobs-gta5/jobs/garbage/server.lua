--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'garbage'
local TRUCK_REACH <const> = 10.0

local emptied = {}
local carrying = {}
local pickedAt = {}
local MIN_CARRY_MS <const> = 3000

local function setEmptied(binId, state)
    emptied[binId] = state or nil
    m:EmitClient('garbage:refreshTrashArray', -1, binId, state)
end

local function dropBag(playerId)
    carrying[playerId] = nil
    pickedAt[playerId] = nil

    if GetPlayerName(playerId) then
        m.SetCarryProp(playerId, nil)
    end
end

m:OnNetCb('garbage:getState', function(playerId, reply)
    local state = {}

    for binId in pairs(emptied) do
        state[binId] = { state = true }
    end

    reply(state)
end)

m:OnNet('garbage:trashPickup', function(playerId, binId)
    local player = SEED.GetPlayer(playerId)

    if not player or (type(binId) ~= 'number' and type(binId) ~= 'string') or not m.IsOnDuty(playerId, JOB) or carrying[playerId] then
        return
    end

    if emptied[binId] then
        return player:Notify(i18n('garbage_empty'))
    end

    carrying[playerId] = binId
    pickedAt[playerId] = GetGameTimer()
    setEmptied(binId, true)

    local bag = CFG.BinBagObject or {}
    m.SetCarryProp(playerId, { model = bag.model or `prop_cs_rub_binbag_01`, group = `garbage_binbag`, boneTag = bag.boneTag, offset = bag.offset, rotation = bag.rotation })

    SetTimeout(CFG.GarbageCooldown or 720000, function()
        setEmptied(binId, false)
    end)
end)

m:OnNet('garbage:trashDone', function(playerId, binId)
    local player = SEED.GetPlayer(playerId)
    local carried = carrying[playerId]

    if not player or carried == nil or carried ~= binId then
        return
    end

    if GetGameTimer() - (pickedAt[playerId] or 0) < MIN_CARRY_MS then
        return
    end

    dropBag(playerId)

    local truck = m.GetDutyVehicle(playerId)

    if not truck or #(GetEntityCoords(truck) - m.PlayerCoords(playerId)) > TRUCK_REACH then
        return player:Notify(i18n('too_far'))
    end

    local paid = m.Pay(player, CFG.GarbageReward or 0, 'temp_job_garbage')
    player:Notify(('Sac déposé : +%d $'):format(paid))
end)

m:OnNet('garbage:cancelTrash', function(playerId)
    dropBag(playerId)
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId == JOB and not started then
        carrying[playerId] = nil
    end
end)