--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'deliveryman'
local VAN_REACH <const> = 6.0
local POINT_REACH <const> = 4.0

local delivered = {}
local carrying = {}

local function setDelivered(index, state)
    delivered[index] = state or nil
    m:EmitClient('delivery-man:updatePointState', -1, index, state)
end

local function dropParcel(playerId)
    carrying[playerId] = nil

    if GetPlayerName(playerId) then
        m.SetCarryProp(playerId, nil)
    end
end

m:OnNetCb('delivery-man:getState', function(playerId, reply)
    reply(delivered)
end)

m:OnNet('deliveryman:takeParcel', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local van = m.GetDutyVehicle(playerId)

    if not player or not m.IsOnDuty(playerId, JOB) or carrying[playerId] then
        return
    end

    if not van or #(GetEntityCoords(van) - m.PlayerCoords(playerId)) > VAN_REACH then
        return player:Notify(i18n('too_far'))
    end

    carrying[playerId] = true
    m.SetCarryProp(playerId, { model = `prop_cs_cardbox_01`, boneTag = 60309, offset = vector3(0.025, 0.08, 0.255), rotation = vector3(-145.0, 290.0, 0.0) })
end)

m:OnNet('deliveryman:cancelParcel', function(playerId)
    dropParcel(playerId)
end)

m:OnNet('deliveryman:deliver', function(playerId, index)
    local player = SEED.GetPlayer(playerId)
    local point = CFG.DeliveryPoints and CFG.DeliveryPoints[tonumber(index) or -1]

    index = tonumber(index)

    if not player or not point or not carrying[playerId] or not m.IsOnDuty(playerId, JOB) then
        return
    end

    if delivered[index] or not m.IsNear(playerId, point.coords, POINT_REACH) then
        return
    end

    dropParcel(playerId)
    setDelivered(index, true)

    local paid = m.Pay(player, CFG.DeliveryReward or 0, 'temp_job_delivery')
    player:Notify(('Colis livré : +%d $'):format(paid))

    SetTimeout(CFG.DeliveryCooldown or 420000, function()
        setDelivered(index, false)
    end)
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId == JOB and not started then
        carrying[playerId] = nil
    end
end)