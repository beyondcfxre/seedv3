--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = iAm("polyzone")

RegisterCommand("pzcreate", function(src, args)
    local zoneType = args[1]
    if zoneType == nil then
        TriggerEvent('chat:addMessage', {
            color = { 255, 0, 0 },
            multiline = true,
            args = { "Me", "Please add zone type to create (poly, circle, box)!" }
        })
        return
    end
    if zoneType ~= 'poly' and zoneType ~= 'circle' and zoneType ~= 'box' and zoneType ~= 'sphere' then
        TriggerEvent('chat:addMessage', {
            color = { 255, 0, 0 },
            multiline = true,
            args = { "Me", "Zone type must be one of: poly, circle, box, sphere" }
        })
        return
    end
    local name = nil
    if #args >= 2 then
        name = args[2]
    else
        name = m.GetUserInput("Enter name of zone:")
    end

    if name == nil or name == "" then
        TriggerEvent('chat:addMessage', {
            color = { 255, 0, 0 },
            multiline = true,
            args = { "Me", "Please add a name!" }
        })
        return
    end
    m:Emit("pzcreate", zoneType, name, args)
end)

RegisterCommand("pzadd", function(src, args)
    m:Emit("pzadd")
end)

RegisterCommand("pzundo", function(src, args)
    m:Emit("pzundo")
end)

RegisterCommand("pzfinish", function(src, args)
    m:Emit("pzfinish")
end)

RegisterCommand("pzlast", function(src, args)
    m:Emit("pzlast")
end)

RegisterCommand("pzcancel", function(src, args)
    m:Emit("pzcancel")
end)

RegisterCommand("pzcomboinfo", function(src, args)
    m:Emit("pzcomboinfo")
end)

m:Thread(function()
    TriggerEvent('chat:addSuggestion', '/pzcreate', 'Starts creation of a zone for PolyZone of one of the available types: circle, box, poly, sphere', {
        { name = "zoneType", help = "Zone Type (required)" },
    })

    TriggerEvent('chat:addSuggestion', '/pzadd', 'Adds point to zone.', {})
    TriggerEvent('chat:addSuggestion', '/pzundo', 'Undoes the last point added.', {})
    TriggerEvent('chat:addSuggestion', '/pzfinish', 'Finishes and prints zone.', {})
    TriggerEvent('chat:addSuggestion', '/pzlast', 'Starts creation of the last zone you finished (only works on BoxZone and CircleZone)', {})
    TriggerEvent('chat:addSuggestion', '/pzcancel', 'Cancel zone creation.', {})
    TriggerEvent('chat:addSuggestion', '/pzcomboinfo', 'Prints some useful info for all created ComboZones', {})
end)
