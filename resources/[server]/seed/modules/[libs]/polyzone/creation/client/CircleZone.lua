--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("polyzone")

local function handleInput(radius, center, useZ)
    local delta = 0.05
    DisableControlAction(0, 36, true)
    DisableControlAction(0, 81, true)
    if IsDisabledControlPressed(0, 36) then
        delta = 0.01
    end
  
    if IsDisabledControlJustPressed(0, 81) then
        if IsControlPressed(0, 19) then
            return radius, vec3(center.x, center.y, center.z - delta), useZ
        end
        return math.max(0.0, radius - delta), center, useZ
    end
  
    DisableControlAction(0, 99, true)
    if IsDisabledControlJustPressed(0, 99) then
        if IsControlPressed(0, 19) then
            return radius, vec3(center.x, center.y, center.z + delta), useZ
        end
        return radius + delta, center, useZ
    end
    
    if IsControlJustPressed(0, 20) then
        return radius, center, not useZ
    end
    
    local rot = GetGameplayCamRot(2)
    center = m.HandleArrowInput(center, rot.z)
    
    return radius, center, useZ
end

function m.CircleStart(name, radius, useZ)
    local center = CPlayer().Coords
    useZ = useZ or false
    m.createdZone = CircleZone:Create(center, radius, { name = tostring(name), useZ = useZ })
  
    m:Thread(function()
        while m.createdZone do
            radius, center, useZ = handleInput(radius, center, useZ)
            m.createdZone:setRadius(radius)
            m.createdZone:setCenter(center)
            m.createdZone.useZ = useZ
            Wait(0)
        end
    end)
end

function m.CircleFinish()
    m:EmitServer("printCircle", { name = m.createdZone.name, center = m.createdZone.center, radius = m.createdZone.radius, useZ = m.createdZone.useZ })
end