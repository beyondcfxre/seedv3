--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local WATER_HEIGHTS <const> = {
    2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 12.0,
    14.0, 16.0, 18.0, 20.0, 22.0, 24.0, 26.0, 28.0, 30.0, 33.0,
    36.0, 39.0, 42.0, 45.0, 48.0, 52.0, 56.0, 60.0, 64.0, 68.0,
    72.0, 76.0, 80.0, 86.0, 92.0, 98.0, 104.0, 110.0, 116.0, 124.0,
    130.0, 138.0, 146.0, 154.0, 162.0, 170.0, 178.0, 186.0, 194.0, 202.0,
    210.0, 220.0, 230.0, 240.0
}

local WaterFloodingIID <const> = IID.NewFactory()
local startedWaterFlooding = false
local forceSwimThreadRunning = false

local waterIdx = nil

local function forceSwimThread()
    if forceSwimThreadRunning or not waterIdx then
        return
    end

    forceSwimThreadRunning = true
    m:ThreadNow(function()
        while waterIdx do
            local playerCoords = CPlayer().Coords
            local wCoords = GetWaterQuadAtCoords_3d(playerCoords.x, playerCoords.y, playerCoords.z)

            if wCoords ~= -1 then
                local playerPed = CPlayer().Ped
                if not IsEntityVisible(playerPed) then
                    break
                end

                SetPedConfigFlag(playerPed, 65, true)
                SetPedDiesInWater(playerPed, true)
            end

            Wait(0)
        end

        forceSwimThreadRunning = false
    end)
end

local function getWaterHeightIdxAtTime(timeElapsed, speed, reverse)
    timeElapsed = timeElapsed * speed

    local secsToSkip = WATER_HEIGHTS[1]
    local waterHeightsLen = #WATER_HEIGHTS

    if reverse then
        local lastIdxSecs = WATER_HEIGHTS[waterHeightsLen] - secsToSkip
        local secsElapsedReverse = lastIdxSecs - (timeElapsed / 1000)

        if secsElapsedReverse >= lastIdxSecs then
            return waterHeightsLen, 0.0
        end

        for i = waterHeightsLen, 1, -1 do
            local waterHeight = WATER_HEIGHTS[i]
            if secsElapsedReverse > (waterHeight - secsToSkip) then
                return i + 1, (WATER_HEIGHTS[i + 1] - secsToSkip) - secsElapsedReverse
            end
        end

        return 1, 0.0
    else
        if timeElapsed <= 0.0 then
            return 1, 0.0
        end

        local secsElapsed = timeElapsed / 1000

        for i = 1, waterHeightsLen do
            local waterHeight = WATER_HEIGHTS[i]
            if secsElapsed < (waterHeight - secsToSkip) then
                return i - 1, secsElapsed - (WATER_HEIGHTS[i - 1] - secsToSkip)
            end
        end

        return waterHeightsLen, 0.0
    end
end

function m.RefreshWaterFlooding()
    if not waterIdx then
        return
    end

    Wait(0)
    IO.Debug('RefreshWaterFlooding', waterIdx)
    LoadWaterFromPath(CURRENT_RESOURCE, ('water_floods/flood_%u.xml'):format(waterIdx))
end

function m.StartWaterFlooding(timeElapsed, speed, reverse)
    local floodingId = WaterFloodingIID:NextId()
    startedWaterFlooding = true

    if reverse then
        local startIdx, startIdxProgress = getWaterHeightIdxAtTime(timeElapsed, speed, true)
        forceSwimThread()
        IO.Debug('water flooding reverse', startIdx, startIdxProgress)

        for i = startIdx, 1, -1 do
            waterIdx = i
            LoadWaterFromPath(CURRENT_RESOURCE, ('water_floods/flood_%u.xml'):format(i))

            if i == 1 then
                break
            end

            local timeDiff = WATER_HEIGHTS[i] - WATER_HEIGHTS[i - 1]
            if i == startIdx then
                timeDiff = timeDiff - startIdxProgress
            end

            timeDiff = (timeDiff * 1000) / speed
            Wait(timeDiff)

            if WaterFloodingIID.idTracker ~= floodingId then
                return false
            end
        end
    else
        local startIdx, startIdxProgress = getWaterHeightIdxAtTime(timeElapsed, speed, false)
        forceSwimThread()
        IO.Debug('water flooding', startIdx, startIdxProgress)

        for i = startIdx, #WATER_HEIGHTS do
            waterIdx = i
            LoadWaterFromPath(CURRENT_RESOURCE, ('water_floods/flood_%u.xml'):format(i))

            if i == #WATER_HEIGHTS then
                break
            end

            local timeDiff = WATER_HEIGHTS[i + 1] - WATER_HEIGHTS[i]
            if i == startIdx then
                timeDiff = timeDiff - startIdxProgress
            end

            timeDiff = (timeDiff * 1000) / speed
            Wait(timeDiff)

            if WaterFloodingIID.idTracker ~= floodingId then
                return false
            end
        end
    end

    return true
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not waterIdx then
        return
    end

    ForcePedMotionState(CPlayer().Ped, -1855028596, false, 0, false)
    Wait(3000)

    local playerCoords = CPlayer().Coords
    local inWater, waterHeight = GetWaterHeight(playerCoords.x, playerCoords.y, playerCoords.z)
    if not inWater then
        return
    end

    m:EmitServer('tpToSurface', waterHeight)
end)

function m.StopWaterFlooding()
    if not startedWaterFlooding then
        return
    end

    startedWaterFlooding = false
    WaterFloodingIID:NextId()
    waterIdx = nil
    ResetWater()
end