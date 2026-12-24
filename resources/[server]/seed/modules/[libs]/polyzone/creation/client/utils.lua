--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("polyzone")

function m.GetUserInput(windowTitle)
    local inputBox = SEED.Classes.InputBox(windowTitle, { maxCharacters = 30 })
    local p = promise.new()
    
    inputBox:on('confirmed', function(result)
        inputBox:Close()
        p:resolve(result)
    end)
    
    inputBox:on('cancelled', function()
        p:resolve(nil)
    end)
    
    return Citizen.Await(p)
end

function m.HandleArrowInput(center, heading)
    local delta = 0.05
    DisableControlAction(0, 36, true)
    if IsDisabledControlPressed(0, 36) then
        delta = 0.01
    end
    
    DisableControlAction(0, 27, true)
    if IsDisabledControlPressed(0, 27) then
        local newCenter = m.Rotate(center.xy, vec2(center.x, center.y + delta), heading)
        return vec3(newCenter.x, newCenter.y, center.z)
    end
    if IsControlPressed(0, 173) then
        local newCenter = m.Rotate(center.xy, vec2(center.x, center.y - delta), heading)
        return vec3(newCenter.x, newCenter.y, center.z)
    end
    if IsControlPressed(0, 174) then
        local newCenter = m.Rotate(center.xy, vec2(center.x - delta, center.y), heading)
        return vec3(newCenter.x, newCenter.y, center.z)
    end
    if IsControlPressed(0, 175) then
        local newCenter = m.Rotate(center.xy, vec2(center.x + delta, center.y), heading)
        return vec3(newCenter.x, newCenter.y, center.z)
    end
    
    return center
end