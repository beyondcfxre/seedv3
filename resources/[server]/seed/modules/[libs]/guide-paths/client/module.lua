--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('guide-paths')

local loadedGuidePaths = { }

function m.LoadGuidePath(pathName)
    if loadedGuidePaths[pathName] then
        return true
    end

    local filePath = ("%s/data/%s.json"):format(m:GetPath(), pathName)
    local pathData = Utils.LoadJsonFile(CURRENT_RESOURCE, filePath)
    if pathData then
        loadedGuidePaths[pathName] = pathData
        return true
    end

    IO.Error(("Failed to load path '%s' (does'nt exists)"):format(pathName))
    return false
end

function m.HasGuidePath(pathName)
    if loadedGuidePaths[pathName] then
        return true
    end

    return LoadResourceFile(CURRENT_RESOURCE, ("%s/data/%s.json"):format(m:GetPath(), pathName)) ~= nil
end

function m.IsGuidePathLoaded(pathName)
    return loadedGuidePaths[pathName] ~= nil
end

function m.UnloadGuidePath(pathName)
    loadedGuidePaths[pathName] = nil
    collectgarbage("collect")
end

function m.RenderGuidePath(pathName, onFinishCb, unloadAfterFinish)
    if not m.LoadGuidePath(pathName) then
        IO.Error(("Failed to render path '%s' (unable to load)"):format(pathName))
    end

    m.currentGuidePathData = loadedGuidePaths[pathName]
    m.pendingGuideWalk = nil

    if unloadAfterFinish then
        m.currentGuidePathFinishCb = function()
            onFinishCb()
            m.UnloadGuidePath(pathName)
        end

        return
    end

    m.currentGuidePathFinishCb = onFinishCb
end

local LINE_NODE_SPACING <const> = 1.5

function m.RenderGuideLine(points, onFinishCb)
    local positions = {}

    for i = 1, #points - 1 do
        local from, to = points[i], points[i + 1]
        local segment = to - from
        local count = math.max(1, math.floor(#segment / LINE_NODE_SPACING))

        for j = 1, count do
            local position = from + segment * (j / count)
            local foundGround, groundZ = GetGroundZFor_3dCoord(position.x, position.y, position.z + 1.0, false)

            positions[#positions + 1] = foundGround and vector3(position.x, position.y, groundZ) or position
        end
    end

    local nodes = {}

    for i = 1, #positions do
        local coords = positions[i]
        local ahead = positions[i + 1] and positions[i + 1] - coords or coords - (positions[i - 1] or points[1])
        local heading = GetHeadingFromVector_2d(ahead.x, ahead.y)

        nodes[i] = { { coords.x, coords.y, coords.z, heading }, { -ahead.x, -ahead.y, -ahead.z } }
    end

    m.currentGuidePathData = nodes
    m.currentGuidePathFinishCb = onFinishCb
    m.pendingGuideWalk = nil
end

function m.HideCurrentGuidePath()
    m.currentGuidePathData = nil
    m.pendingGuideWalk = nil
end