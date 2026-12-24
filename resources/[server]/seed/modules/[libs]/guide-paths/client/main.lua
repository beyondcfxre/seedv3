--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('guide-paths')

m.currentGuidePathData = nil
m.currentGuidePathFinishCb = nil
m.pendingGuideWalk = nil

local function isPointBehind(nodeCoords, lastNodeCoords)
    local arrowCoords = vec3(nodeCoords[1], nodeCoords[2], nodeCoords[3])

    local zDiff = lastNodeCoords and nodeCoords[3] - lastNodeCoords[3] or 0.0
    local arrowHeading = nodeCoords[4]
    local playerCoords = CPlayer().Coords

    local pointInFront = GetOffsetFromCoordAndHeadingInWorldCoords(
        arrowCoords.x, arrowCoords.y, arrowCoords.z,
        arrowHeading,
        0.0, 0.35, zDiff
    )

    local distToArrow = #(playerCoords - arrowCoords)
    local distToFront = #(playerCoords - pointInFront)

    return distToFront < distToArrow, distToFront
end

local FINISH_DISTANCE <const> = 3.0

m:OnStarted(function()
    m:Thread(function()
        local theme = SEED.GetTheme()
        while not theme do
            theme = SEED.GetTheme()
            Wait(100)
        end

        while true do
            local loopWait = 250

            if m.currentGuidePathData then
                local playerCoords = CPlayer().Coords

                for i = 1, #m.currentGuidePathData do
                    local node = m.currentGuidePathData[i]
                    local coords = node[1]
                    local pointBehind, dist = nil, nil

                    if i == #m.currentGuidePathData and #(playerCoords.xy - vector2(coords[1], coords[2])) < FINISH_DISTANCE then
                        local lastNode = m.currentGuidePathData[i - 1]
                        pointBehind, dist = isPointBehind(coords, lastNode and lastNode[1])

                        if pointBehind then
                            if m.currentGuidePathFinishCb then
                                m.currentGuidePathFinishCb()
                                m.currentGuidePathFinishCb = nil
                            end

                            m.currentGuidePathData = nil
                            break
                        end
                    end

                    local distance = #(playerCoords - vec3(coords[1], coords[2], coords[3]))
                    if distance < 20.0 then
                        if pointBehind == nil then
                            local lastNode = m.currentGuidePathData[i - 1]
                            pointBehind, dist = isPointBehind(coords, lastNode and lastNode[1])
                        end

                        if not pointBehind then
                            local markerAlpha = math.max(0, math.min(170, math.floor((distance - 1.0) * 170)))

                            local heading = math.rad(coords[4])

                            DrawMarker(20, coords[1], coords[2], coords[3] + 0.03, -math.sin(heading), math.cos(heading), 0.0, 90.0, 0.0, 0.0, 0.45, 0.45, 0.45, theme['primary-r'], theme['primary-g'], theme['primary-b'], markerAlpha, false, false, 2, false, nil, nil, false)
                        end
                    end
                end

                loopWait = 0
            end

            Wait(loopWait)
        end
    end)
end)