--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('entity-streamer')
local STREAMING_DISTANCE <const> = 100.0

local SCAN_CHUNK <const> = 1000

m.streamableEntities = {}
m.streamableMaxId = 0

local function handleEntities()
    local playerCoords = CPlayer().Coords
    local entities <const> = m.streamableEntities
    local now <const> = GetGameTimer()

    for id = 1, m.streamableMaxId do
        if id % SCAN_CHUNK == 0 then
            Wait(0)
        end

        local streamableEntity = entities[id]

        if streamableEntity then
            local distance = #(playerCoords - streamableEntity.coords.xyz)
            local handle = streamableEntity.handle

            if handle == -1 then
                local retryAt = streamableEntity.retryAt

                if distance <= (streamableEntity.streamingDistance or STREAMING_DISTANCE) and (not retryAt or now >= retryAt) then
                    streamableEntity:Spawn()
                end
            elseif distance > (streamableEntity.streamingDistance or STREAMING_DISTANCE) then
                streamableEntity:DeleteEntity()
            elseif not DoesEntityExist(handle) then
                streamableEntity:DeleteEntity()
            end
        end
    end
end

m:OnStart(function()
    m:Thread(function()
        Wait(250)

        while true do
            local ok, err = pcall(handleEntities)
            if not ok then
                IO.Error(('entity-streamer pass failed: %s'):format(tostring(err)))
            end

            Wait(1000)
        end
    end)
end)
