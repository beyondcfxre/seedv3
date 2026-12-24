--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'electrician'
local MIN_REPAIR_MS <const> = 5000

local occupied = {}
local current = {}

m:OnNetCb('electrician:getOccupiedBoxes', function(playerId, reply)
    local list = {}
    local nowMs = GetGameTimer()

    for boxId, box in pairs(occupied) do
        if box.expiresAt > nowMs then
            list[boxId] = true
        else
            occupied[boxId] = nil
        end
    end

    reply(list)
end)

m:OnNet('electrician:electricBoxSelected', function(playerId, boxId)
    local nowMs = GetGameTimer()

    if boxId == nil or not m.IsOnDuty(playerId, JOB) or current[playerId] then
        return
    end

    local box = occupied[boxId]

    if box and box.expiresAt > nowMs then
        return
    end

    occupied[boxId] = { playerId = playerId, at = nowMs, expiresAt = nowMs + (CFG.BoxOccupiedDuration or 900000) }
    current[playerId] = boxId
end)

m:OnNet('electrician:repairElectricBox', function(playerId, boxId)
    local player = SEED.GetPlayer(playerId)
    local box = boxId ~= nil and occupied[boxId]

    if not player or current[playerId] ~= boxId or not box or box.playerId ~= playerId or box.repaired then
        return
    end

    current[playerId] = nil

    if GetGameTimer() - box.at < MIN_REPAIR_MS or not m.IsOnDuty(playerId, JOB) then
        return
    end

    box.repaired = true

    local paid = m.Pay(player, CFG.BoxRepairReward or 0, 'temp_job_electrician')
    player:Notify(('Boîtier réparé : +%d $'):format(paid))
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId == JOB and not started then
        local boxId = current[playerId]
        current[playerId] = nil

        if boxId ~= nil and occupied[boxId] and not occupied[boxId].repaired then
            occupied[boxId] = nil
        end
    end
end)

CreateThread(function()
    while true do
        Wait(10000)

        local nowMs = GetGameTimer()

        for playerId, boxId in pairs(current) do
            local box = occupied[boxId]

            if not box or box.expiresAt <= nowMs then
                current[playerId] = nil
                occupied[boxId] = nil

                if GetPlayerName(playerId) then
                    m:EmitClient('electrician:tookTooLong', playerId)
                end
            end
        end
    end
end)