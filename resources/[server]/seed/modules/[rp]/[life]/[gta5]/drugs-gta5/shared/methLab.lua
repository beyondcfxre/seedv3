--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

m.LabsChecksInterval = 5000

function m.GetAverageTemp(timeInFridge)
    local timeWeightedTemp = 0
    local totalTime = 0

    for temperatureStr, time in pairs(timeInFridge) do
        timeWeightedTemp += (tonumber(temperatureStr) * time)
        totalTime += time
    end

    if totalTime == 0 then
        return 0
    end

    return math.ceil(timeWeightedTemp / totalTime)
end

function m.GetTotalTimeInFridge(timeInFridge)
    local totalTime = 0

    for _, time in pairs(timeInFridge) do
        totalTime += time
    end

    return totalTime
end