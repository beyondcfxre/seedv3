--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("polyzone")

local minZ, maxZ = nil, nil

local function handleInput(center)
    local rot = GetGameplayCamRot(2)
    center = m.HandleArrowInput(center, rot.z)
    return center
end

function m.PolyStart(name)
    local coords = CPlayer().Coords
    m.createdZone = m.PolyZone:Create({ vec2(coords.x, coords.y) }, { name = tostring(name), useGrid = false })
    m:Thread(function()
        while m.createdZone do
            local lastPoint = m.createdZone.points[#m.createdZone.points]
            lastPoint = vec3(lastPoint.x, lastPoint.y, 0.0)
            lastPoint = handleInput(lastPoint)
            m.createdZone.points[#m.createdZone.points] = lastPoint.xy
            Wait(0)
        end
    end)
    minZ, maxZ = coords.z, coords.z
end

function m.PolyFinish()
    m:EmitServer("printPoly", { name = m.createdZone.name, points = m.createdZone.points, minZ = minZ, maxZ = maxZ })
end

m:On('pzadd', function()
    if m.createdZone == nil or m.createdZoneType ~= 'poly' then
        return
    end

    local coords = CPlayer().Coords

    if (coords.z > maxZ) then
        maxZ = coords.z
    end

    if (coords.z < minZ) then
        minZ = coords.z
    end

    m.createdZone.points[#m.createdZone.points + 1] = vec2(coords.x, coords.y)
end)

m:On('pzundo', function()
    if m.createdZone == nil or m.createdZoneType ~= 'poly' then
        return
    end

    m.createdZone.points[#m.createdZone.points] = nil
    if #m.createdZone.points == 0 then
        m:Emit("pzcancel")
    end
end)
