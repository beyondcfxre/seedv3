--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('introduction')

if not m then
    return
end

local CFG = m:CFG() or {}

local BUCKET_BASE <const> = 10000
local INTRO_BUCKET_TIMEOUT <const> = 3 * 60 * 1000

local bucketIID = IID.NewFactory(BUCKET_BASE, BUCKET_BASE + 60000)
local activeIntros = {}

local function releaseBucket(player)
    local bucket = player:GetSession('introBucket')

    if not bucket then
        return
    end

    player:ClearSession('introBucket')
    player:ClearSession('introBucketAt')

    activeIntros[player.source] = nil

    if SetPlayerRoutingBucket then
        SetPlayerRoutingBucket(player.source, 0)
    end

    SEED.Emit('introduction:bucketReleased', player)
end

local function markTourSeen(player)
    local account = player:GetAccount()

    if not account then
        return false
    end

    account.introductionTourSeen = true
    SEED.SaveAccount(account)

    return true
end

m:OnStart(function()
    CreateThread(function()
        while true do
            Wait(15 * 1000)

            local now = GetGameTimer()

            for playerId, startedAt in pairs(activeIntros) do
                local player = SEED.GetPlayer(playerId)

                if not player or now - startedAt >= INTRO_BUCKET_TIMEOUT then
                    if player then
                        releaseBucket(player)
                    else
                        activeIntros[playerId] = nil
                    end
                end
            end
        end
    end)
end)

SEED.On('player:characterSelected', function(player)
    player:ClearSession('introBucketUsed')

    local account = player:GetAccount()

    if not account or account.introductionTourSeen then
        return
    end

    m:EmitClient('playTour', player.source)
    markTourSeen(player)
end)

m:OnNetCb('requestBucketIntro', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not SetPlayerRoutingBucket then
        return reply(0x1)
    end

    if player:GetSession('introBucket') then
        return reply(nil)
    end

    if player:GetSession('introBucketUsed') then
        return reply(0x1)
    end

    player:SetSession('introBucketUsed', true)

    local bucket = bucketIID:NextId()

    SetPlayerRoutingBucket(playerId, bucket)

    player:SetSession('introBucket', bucket)
    player:SetSession('introBucketAt', GetGameTimer())

    activeIntros[playerId] = GetGameTimer()

    reply(nil)
end)

SEED.On('player:positionReady', function(player)
    releaseBucket(player)
end)

AddEventHandler('playerDropped', function()
    local player = SEED.GetPlayer(source)

    if player then
        releaseBucket(player)
    end

    activeIntros[source] = nil
end)
